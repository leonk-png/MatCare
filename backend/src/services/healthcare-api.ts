import { Hono } from "hono";
import { createDatabase } from "../config/database.js";
import type { Database } from "../types/context.js";
import { HttpError, readJson, success } from "../utils/responses.js";
import { z } from "zod";

type Context = { Bindings: Env };
type Category = "hospital" | "clinic" | "maternity" | "pharmacy" | "doctor";
type Facility = { id: string; name: string; type: Category; address: string; latitude: number; longitude: number; source: "OpenStreetMap" | "MatCare"; verified: boolean; phone?: string; website?: string; services?: string[]; lastUpdated?: string };
type Options = { databaseFactory?: (url: string) => Database; fetcher?: typeof fetch; cache?: Cache; reportRateLimiter?: (key: string, env: Env) => Promise<boolean> };
const categories = new Set<Category>(["hospital", "clinic", "maternity", "pharmacy", "doctor"]);
const listingReportSchema = z.object({
  category: z.enum(["inaccurate_details", "incorrect_phone", "incorrect_services", "moved_or_closed", "other"]),
  details: z.string().trim().min(10).max(1000),
}).strict();
const endpoint = "https://overpass-api.de/api/interpreter";

function coordinate(value: string | undefined, min: number, max: number): number {
  const parsed = Number(value);
  if (!Number.isFinite(parsed) || parsed < min || parsed > max) throw new HttpError(400, "INVALID_COORDINATES", "Valid latitude and longitude are required.");
  return parsed;
}
function radius(value: string | undefined): number {
  const parsed = Number(value ?? 5000);
  if (!Number.isInteger(parsed) || parsed < 500 || parsed > 25000) throw new HttpError(400, "INVALID_RADIUS", "Radius must be between 500 and 25000 metres.");
  return parsed;
}
function classify(tags: Record<string, string>): Category | null {
  if (tags.amenity === "pharmacy") return "pharmacy";
  if (tags["healthcare"] === "maternity" || /maternity|obstetric/i.test(tags["healthcare:speciality"] ?? "")) return "maternity";
  if (tags.amenity === "hospital" || tags.healthcare === "hospital") return "hospital";
  if (tags.amenity === "clinic" || tags.healthcare === "clinic") return "clinic";
  if (tags.healthcare === "doctor") return "doctor";
  return null;
}
function osmFacilities(data: unknown): Facility[] {
  const elements = (data as { elements?: Array<{ type: string; id: number; lat?: number; lon?: number; center?: { lat: number; lon: number }; tags?: Record<string, string> }> })?.elements ?? [];
  return elements.flatMap((element) => {
    const tags = element.tags ?? {}; const type = classify(tags); const point = element.center ?? (element.lat !== undefined && element.lon !== undefined ? { lat: element.lat, lon: element.lon } : undefined);
    if (!type || !point) return [];
    const specialties = (tags["healthcare:speciality"] ?? "").split(/[;,]/).map((item) => item.trim()).filter(Boolean);
    const services = [...specialties, ...(tags["healthcare"] === "maternity" ? ["Maternity care"] : []), ...(tags.emergency === "yes" ? ["Emergency services"] : [])];
    return [{ id: `osm-${element.type[0]}${element.id}`, name: tags.name?.trim() || `Unnamed ${type} facility`, type, address: [tags["addr:street"], tags["addr:city"], tags["addr:suburb"]].filter(Boolean).join(", ") || "Address not provided", latitude: point.lat, longitude: point.lon, source: "OpenStreetMap" as const, verified: false, lastUpdated: new Date().toISOString(), ...(services.length ? { services } : {}), ...(tags.phone ? { phone: tags.phone } : {}), ...(tags.website ? { website: tags.website } : {}) }];
  });
}
function query(lat: number, lon: number, radiusM: number, id?: { type: string; id: number }): string {
  if (id) return `[out:json][timeout:10];${id.type}(${id.id});out center tags;`;
  const around = `around:${radiusM},${lat},${lon}`;
  const selectors = ['["amenity"~"^(hospital|clinic|pharmacy)$"]', '["healthcare"~"^(hospital|clinic|doctor|maternity)$"]'];
  const blocks = ["node", "way", "relation"].flatMap((kind) => selectors.map((selector) => `${kind}(${around})${selector};`)).join("");
  return `[out:json][timeout:15];(${blocks});out center tags 100;`;
}
async function overpass(fetcher: typeof fetch, q: string): Promise<unknown> {
  try {
    const response = await fetcher(endpoint, { method: "POST", headers: { "content-type": "application/x-www-form-urlencoded", "user-agent": "MatCare/1.0 healthcare locator" }, body: new URLSearchParams({ data: q }), signal: AbortSignal.timeout(18000) });
    if (!response.ok) throw new HttpError(502, "FACILITY_SOURCE_UNAVAILABLE", "OpenStreetMap facility search is temporarily unavailable.");
    return await response.json();
  } catch (error) {
    if (error instanceof HttpError) throw error;
    throw new HttpError(502, "FACILITY_SOURCE_UNAVAILABLE", "OpenStreetMap facility search is temporarily unavailable.");
  }
}
async function cached<T>(request: Request, ttl: number, loader: () => Promise<T>, cache?: Cache): Promise<T> {
  const incoming = new URL(request.url);
  const lat = Number(incoming.searchParams.get("lat")); const lon = Number(incoming.searchParams.get("lon"));
  const keyUrl = new URL(`${incoming.origin}/__healthcare-cache${incoming.pathname}`);
  if (Number.isFinite(lat) && Number.isFinite(lon)) {
    keyUrl.searchParams.set("lat", (Math.round(lat * 1000) / 1000).toFixed(3));
    keyUrl.searchParams.set("lon", (Math.round(lon * 1000) / 1000).toFixed(3));
    keyUrl.searchParams.set("radius", incoming.searchParams.get("radius") ?? "5000");
  } else keyUrl.searchParams.set("id", incoming.pathname.split("/").pop() ?? "");
  const key = new Request(keyUrl);
  const cloudflareCaches = globalThis.caches as (CacheStorage & { default?: Cache }) | undefined;
  const store = cache ?? cloudflareCaches?.default;
  if (!store) return loader();
  const hit = await store.match(key);
  if (hit) return hit.json() as Promise<T>;
  const data = await loader();
  await store.put(key, new Response(JSON.stringify(data), { headers: { "cache-control": `public, max-age=${ttl}`, "content-type": "application/json" } }));
  return data;
}
function getDb(env: Env, options: Options): Database | null { return env.DATABASE_URL ? (options.databaseFactory ?? createDatabase)(env.DATABASE_URL) : null; }
async function curated(db: Database | null, lat: number, lon: number, radiusM: number, category?: Category): Promise<Facility[]> {
  if (!db) return [];
  const result = await db.query<{ id: string; name: string; facility_type: Category; address: string | null; latitude: number; longitude: number; verified: boolean; phone: string | null; website: string | null; updated_at: string }>(
    `SELECT id::text, name, facility_type, address, latitude, longitude, verified, phone, website, updated_at::text FROM healthcare_facilities WHERE active = true AND latitude BETWEEN $1 AND $2 AND longitude BETWEEN $3 AND $4 AND ($7::text IS NULL OR facility_type = $7) AND 6371000 * 2 * asin(sqrt(power(sin(radians(latitude - $5) / 2), 2) + cos(radians($5)) * cos(radians(latitude)) * power(sin(radians(longitude - $6) / 2), 2))) <= $8 ORDER BY verified DESC LIMIT 100`,
    [lat - radiusM / 111000, lat + radiusM / 111000, lon - radiusM / (111000 * Math.max(0.1, Math.cos(lat * Math.PI / 180))), lon + radiusM / (111000 * Math.max(0.1, Math.cos(lat * Math.PI / 180))), lat, lon, category ?? null, radiusM],
  );
  return result.rows.map((row) => ({ id: `matcare-${row.id}`, name: row.name, type: row.facility_type, address: row.address ?? "Address not provided", latitude: Number(row.latitude), longitude: Number(row.longitude), source: "MatCare", verified: row.verified, ...(row.phone ? { phone: row.phone } : {}), ...(row.website ? { website: row.website } : {}), lastUpdated: row.updated_at }));
}
function parseCategory(value: string | undefined): Category | undefined { if (!value) return undefined; if (!categories.has(value as Category)) throw new HttpError(400, "INVALID_CATEGORY", "The facility category is not supported."); return value as Category; }

export function createHealthcareRoutes(options: Options = {}) {
  const app = new Hono<Context>();
  app.use("/healthcare/*", async (c, next) => {
    const ip = c.req.header("cf-connecting-ip") ?? "local-client";
    const result = await c.env.HEALTHCARE_LIMITER.limit({ key: ip });
    if (!result.success) throw new HttpError(429, "RATE_LIMITED", "Too many facility searches. Please wait and try again.");
    await next();
  });
  app.get("/healthcare/nearby", async (c) => {
    const lat = coordinate(c.req.query("lat"), -90, 90); const lon = coordinate(c.req.query("lon"), -180, 180); const radiusM = radius(c.req.query("radius")); const category = parseCategory(c.req.query("category"));
    // Round the external Overpass query to ~100 m. GPS is neither logged nor saved.
    const qLat = Math.round(lat * 1000) / 1000; const qLon = Math.round(lon * 1000) / 1000;
    const db = getDb(c.env, options); let local: Facility[] = [];
    // The public OSM directory remains useful when the optional curated database is unavailable.
    try { local = await curated(db, lat, lon, radiusM, category); } catch { /* Continue with OpenStreetMap results. */ }
    let osm: Facility[] = [];
    let sourceError: unknown;
    try {
      osm = await cached(c.req.raw, 300, async () => osmFacilities(await overpass(options.fetcher ?? fetch, query(qLat, qLon, radiusM))), options.cache);
    } catch (error) {
      sourceError = error;
    }
    if (sourceError && local.length === 0) throw sourceError;
    const filtered = [...local, ...(category ? osm.filter((facility) => facility.type === category) : osm)];
    return success(c, { facilities: filtered, center: { latitude: qLat, longitude: qLon }, radiusMeters: radiusM });
  });
  app.get("/healthcare/search", async (c) => {
    const q = (c.req.query("q") ?? "").trim().slice(0, 80); const lat = coordinate(c.req.query("lat"), -90, 90); const lon = coordinate(c.req.query("lon"), -180, 180); const radiusM = radius(c.req.query("radius")); const category = parseCategory(c.req.query("category"));
    const qLat = Math.round(lat * 1000) / 1000; const qLon = Math.round(lon * 1000) / 1000;
    let osm: Facility[] = [];
    let sourceError: unknown;
    try {
      osm = await cached(c.req.raw, 300, async () => osmFacilities(await overpass(options.fetcher ?? fetch, query(qLat, qLon, radiusM))), options.cache);
    } catch (error) {
      sourceError = error;
    }
    let local: Facility[] = [];
    try { local = await curated(getDb(c.env, options), lat, lon, radiusM, category); } catch { /* Continue with OpenStreetMap results. */ }
    const term = q.toLocaleLowerCase();
    const facilities = [...local, ...osm].filter((f) => (!category || f.type === category) && (!term || `${f.name} ${f.type} ${f.address} ${(f.services ?? []).join(" ")}`.toLocaleLowerCase().includes(term))).slice(0, 100);
    if (sourceError && facilities.length === 0) throw sourceError;
    return success(c, { facilities, center: { latitude: qLat, longitude: qLon }, radiusMeters: radiusM });
  });
  app.get("/healthcare/:id", async (c) => {
    const id = c.req.param("id");
    if (id.startsWith("matcare-")) {
      const db = getDb(c.env, options); if (!db) throw new HttpError(503, "DATABASE_NOT_CONFIGURED", "The facility directory is not configured.");
      const uuid = id.slice(8); if (!/^[0-9a-f]{8}-[0-9a-f]{4}-[1-8][0-9a-f]{3}-[89ab][0-9a-f]{3}-[0-9a-f]{12}$/i.test(uuid)) throw new HttpError(400, "INVALID_FACILITY_ID", "The facility id is invalid.");
      const result = await db.query<Record<string, unknown>>("SELECT id::text, name, facility_type AS type, address, latitude, longitude, verified, phone, website, updated_at::text AS \"lastUpdated\" FROM healthcare_facilities WHERE id = $1::uuid AND active = true LIMIT 1", [uuid]);
      return success(c, { facility: result.rows[0] ?? null });
    }
    const match = /^osm-([nwr])(\d+)$/.exec(id); if (!match) throw new HttpError(400, "INVALID_FACILITY_ID", "The facility id is invalid.");
    const data = await cached(c.req.raw, 300, async () => osmFacilities(await overpass(options.fetcher ?? fetch, query(0, 0, 0, { type: ({ n: "node", w: "way", r: "relation" })[match[1]]!, id: Number(match[2]) }))), options.cache);
    return success(c, { facility: data[0] ?? null });
  });
  app.post("/healthcare/:id/report", async (c) => {
    const ip = c.req.header("cf-connecting-ip") ?? "local-client";
    const allowed = options.reportRateLimiter
      ? await options.reportRateLimiter(ip, c.env)
      : (await c.env.LISTING_REPORT_LIMITER.limit({ key: ip })).success;
    if (!allowed) throw new HttpError(429, "REPORT_RATE_LIMITED", "Too many reports were submitted. Please wait and try again.");

    const id = c.req.param("id");
    const uuid = id.startsWith("matcare-") ? id.slice("matcare-".length) : "";
    if (!/^[0-9a-f]{8}-[0-9a-f]{4}-[1-8][0-9a-f]{3}-[89ab][0-9a-f]{3}-[0-9a-f]{12}$/i.test(uuid)) {
      throw new HttpError(400, "INVALID_FACILITY_ID", "Only MatCare-curated facility listings can be reported here.");
    }
    const report = await readJson(c, listingReportSchema);
    if (!c.env.DATABASE_URL) throw new HttpError(503, "DATABASE_NOT_CONFIGURED", "The facility report service is not available right now.");
    const db = (options.databaseFactory ?? createDatabase)(c.env.DATABASE_URL);
    const inserted = await db.query<{ id: string }>(
      `INSERT INTO healthcare_listing_reports (facility_id, facility_name, category, details)
       SELECT id, name, $2, $3 FROM healthcare_facilities WHERE id = $1::uuid AND active = TRUE
       RETURNING id::text`,
      [uuid, report.category, report.details],
    );
    if (!inserted.rows[0]) throw new HttpError(404, "FACILITY_NOT_FOUND", "This facility listing is no longer available.");
    return success(c, { received: true }, "Thank you. MatCare received your listing report.", 201);
  });
  return app;
}
