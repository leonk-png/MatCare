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
  invited_phone: string | null;
  relationship_label: string;
  status: "pending_partner" | "pending_approval" | "approved" | "revoked" | "declined";
  share_pregnancy_overview: boolean;
  share_estimated_due_date: boolean;
  share_milestones: boolean;
  share_nutrition: boolean;
  share_medical_info: boolean;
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
  accessLogs: Array<{ link_id: string; partner_user_id: string; resource: string }> = [];
  users: Record<string, {
    id: string;
    email: string;
    full_name: string;
    role: "mother" | "partner";
    phone_number: string | null;
    country: string | null;
    relationship_to_mother: string | null;
    avatar_url: string | null;
    notification_preferences: Record<string, boolean>;
    privacy_settings: Record<string, boolean>;
  }> = {
    "mother-uuid": {
      id: "mother-uuid",
      email: "mother@example.com",
      full_name: "Amina",
      role: "mother",
      phone_number: "+254700000001",
      country: "Kenya",
      relationship_to_mother: null,
      avatar_url: null,
      notification_preferences: { pregnancyUpdates: true, appointments: true, milestones: true, permissionChanges: true },
      privacy_settings: { showPhoneToMother: true, showEmailToMother: true },
    },
    "partner-uuid": {
      id: "partner-uuid",
      email: "partner@example.com",
      full_name: "Juma",
      role: "partner",
      phone_number: "+254712345678",
      country: "Kenya",
      relationship_to_mother: "Husband",
      avatar_url: null,
      notification_preferences: { pregnancyUpdates: true, appointments: true, milestones: true, permissionChanges: true },
      privacy_settings: { showPhoneToMother: true, showEmailToMother: true },
    },
    "stranger-uuid": {
      id: "stranger-uuid",
      email: "stranger@example.com",
      full_name: "Stranger",
      role: "partner",
      phone_number: "+254799999999",
      country: "Kenya",
      relationship_to_mother: "Partner",
      avatar_url: null,
      notification_preferences: { pregnancyUpdates: true, appointments: true, milestones: true, permissionChanges: true },
      privacy_settings: { showPhoneToMother: true, showEmailToMother: true },
    },
  };

  async query<Row>(text: string, params: unknown[] = []): Promise<{ rows: Row[] }> {
    let rows: unknown[] = [];

    if (text.includes("INSERT INTO users")) {
      const sub = params[0] as string;
      const id = sub === "mother-sub"
        ? "mother-uuid"
        : sub === "stranger-sub"
          ? "stranger-uuid"
          : "partner-uuid";
      rows = [{ id }];
    } else if (text.includes("SELECT role FROM users")) {
      const u = this.users[params[0] as string];
      rows = [{ role: u?.role ?? "mother" }];
    } else if (text.includes("SELECT phone_number FROM users")) {
      const u = this.users[params[0] as string];
      rows = [{ phone_number: u?.phone_number ?? null }];
    } else if (text.includes("SELECT id, email, full_name, role, phone_number")) {
      const u = this.users[params[0] as string];
      rows = u ? [u] : [];
    } else if (text.includes("UPDATE users") && text.includes("relationship_to_mother")) {
      const u = this.users[params[0] as string];
      if (u) {
        u.role = "partner";
        if (params[1]) u.full_name = params[1] as string;
        if (params[2]) u.phone_number = params[3] as string | null;
        if (params[4]) u.country = params[5] as string | null;
        if (params[6]) u.relationship_to_mother = params[7] as string | null;
        if (params[8]) u.avatar_url = params[9] as string | null;
        if (params[10]) u.notification_preferences = JSON.parse(params[10] as string);
        if (params[11]) u.privacy_settings = JSON.parse(params[11] as string);
        rows = [u];
      }
    } else if (text.includes("UPDATE users SET role")) {
      const u = this.users[params[1] as string];
      if (u) u.role = params[0] as "mother" | "partner";
      rows = [{ id: params[1], role: params[0] }];
    } else if (text.includes("SELECT id FROM users") && text.includes("phone_number = $3")) {
      const match = Object.values(this.users).find(
        (u) => u.id !== params[0] &&
          ((params[1] && u.email === params[1]) || (params[2] && u.phone_number === params[2])),
      );
      rows = match ? [{ id: match.id }] : [];
    } else if (text.includes("INSERT INTO partner_links")) {
      const link: StoredLink = {
        id: `11111111-1111-4111-8111-${String(this.links.length + 1).padStart(12, "0")}`,
        mother_user_id: params[0] as string,
        partner_user_id: null,
        invite_code: params[1] as string,
        invited_email: params[2] as string | null,
        invited_phone: params[3] as string | null,
        relationship_label: params[4] as string,
        status: "pending_partner",
        share_pregnancy_overview: params[5] as boolean,
        share_estimated_due_date: params[6] as boolean,
        share_milestones: params[7] as boolean,
        share_nutrition: params[8] as boolean,
        share_medical_info: params[9] as boolean,
        share_blood_pressure: params[10] as boolean,
        share_weight: params[11] as boolean,
        share_blood_sugar: params[12] as boolean,
        share_symptoms: params[13] as boolean,
        share_mood: params[14] as boolean,
        share_health_updates: params[15] as boolean,
        share_visit_summaries: params[16] as boolean,
        share_appointments: params[17] as boolean,
        share_baby_development: params[18] as boolean,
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
    } else if (text.includes("WHERE l.id = $1") && text.includes("JOIN users m ON m.id = l.mother_user_id")) {
      const found = this.links.find((l) => l.id === params[0]);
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
    } else if (text.includes("SET status = 'declined'")) {
      const found = this.links.find(
        (l) => l.id === params[0] && l.mother_user_id === params[1] && l.status === "pending_approval",
      );
      if (found) {
        found.status = "declined";
        found.revoked_at = "2026-12-06T02:00:00Z";
        rows = [found];
      }
    } else if (text.includes("WHERE partner_user_id = $1 AND status IN ('pending_approval', 'approved')")) {
      const found = this.links.find(
        (l) => l.partner_user_id === params[0] && ["pending_approval", "approved"].includes(l.status),
      );
      if (found) {
        found.status = "revoked";
        found.revoked_at = "2026-12-06T02:00:00Z";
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
    } else if (text.includes("WHERE l.partner_user_id = $1")) {
      const found = this.links.filter(
        (l) =>
          l.partner_user_id === params[0] ||
          (l.status === "pending_partner" &&
            ((l.invited_email && l.invited_email === params[1]) ||
              (l.invited_phone && params[2] && l.invited_phone === params[2]))),
      );
      rows = found.map((l) => ({ ...l, mother_name: "Amina", mother_email: "mother@example.com" }));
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
    } else if (text.includes("FROM health_records")) {
      rows = [{ id: "rec-1", title: "Lab Blood Panel", record_type: "lab", record_date: "2026-12-01" }];
    } else if (text.includes("INSERT INTO partner_access_logs")) {
      this.accessLogs.push({
        link_id: params[0] as string,
        partner_user_id: params[1] as string,
        resource: params[3] as string,
      });
    } else if (text.includes("INSERT INTO partner_notifications")) {
      this.notifications.push({
        id: `notif-${this.notifications.length + 1}`,
        recipient_user_id: params[0],
        category: params[2],
        title: params[3],
        body: params[4],
        is_read: false,
        created_at: "2026-12-06T01:00:00Z",
      });
    } else if (text.includes("FROM partner_notifications")) {
      rows = this.notifications.filter((n) => n.recipient_user_id === params[0]);
    }

    return { rows: rows as Row[] };
  }
}

function harness(db = new FakePartnerDb()) {
  const app = createApp({
    databaseFactory: () => db,
    verifyToken: async (token) => {
      if (token === "mother-token") {
        return { subject: "mother-sub", email: "mother@example.com", fullName: "Amina" };
      }
      if (token === "stranger-token") {
        return { subject: "stranger-sub", email: "stranger@example.com", fullName: "Stranger" };
      }
      return { subject: "partner-sub", email: "partner@example.com", fullName: "Juma" };
    },
  });
  const req = (
    path: string,
    token: "mother-token" | "partner-token" | "stranger-token",
    init: RequestInit = {},
  ) =>
    app.request(`/api${path}`, {
      ...init,
      headers: { ...(init.headers ?? {}), Authorization: `Bearer ${token}` },
    }, ENV);
  return { app, db, req };
}

describe("Partner Linking & Dashboard API", () => {
  it("enforces invite -> join -> mother approval -> permission-gated dashboard -> revoke", async () => {
    const { req, db } = harness();

    // 1. Mother creates invite sharing BP but NOT weight or medicalInfo
    const inviteRes = await req("/partner/invites", "mother-token", {
      method: "POST",
      headers: { "Content-Type": "application/json" },
      body: JSON.stringify({
        relationshipLabel: "Husband",
        permissions: { shareBloodPressure: true, shareWeight: false, shareMedicalInfo: false },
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

    // 7. Partner sees dashboard with ONLY authorized categories (BP yes, Weight & medicalInfo omitted)
    const dashRes = await req("/partner/dashboard", "partner-token");
    expect(dashRes.status).toBe(200);
    const dashJson = (await dashRes.json()) as {
      data: {
        connected: boolean;
        pregnancyOverview: { pregnancyWeek: number };
        appointments: unknown[];
        health: { bloodPressure?: unknown[]; weight?: unknown[]; medicalInfo?: unknown[] };
      };
    };
    expect(dashJson.data.connected).toBe(true);
    expect(dashJson.data.pregnancyOverview.pregnancyWeek).toBe(27);
    expect(dashJson.data.appointments.length).toBe(1);
    expect(dashJson.data.health.bloodPressure?.length).toBe(1);
    expect(dashJson.data.health.weight).toBeUndefined();
    expect(dashJson.data.health.medicalInfo).toBeUndefined();
    expect(db.accessLogs.length).toBe(1);

    // 8. Unrelated third user cannot access mother's dashboard
    const strangerDash = await req("/partner/dashboard", "stranger-token");
    expect((await strangerDash.json()) as { data: { connected: boolean } }).toMatchObject({
      data: { connected: false },
    });

    // 9. Mother revokes link -> partner immediately loses access
    const revokeRes = await req(`/partner/links/${linkId}/revoke`, "mother-token", {
      method: "POST",
    });
    expect(revokeRes.status).toBe(200);

    const afterRevokeDash = await req("/partner/dashboard", "partner-token");
    expect((await afterRevokeDash.json()) as { data: { connected: boolean } }).toMatchObject({
      data: { connected: false },
    });
  });

  it("supports partner profile registration, phone/email invite acceptance, decline, and disconnect", async () => {
    const { req } = harness();

    // 1. Partner saves profile metadata
    const profileRes = await req("/partner/profile", "partner-token", {
      method: "PUT",
      headers: { "Content-Type": "application/json" },
      body: JSON.stringify({
        fullName: "Juma Otieno",
        phoneNumber: "+254712345678",
        country: "Kenya",
        relationship: "Husband",
      }),
    });
    expect(profileRes.status).toBe(200);
    const profileJson = (await profileRes.json()) as {
      data: { fullName: string; country: string; relationship: string };
    };
    expect(profileJson.data.fullName).toBe("Juma Otieno");
    expect(profileJson.data.country).toBe("Kenya");
    expect(profileJson.data.relationship).toBe("Husband");

    // 2. Mother invites partner by phone -> partner sees invite in my-links, accepts, mother declines
    const invite1 = await req("/partner/invites", "mother-token", {
      method: "POST",
      headers: { "Content-Type": "application/json" },
      body: JSON.stringify({
        invitedPhone: "+254712345678",
        relationshipLabel: "Husband",
      }),
    });
    expect(invite1.status).toBe(201);
    const link1Id = ((await invite1.json()) as { data: { id: string } }).data.id;

    // Even with matching phone, partner is NOT connected until accept + mother approval
    const dashBefore = await req("/partner/dashboard", "partner-token");
    expect((await dashBefore.json()) as { data: { connected: boolean } }).toMatchObject({
      data: { connected: false },
    });

    const acceptRes = await req(`/partner/links/${link1Id}/accept-invite`, "partner-token", {
      method: "POST",
    });
    expect(acceptRes.status).toBe(200);

    const declineRes = await req(`/partner/links/${link1Id}/decline`, "mother-token", {
      method: "POST",
    });
    expect(declineRes.status).toBe(200);

    // 3. New invite -> accept -> approve -> partner disconnects cleanly
    const invite2 = await req("/partner/invites", "mother-token", {
      method: "POST",
      headers: { "Content-Type": "application/json" },
      body: JSON.stringify({
        invitedEmail: "partner@example.com",
        relationshipLabel: "Husband",
      }),
    });
    const link2Id = ((await invite2.json()) as { data: { id: string } }).data.id;
    await req(`/partner/links/${link2Id}/accept-invite`, "partner-token", { method: "POST" });
    await req(`/partner/links/${link2Id}/approve`, "mother-token", { method: "POST" });

    const disconnectRes = await req("/partner/disconnect", "partner-token", {
      method: "POST",
    });
    expect(disconnectRes.status).toBe(200);

    const dashAfterDisconnect = await req("/partner/dashboard", "partner-token");
    expect((await dashAfterDisconnect.json()) as { data: { connected: boolean } }).toMatchObject({
      data: { connected: false },
    });
  });
});
