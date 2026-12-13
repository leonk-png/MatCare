import { Hono, type Context } from "hono";
import { z } from "zod";
import type { Database, Identity, Variables } from "../types/context.js";
import { failure, HttpError, readJson, success } from "../utils/responses.js";
import { resolveUserId } from "../repositories/users.js";
import { createDatabase } from "../config/database.js";

type Bindings = { Bindings: Env; Variables: Variables };
type RequestContext = Context<Bindings>;
type ResolvedContext = { db: Database; identity: Identity };
const shareSchema = z.object({
  shareMedical: z.boolean().default(true),
  shareEmergencyContact: z.boolean().default(false),
}).strict();
const viewSchema = z.object({ token: z.string().min(40).max(100) }).strict();

function toBase64Url(bytes: Uint8Array): string {
  let raw = "";
  for (const byte of bytes) raw += String.fromCharCode(byte);
  return btoa(raw).replaceAll("+", "-").replaceAll("/", "_").replace(/=+$/, "");
}

async function hashToken(token: string): Promise<string> {
  const bytes = await crypto.subtle.digest("SHA-256", new TextEncoder().encode(token));
  return toBase64Url(new Uint8Array(bytes));
}

async function generateToken(): Promise<string> {
  const bytes = new Uint8Array(32);
  crypto.getRandomValues(bytes);
  return toBase64Url(bytes);
}

/** Public endpoint. The QR bearer is submitted in the request body, never in a URL. */
export function createPublicHealthSummaryRoutes(resolveDb: (c: RequestContext) => Promise<Database> | Database) {
  const routes = new Hono<Bindings>();
  routes.post("/health-summary/view", async (c) => {
    const { token } = await readJson(c, viewSchema);
    const db = await resolveDb(c);
    const tokenHash = await hashToken(token);
    const found = await db.query<{
      id: string; user_id: string; expires_at: string; revoked_at: string | null;
      full_name: string | null; share_medical: boolean; share_emergency_contact: boolean;
      pregnancy_status: string | null; pregnancy_start_date: string | null; estimated_due_date: string | null;
      blood_type: string | null; allergies: string[] | null; conditions: string[] | null;
      contact_name: string | null; contact_phone: string | null; contact_relation: string | null;
      updated_at: string;
    }>(
      `SELECT s.id, s.user_id, s.expires_at, s.revoked_at, s.share_medical, s.share_emergency_contact,
              u.full_name, p.pregnancy_status, p.pregnancy_start_date::text, p.estimated_due_date::text,
              h.blood_type, h.allergies, h.pre_existing_conditions AS conditions,
              CASE WHEN s.share_emergency_contact THEN h.emergency_contact_name END AS contact_name,
              CASE WHEN s.share_emergency_contact THEN h.emergency_contact_phone END AS contact_phone,
              CASE WHEN s.share_emergency_contact THEN h.emergency_contact_relation END AS contact_relation,
              greatest(u.updated_at, COALESCE(p.updated_at, u.updated_at), COALESCE(h.updated_at, u.updated_at)) AS updated_at
       FROM health_summary_shares s JOIN users u ON u.id = s.user_id
       LEFT JOIN LATERAL (SELECT pregnancy_status, pregnancy_start_date, estimated_due_date, updated_at
         FROM pregnancy_profiles WHERE user_id = s.user_id
         ORDER BY updated_at DESC LIMIT 1) p ON true
       LEFT JOIN maternal_health_profiles h ON h.user_id = s.user_id
       WHERE s.token_hash = $1 LIMIT 1`, [tokenHash]);
    const row = found.rows[0];
    c.header("Cache-Control", "no-store, max-age=0");
    c.header("Referrer-Policy", "no-referrer");
    c.header("X-Content-Type-Options", "nosniff");
    if (!row) return failure(c, "SUMMARY_LINK_NOT_FOUND", "This health summary link is invalid.", 404);
    if (row.revoked_at || Date.parse(row.expires_at) <= Date.now()) {
      return failure(c, "SUMMARY_LINK_EXPIRED", "This health summary link has expired or was revoked.", 410);
    }
    const week = row.share_medical && row.pregnancy_status === "active" && row.pregnancy_start_date
      ? Math.max(1, Math.floor((Date.now() - Date.parse(`${row.pregnancy_start_date}T00:00:00Z`)) / 604800000) + 1)
      : null;
    return success(c, {
      patientName: row.full_name,
      pregnancyStatus: row.share_medical ? row.pregnancy_status : null,
      pregnancyWeek: week,
      lastMenstrualPeriod: row.share_medical ? row.pregnancy_start_date : null,
      expectedDeliveryDate: row.share_medical ? row.estimated_due_date : null,
      bloodType: row.share_medical ? row.blood_type : null,
      allergies: row.share_medical ? row.allergies ?? [] : [],
      medicalHistory: row.share_medical ? row.conditions ?? [] : [],
      emergencyContact: row.share_emergency_contact && (row.contact_name || row.contact_phone)
        ? { name: row.contact_name, phone: row.contact_phone, relationship: row.contact_relation }
        : null,
      updatedAt: row.updated_at,
      expiresAt: row.expires_at,
    });
  });
  return routes;
}

/** Authenticated share management routes. All writes are scoped to Clerk subject. */
export function createHealthSummaryRoutes(resolve: (c: RequestContext) => Promise<ResolvedContext>) {
  const routes = new Hono<Bindings>();
  routes.post("/health-summary/share", async (c) => {
    const { db, identity } = await resolve(c);
    const input = await readJson(c, shareSchema);
    const userId = await resolveUserId(db, identity);
    const token = await generateToken();
    const tokenHash = await hashToken(token);
    const result = await db.query<{ expires_at: string }>(
      `WITH revoke_existing AS (
         UPDATE health_summary_shares SET revoked_at = COALESCE(revoked_at, now())
         WHERE user_id = $1 AND revoked_at IS NULL RETURNING id
       )
       INSERT INTO health_summary_shares (user_id, token_hash, share_medical, share_emergency_contact)
       VALUES ($1, $2, $3, $4) RETURNING expires_at`,
      [userId, tokenHash, input.shareMedical, input.shareEmergencyContact]);
    return success(c, { token, expiresAt: result.rows[0]!.expires_at }, "Secure health summary link created", 201);
  });
  routes.delete("/health-summary/share", async (c) => {
    const { db, identity } = await resolve(c);
    const userId = await resolveUserId(db, identity);
    await db.query("UPDATE health_summary_shares SET revoked_at = COALESCE(revoked_at, now()) WHERE user_id = $1 AND revoked_at IS NULL", [userId]);
    return success(c, { revoked: true }, "All health summary links revoked");
  });
  return routes;
}

export function resolveHealthSummaryDatabase(
  c: RequestContext,
  databaseFactory: (connectionString: string) => Database = createDatabase,
): Database {
  if (!c.env.DATABASE_URL) throw new HttpError(503, "DATABASE_NOT_CONFIGURED", "The database service is not configured.");
  return databaseFactory(c.env.DATABASE_URL);
}
