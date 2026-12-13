import { describe, expect, it } from "vitest";
import { createApp } from "../src/app.js";
import type { Database } from "../src/types/context.js";

const env = {
  APP_ENV: "test", API_VERSION: "1", CORS_ORIGINS: "https://matcare.example",
  DATABASE_URL: "postgres://test", AUTH_JWT_ISSUER: "https://issuer.example",
  AUTH_JWT_AUDIENCE: "api", AUTH_JWT_JWKS_URL: "https://issuer.example/jwks",
} as unknown as Env;

class ShareDatabase implements Database {
  readonly calls: Array<{ text: string; params: unknown[] }> = [];
  shareHash: string | null = null;
  readonly revokedHashes = new Set<string>();
  revoked = false;
  shareMedical = true;
  shareEmergencyContact = false;
  async query<Row>(text: string, params: unknown[] = []): Promise<{ rows: Row[] }> {
    this.calls.push({ text, params });
    let rows: unknown[] = [];
    if (text.includes("INSERT INTO users")) rows = [{ id: "user-row-1" }];
    if (text.includes("INSERT INTO health_summary_shares")) {
      if (this.shareHash) this.revokedHashes.add(this.shareHash);
      this.shareHash = params[1] as string;
      this.revoked = false;
      this.shareMedical = params[2] as boolean;
      this.shareEmergencyContact = params[3] as boolean;
      rows = [{ expires_at: "2099-01-01T00:00:00.000Z" }];
    }
    if (text.startsWith("UPDATE health_summary_shares")) this.revoked = true;
    const oldLinkRevoked = this.revokedHashes.has(params[0] as string);
    if (text.includes("FROM health_summary_shares s JOIN users") && (params[0] === this.shareHash || oldLinkRevoked)) rows = [{
      id: "share-row", user_id: "user-row-1", expires_at: "2099-01-01T00:00:00.000Z",
      full_name: "Amina Patient", share_medical: this.shareMedical, share_emergency_contact: this.shareEmergencyContact,
      pregnancy_status: "active", pregnancy_start_date: "2026-01-01", estimated_due_date: "2026-10-08",
      blood_type: "O+", allergies: ["Peanuts"], conditions: ["Asthma"], contact_name: null,
      contact_phone: "+254700000000", contact_relation: "Partner", updated_at: "2026-05-01T00:00:00.000Z",
      revoked_at: this.revoked || oldLinkRevoked ? "2026-05-01T00:00:00.000Z" : null,
    }];
    return { rows: rows as Row[] };
  }
}

describe("secure health summary shares", () => {
  it("issues an opaque token, fetches only permitted current profile fields, and scopes revocation to the account", async () => {
    const db = new ShareDatabase();
    const app = createApp({
      databaseFactory: () => db,
      verifyToken: async () => ({ subject: "clerk-user-1", email: "patient@example.com", fullName: "Amina Patient" }),
    });
    const created = await app.request("/api/health-summary/share", {
      method: "POST", headers: { Authorization: "Bearer patient", "Content-Type": "application/json" },
      body: JSON.stringify({ shareMedical: true, shareEmergencyContact: false }),
    }, env);
    expect(created.status).toBe(201);
    const createdData = (await created.json() as { data: { token: string } }).data;
    expect(createdData.token).toHaveLength(43);
    const insert = db.calls.find((call) => call.text.includes("INSERT INTO health_summary_shares"))!;
    expect(insert.params[1]).not.toBe(createdData.token);
    expect(insert.params.slice(2)).toEqual([true, false]);

    const view = await app.request("/api/health-summary/view", {
      method: "POST", headers: { "Content-Type": "application/json" },
      body: JSON.stringify({ token: createdData.token }),
    }, env);
    expect(view.status).toBe(200);
    const body = await view.json() as { data: Record<string, unknown> };
    expect(body.data).toMatchObject({
      patientName: "Amina Patient", pregnancyWeek: expect.any(Number), bloodType: "O+",
      allergies: ["Peanuts"], medicalHistory: ["Asthma"], emergencyContact: null,
    });
    expect(body.data).not.toHaveProperty("user_id");

    const replacement = await app.request("/api/health-summary/share", {
      method: "POST", headers: { Authorization: "Bearer patient", "Content-Type": "application/json" },
      body: JSON.stringify({ shareMedical: false, shareEmergencyContact: true }),
    }, env);
    const replacementToken = (await replacement.json() as { data: { token: string } }).data.token;
    const oldLink = await app.request("/api/health-summary/view", {
      method: "POST", headers: { "Content-Type": "application/json" },
      body: JSON.stringify({ token: createdData.token }),
    }, env);
    expect(oldLink.status).toBe(410);
    const limited = await app.request("/api/health-summary/view", {
      method: "POST", headers: { "Content-Type": "application/json" },
      body: JSON.stringify({ token: replacementToken }),
    }, env);
    const limitedData = (await limited.json() as { data: Record<string, unknown> }).data;
    expect(limitedData).toMatchObject({
      pregnancyStatus: null, pregnancyWeek: null, lastMenstrualPeriod: null,
      expectedDeliveryDate: null, bloodType: null, allergies: [], medicalHistory: [],
    });
    expect(limitedData.emergencyContact).toMatchObject({ phone: "+254700000000" });

    const revoked = await app.request("/api/health-summary/share", {
      method: "DELETE", headers: { Authorization: "Bearer patient" },
    }, env);
    expect(revoked.status).toBe(200);
    const revokeCall = db.calls.find((call) => call.text.startsWith("UPDATE health_summary_shares"))!;
    expect(revokeCall.params).toEqual(["user-row-1"]);
  });
});
