import { describe, expect, it } from "vitest";
import { createApp } from "../src/app.js";
import type { Database } from "../src/types/context.js";

const ENV = {
  APP_ENV: "test",
  API_VERSION: "1",
  CORS_ORIGINS: "https://matcare.example",
  DATABASE_URL: "postgres://test",
  AUTH_JWT_ISSUER: "https://issuer.example",
  AUTH_JWT_AUDIENCE: "https://api.example",
  AUTH_JWT_JWKS_URL: "https://issuer.example/.well-known/jwks.json",
} as unknown as Env;

interface StoredLink {
  id: string;
  mother_user_id: string;
  partner_user_id: string | null;
  invite_code: string;
  invited_email: string | null;
  relationship_label: string;
  status: "pending_partner" | "pending_approval" | "approved" | "revoked" | "declined";
  share_pregnancy_overview: boolean;
  share_blood_pressure: boolean;
  share_weight: boolean;
  share_blood_sugar: boolean;
  share_symptoms: boolean;
  share_mood: boolean;
  share_health_updates: boolean;
  share_visit_summaries: boolean;
  share_appointments: boolean;
  share_baby_development: boolean;
  expires_at: string;
  approved_at: string | null;
  revoked_at: string | null;
  created_at: string;
  updated_at: string;
}

class FakePartnerDb implements Database {
  links: StoredLink[] = [];
  notifications: Array<Record<string, unknown>> = [];

  async query<Row>(text: string, params: unknown[] = []): Promise<{ rows: Row[] }> {
    let rows: unknown[] = [];

    if (text.includes("INSERT INTO users")) {
      const sub = params[0] as string;
      rows = [{ id: sub === "mother-sub" ? "mother-uuid" : "partner-uuid" }];
    } else if (text.includes("SELECT role FROM users")) {
      rows = [{ role: params[0] === "partner-uuid" ? "partner" : "mother" }];
    } else if (text.includes("UPDATE users SET role")) {
      rows = [{ id: params[1], role: params[0] }];
    } else if (text.includes("INSERT INTO partner_links")) {
      const link: StoredLink = {
        id: "11111111-1111-4111-8111-111111111111",
        mother_user_id: params[0] as string,
        partner_user_id: null,
        invite_code: params[1] as string,
        invited_email: params[2] as string | null,
        relationship_label: params[3] as string,
        status: "pending_partner",
        share_pregnancy_overview: params[4] as boolean,
        share_blood_pressure: params[5] as boolean,
        share_weight: params[6] as boolean,
        share_blood_sugar: params[7] as boolean,
        share_symptoms: params[8] as boolean,
        share_mood: params[9] as boolean,
        share_health_updates: params[10] as boolean,
        share_visit_summaries: params[11] as boolean,
        share_appointments: params[12] as boolean,
        share_baby_development: params[13] as boolean,
        expires_at: "2026-12-31T00:00:00Z",
        approved_at: null,
        revoked_at: null,
        created_at: "2026-12-06T00:00:00Z",
        updated_at: "2026-12-06T00:00:00Z",
      };
      this.links.push(link);
      rows = [link];
    } else if (text.includes("WHERE l.invite_code = $1")) {
      const found = this.links.find((l) => l.invite_code === params[0]);
      rows = found ? [{ ...found, mother_name: "Amina", mother_email: "mother@example.com" }] : [];
    } else if (text.includes("SET partner_user_id = $1, status = 'pending_approval'")) {
      const found = this.links.find((l) => l.id === params[1]);
      if (found) {
        found.partner_user_id = params[0] as string;
        found.status = "pending_approval";
        rows = [found];
      }
    } else if (text.includes("SET status = 'approved'")) {
      const found = this.links.find(
        (l) => l.id === params[0] && l.mother_user_id === params[1] && l.partner_user_id && l.status === "pending_approval",
      );
      if (found) {
        found.status = "approved";
        found.approved_at = "2026-12-06T01:00:00Z";
        rows = [found];
      }
    } else if (text.includes("SET status = 'revoked'")) {
      const found = this.links.find(
        (l) => l.id === params[0] && l.mother_user_id === params[1] && ["pending_partner", "pending_approval", "approved"].includes(l.status),
      );
      if (found) {
        found.status = "revoked";
        found.revoked_at = "2026-12-06T02:00:00Z";
        rows = [found];
      }
    } else if (text.includes("WHERE l.partner_user_id = $1 AND l.status = 'approved'")) {
      const found = this.links.find((l) => l.partner_user_id === params[0] && l.status === "approved");
      rows = found
        ? [{
            ...found,
            mother_name: "Amina",
            mother_email: "mother@example.com",
            partner_name: "Juma",
            partner_email: "partner@example.com",
          }]
        : [];
    } else if (text.includes("FROM pregnancy_profile_timeline")) {
      rows = [{
        id: "preg-1",
        pregnancy_start_date: "2026-06-01",
        estimated_due_date: "2027-03-08",
        pregnancy_status: "active",
        pregnancy_week: 27,
      }];
    } else if (text.includes("FROM appointments")) {
      rows = [{
        id: "appt-1",
        title: "Antenatal Checkup",
        appointment_type: "antenatal",
        appointment_date: "2026-12-20",
        appointment_time: "10:00:00",
        location: "MatCare Clinic",
        notes: "Bring lab card",
        status: "scheduled",
      }];
    } else if (text.includes("FROM blood_pressure_logs")) {
      rows = [{ id: "bp-1", systolic: 118, diastolic: 76, recorded_at: "2026-12-05T09:00:00Z" }];
    } else if (text.includes("FROM weight_logs")) {
      rows = [{ id: "w-1", value: 64.0, unit: "kg", recorded_at: "2026-12-05T09:00:00Z" }];
    } else if (text.includes("INSERT INTO partner_notifications")) {
      this.notifications.push({
        id: `notif-${this.notifications.length + 1}`,
        category: params[2],
        title: params[3],
        body: params[4],
        is_read: false,
        created_at: "2026-12-06T01:00:00Z",
      });
    } else if (text.includes("FROM partner_notifications")) {
      rows = this.notifications;
    }

    return { rows: rows as Row[] };
  }
}

function harness(db = new FakePartnerDb()) {
  const app = createApp({
    databaseFactory: () => db,
    verifyToken: async (token) =>
      token === "mother-token"
        ? { subject: "mother-sub", email: "mother@example.com", fullName: "Amina" }
        : { subject: "partner-sub", email: "partner@example.com", fullName: "Juma" },
  });
  const req = (path: string, token: "mother-token" | "partner-token", init: RequestInit = {}) =>
    app.request(`/api${path}`, {
      ...init,
      headers: { ...(init.headers ?? {}), Authorization: `Bearer ${token}` },
    }, ENV);
  return { app, db, req };
}

describe("Partner Linking & Dashboard API", () => {
  it("enforces invite -> join -> mother approval -> permission-gated dashboard -> revoke", async () => {
    const { req } = harness();

    // 1. Mother creates invite sharing BP but NOT weight
    const inviteRes = await req("/partner/invites", "mother-token", {
      method: "POST",
      headers: { "Content-Type": "application/json" },
      body: JSON.stringify({
        relationshipLabel: "Husband",
        permissions: { shareBloodPressure: true, shareWeight: false },
      }),
    });
    expect(inviteRes.status).toBe(201);
    const inviteBody = (await inviteRes.json()) as { data: { id: string; inviteCode: string } };
    const code = inviteBody.data.inviteCode;
    const linkId = inviteBody.data.id;

    // 2. Mother cannot self-link
    const selfJoinRes = await req("/partner/join", "mother-token", {
      method: "POST",
      headers: { "Content-Type": "application/json" },
      body: JSON.stringify({ inviteCode: code }),
    });
    expect(selfJoinRes.status).toBe(422);

    // 3. Partner joins with code -> pending_approval
    const joinRes = await req("/partner/join", "partner-token", {
      method: "POST",
      headers: { "Content-Type": "application/json" },
      body: JSON.stringify({ inviteCode: code }),
    });
    expect(joinRes.status).toBe(201);

    // 4. Partner cannot approve their own link
    const selfApproveRes = await req(`/partner/links/${linkId}/approve`, "partner-token", {
      method: "POST",
    });
    expect(selfApproveRes.status).toBe(404);

    // 5. Partner cannot see dashboard before approval
    const beforeDash = await req("/partner/dashboard", "partner-token");
    expect(beforeDash.status).toBe(200);
    expect((await beforeDash.json()) as { data: { connected: boolean } }).toMatchObject({
      data: { connected: false },
    });

    // 6. Mother approves link
    const approveRes = await req(`/partner/links/${linkId}/approve`, "mother-token", {
      method: "POST",
    });
    expect(approveRes.status).toBe(200);

    // 7. Partner sees dashboard with ONLY authorized categories (BP yes, Weight omitted)
    const dashRes = await req("/partner/dashboard", "partner-token");
    expect(dashRes.status).toBe(200);
    const dashJson = (await dashRes.json()) as {
      data: {
        connected: boolean;
        pregnancyOverview: { pregnancyWeek: number };
        appointments: unknown[];
        health: { bloodPressure?: unknown[]; weight?: unknown[] };
      };
    };
    expect(dashJson.data.connected).toBe(true);
    expect(dashJson.data.pregnancyOverview.pregnancyWeek).toBe(27);
    expect(dashJson.data.appointments.length).toBe(1);
    expect(dashJson.data.health.bloodPressure?.length).toBe(1);
    expect(dashJson.data.health.weight).toBeUndefined();

    // 8. Mother revokes link -> partner immediately loses access
    const revokeRes = await req(`/partner/links/${linkId}/revoke`, "mother-token", {
      method: "POST",
    });
    expect(revokeRes.status).toBe(200);

    const afterRevokeDash = await req("/partner/dashboard", "partner-token");
    expect((await afterRevokeDash.json()) as { data: { connected: boolean } }).toMatchObject({
      data: { connected: false },
    });
  });
});
