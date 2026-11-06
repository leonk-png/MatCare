import { describe, expect, it } from "vitest";
import { createApp } from "../src/app.js";

const ENV = { APP_ENV: "test", API_VERSION: "1", CORS_ORIGINS: "", DATABASE_URL: "", AUTH_JWT_ISSUER: "", AUTH_JWT_JWKS_URL: "", HEALTHCARE_LIMITER: { limit: async () => ({ success: true }) } } as unknown as Env;
const fixture = { elements: [
  { type: "node", id: 1, lat: -1.29, lon: 36.82, tags: { amenity: "hospital", name: "General Hospital" } },
  { type: "way", id: 2, center: { lat: -1.3, lon: 36.8 }, tags: { healthcare: "maternity", name: "Maternity Clinic" } },
  { type: "node", id: 3, lat: -1.3, lon: 36.81, tags: { amenity: "clinic", name: "Clinic" } },
  { type: "node", id: 4, lat: -1.3, lon: 36.81, tags: { amenity: "school", name: "Not a care facility" } },
] };

describe("public healthcare locator API", () => {
  it("returns OSM facilities with explicit source and never marks them verified", async () => {
    let query = "";
    const app = createApp({ fetcher: async (_input, init) => { query = new URLSearchParams(String(init?.body)).get("data") ?? ""; return Response.json(fixture); } });
    const response = await app.request("/api/healthcare/nearby?lat=-1.2864&lon=36.8172&radius=5000", {}, ENV);
    expect(response.status).toBe(200);
    const data = await response.json() as { success: boolean; data: { facilities: Array<{ source: string; verified: boolean; type: string }> } };
    expect(data.success).toBe(true);
    expect(data.data.facilities).toHaveLength(3);
    expect(data.data.facilities.every((facility) => facility.source === "OpenStreetMap" && !facility.verified)).toBe(true);
    expect(data.data.facilities.map((facility) => facility.type)).toContain("maternity");
    expect(query).toContain("around:5000,-1.286,36.817");
  });

  it("validates coordinates, radius, and category before querying Overpass", async () => {
    let calls = 0;
    const app = createApp({ fetcher: async () => { calls++; return Response.json(fixture); } });
    expect((await app.request("/api/healthcare/nearby?lat=100&lon=0", {}, ENV)).status).toBe(400);
    expect((await app.request("/api/healthcare/nearby?lat=0&lon=0&radius=50000", {}, ENV)).status).toBe(400);
    expect((await app.request("/api/healthcare/search?lat=0&lon=0&category=unknown", {}, ENV)).status).toBe(400);
    expect(calls).toBe(0);
  });

  it("searches bounded facility results without requiring authentication", async () => {
    const app = createApp({ fetcher: async () => Response.json(fixture) });
    const response = await app.request("/api/healthcare/search?q=maternity&lat=-1.28&lon=36.81&radius=10000", {}, ENV);
    expect(response.status).toBe(200);
    const body = await response.json() as { data: { facilities: Array<{ name: string }> } };
    expect(body.data.facilities.map((facility) => facility.name)).toEqual(["Maternity Clinic"]);
  });

  it("returns individual OpenStreetMap facility details", async () => {
    const app = createApp({ fetcher: async () => Response.json({ elements: [fixture.elements[0]] }) });
    const response = await app.request("/api/healthcare/osm-n1", {}, ENV);
    expect(response.status).toBe(200);
    const body = await response.json() as { data: { facility: { name: string; verified: boolean } } };
    expect(body.data.facility.name).toBe("General Hospital");
    expect(body.data.facility.verified).toBe(false);
  });

  it("returns an empty facility list when the source finds nothing", async () => {
    const app = createApp({ fetcher: async () => Response.json({ elements: [] }) });
    const response = await app.request("/api/healthcare/nearby?lat=-1.2&lon=36.8", {}, ENV);
    const body = await response.json() as { data: { facilities: unknown[] } };
    expect(response.status).toBe(200);
    expect(body.data.facilities).toEqual([]);
  });

  it("returns a safe upstream error when Overpass is unavailable", async () => {
    const app = createApp({ fetcher: async () => new Response("offline", { status: 503 }) });
    const response = await app.request("/api/healthcare/nearby?lat=0&lon=0", {}, ENV);
    expect(response.status).toBe(502);
    expect(await response.text()).not.toContain("offline");
  });

  it("rate limits repeated public facility discovery", async () => {
    const app = createApp({ fetcher: async () => Response.json(fixture) });
    const response = await app.request("/api/healthcare/nearby?lat=0&lon=0", { headers: { "cf-connecting-ip": "192.0.2.10" } }, {
      ...ENV,
      HEALTHCARE_LIMITER: { limit: async () => ({ success: false }) },
    } as unknown as Env);
    expect(response.status).toBe(429);
    expect((await response.json() as { error: { code: string } }).error.code).toBe("RATE_LIMITED");
  });
});
