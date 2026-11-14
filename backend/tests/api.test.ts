import { describe, expect, it } from "vitest";
import { createApp } from "../src/app.js";
import { authorize } from "../src/middleware/auth.js";
import { Hono } from "hono";
import type { Database } from "../src/types/context.js";

const ENV = { APP_ENV: "test", API_VERSION: "1", CORS_ORIGINS: "https://matcare.example", DATABASE_URL: "postgres://test", AUTH_JWT_ISSUER: "https://issuer.example", AUTH_JWT_AUDIENCE: "https://api.example", AUTH_JWT_JWKS_URL: "https://issuer.example/.well-known/jwks.json" } as unknown as Env;
const pregnancy = { id: "11111111-1111-4111-8111-111111111111", pregnancy_start_date: "2026-01-01", estimated_due_date: "2026-10-08", pregnancy_status: "active" };
const appointment = { id: "22222222-2222-4222-8222-222222222222", pregnancy_profile_id: pregnancy.id, title: "Antenatal visit", appointment_type: "antenatal", appointment_date: "2026-12-01", appointment_time: null, location: "Clinic", notes: null, status: "scheduled" };

class FakeDatabase implements Database {
  readonly calls: Array<{ text: string; params: unknown[] }> = [];
  async query<Row>(text: string, params: unknown[] = []): Promise<{ rows: Row[] }> {
    this.calls.push({ text, params });
    let rows: unknown[] = [];
    if (text.includes("INSERT INTO users")) rows = [{ id: params[0] === "user-b" ? "db-user-b" : "db-user-a" }];
    else if (text.includes("SELECT pregnancy_start_date") && text.includes("WHERE id")) rows = params[1] === "db-user-a" ? [pregnancy] : [];
    else if (text.includes("SELECT id, pregnancy_start_date") && text.includes("WHERE user_id")) rows = params[0] === "db-user-a" ? [pregnancy] : [];
    else if (text.includes("SELECT id, pregnancy_start_date") && text.includes("WHERE id")) rows = params[1] === "db-user-a" ? [pregnancy] : [];
    else if (text.includes("INSERT INTO pregnancy_profiles")) rows = [{ ...pregnancy, pregnancy_start_date: params[1], estimated_due_date: params[2] }];
    else if (text.includes("UPDATE pregnancy_profiles")) rows = params[1] === "db-user-a" ? [pregnancy] : [];
    else if (text.includes("INSERT INTO appointments")) rows = [{ ...appointment, title: params[2], appointment_date: params[4] }];
    else if (text.includes("SELECT id, pregnancy_profile_id") && text.includes("WHERE user_id")) rows = params[0] === "db-user-a" ? [appointment] : [];
    else if (text.includes("SELECT id, pregnancy_profile_id") && text.includes("WHERE id")) rows = params[1] === "db-user-a" ? [appointment] : [];
    else if (text.includes("UPDATE appointments")) rows = params[1] === "db-user-a" ? [appointment] : [];
    else if (text.includes("SELECT id, email, full_name")) rows = [{ id: "db-user-a", email: "a@example.com", full_name: "User A" }];
    return { rows: rows as Row[] };
  }
}

function harness(db = new FakeDatabase()) {
  const app = createApp({ databaseFactory: () => db, verifyToken: async (token) => ({ subject: token === "user-b" ? "user-b" : "user-a", email: `${token === "user-b" ? "b" : "a"}@example.com`, fullName: null }) });
  const request = (path: string, init: RequestInit = {}, token = "user-a") => app.request(`/api${path}`, { ...init, headers: { ...(init.headers ?? {}), Authorization: `Bearer ${token}` } }, ENV);
  return { app, db, request };
}

describe("MatCare Worker API", () => {
  it("serves the public health check without requiring a database", async () => {
    const app = createApp();
    const response = await app.request("/api/health", {}, { ...ENV, DATABASE_URL: "" });
    expect(response.status).toBe(200);
    expect(await response.json()).toMatchObject({ success: true, data: { status: "ok", environment: "test", version: "1" } });
  });

  it("rejects missing and invalid authentication", async () => {
    const { app } = harness();
    const missing = await app.request("/api/profile", {}, ENV);
    expect(missing.status).toBe(401);
    const invalidApp = createApp({ verifyToken: async () => null });
    const invalid = await invalidApp.request("/api/profile", { headers: { Authorization: "Bearer bad" } }, ENV);
    expect(invalid.status).toBe(401);
  });

  it("keeps protected routes disabled when identity provider is not configured", async () => {
    const { app } = harness();
    const response = await app.request("/api/profile", { headers: { Authorization: "Bearer token" } }, { ...ENV, AUTH_JWT_ISSUER: "", AUTH_JWT_AUDIENCE: "", AUTH_JWT_JWKS_URL: "" });
    expect(response.status).toBe(503);
  });

  it("keeps protected routes disabled when the JWT audience is not configured", async () => {
    const { app } = harness();
    const response = await app.request("/api/profile", { headers: { Authorization: "Bearer token" } }, { ...ENV, AUTH_JWT_AUDIENCE: "" });
    expect(response.status).toBe(503);
  });

  it("returns forbidden when an authorization policy denies the identity", async () => {
    const app = new Hono<{ Variables: { identity: { subject: string; email: string | null; fullName: string | null } } }>();
    app.use("/private", async (c, next) => { c.set("identity", { subject: "user-a", email: null, fullName: null }); await next(); });
    app.get("/private", authorize(() => false), (c) => c.text("unreachable"));
    const response = await app.request("/private");
    expect(response.status).toBe(403);
  });

  it("returns safe validation errors for bad JSON and pregnancy dates", async () => {
    const { request } = harness();
    const malformed = await request("/pregnancy", { method: "POST", headers: { "Content-Type": "application/json" }, body: "{" });
    expect(malformed.status).toBe(400);
    const invalid = await request("/pregnancy", { method: "POST", headers: { "Content-Type": "application/json" }, body: JSON.stringify({ pregnancyStartDate: "2026-12-01", estimatedDueDate: "2026-10-01" }) });
    expect(invalid.status).toBe(422);
    expect((await invalid.json() as { error: { code: string } }).error.code).toBe("VALIDATION_ERROR");
  });

  it("implements pregnancy create, list, retrieve, and update routes with owner scopes", async () => {
    const { request, db } = harness();
    expect((await request("/pregnancy", { method: "POST", headers: { "Content-Type": "application/json" }, body: JSON.stringify({ pregnancyStartDate: "2026-01-01", estimatedDueDate: "2026-10-08" }) })).status).toBe(201);
    expect((await request("/pregnancy")).status).toBe(200);
    expect((await request(`/pregnancy/${pregnancy.id}`)).status).toBe(200);
    expect((await request(`/pregnancy/${pregnancy.id}`, { method: "PUT", headers: { "Content-Type": "application/json" }, body: JSON.stringify({ pregnancyStatus: "completed" }) })).status).toBe(200);
    const privateQueries = db.calls.filter((call) => call.text.includes("pregnancy_profiles"));
    expect(privateQueries.every((call) => call.text.includes("user_id"))).toBe(true);
    const otherUser = await request(`/pregnancy/${pregnancy.id}`, {}, "user-b");
    expect(otherUser.status).toBe(404);
  });

  it("implements appointment CRUD and scopes lookups to the current user", async () => {
    const { request, db } = harness();
    const create = await request("/appointments", { method: "POST", headers: { "Content-Type": "application/json" }, body: JSON.stringify({ title: "Antenatal visit", appointmentDate: "2026-12-01", pregnancyProfileId: pregnancy.id }) });
    expect(create.status).toBe(201);
    expect((await request("/appointments")).status).toBe(200);
    expect((await request(`/appointments/${appointment.id}`)).status).toBe(200);
    expect((await request(`/appointments/${appointment.id}`, { method: "PUT", headers: { "Content-Type": "application/json" }, body: JSON.stringify({ title: "Updated visit" }) })).status).toBe(200);
    expect((await request(`/appointments/${appointment.id}`, { method: "DELETE" })).status).toBe(200);
    const appointmentQueries = db.calls.filter((call) => call.text.includes("appointments"));
    expect(appointmentQueries.filter((call) => /SELECT|UPDATE/.test(call.text)).every((call) => call.text.includes("user_id"))).toBe(true);
  });

  it("returns consistent empty education responses and handles DB failures safely", async () => {
    const { request } = harness();
    expect((await request("/education/46")).status).toBe(400);
    expect((await request("/education/20")).status).toBe(200);
    const broken = createApp({ verifyToken: async () => ({ subject: "user-a", email: "a@example.com", fullName: null }), databaseFactory: () => ({ query: async () => { throw new Error("sensitive database message"); } }) });
    const response = await broken.request("/api/profile", { headers: { Authorization: "Bearer token" } }, ENV);
    expect(response.status).toBe(500);
    expect(await response.text()).not.toContain("sensitive database message");
  });
});
