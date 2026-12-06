import { Hono, type Context as HonoContext } from "hono";
import { z } from "zod";
import {
  partnerInviteCreateSchema,
  partnerJoinSchema,
  partnerPermissionsSchema,
  partnerRoleSchema,
} from "../schemas/api.js";
import { resolveUserId } from "../repositories/users.js";
import type { Database, Identity, Variables } from "../types/context.js";
import { failure, HttpError, readJson, success } from "../utils/responses.js";

type Bindings = { Bindings: Env; Variables: Variables };
type ResolvedContext = { db: Database; identity: Identity };
type RequestContext = HonoContext<Bindings>;

const uuid = z.uuid();

interface PartnerLinkRow {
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
  mother_name?: string | null;
  mother_email?: string | null;
  partner_name?: string | null;
  partner_email?: string | null;
}

function validId(raw: string): string {
  const parsed = uuid.safeParse(raw);
  if (!parsed.success) throw new HttpError(400, "INVALID_ID", "The record id must be a UUID.");
  return parsed.data;
}

function generateInviteCode(): string {
  const alphabet = "ABCDEFGHJKLMNPQRSTUVWXYZ23456789";
  const bytes = new Uint8Array(8);
  crypto.getRandomValues(bytes);
  let code = "";
  for (const byte of bytes) {
    code += alphabet[byte % alphabet.length];
  }
  return code;
}

function serializePermissions(row: PartnerLinkRow) {
  return {
    sharePregnancyOverview: row.share_pregnancy_overview,
    shareBloodPressure: row.share_blood_pressure,
    shareWeight: row.share_weight,
    shareBloodSugar: row.share_blood_sugar,
    shareSymptoms: row.share_symptoms,
    shareMood: row.share_mood,
    shareHealthUpdates: row.share_health_updates,
    shareVisitSummaries: row.share_visit_summaries,
    shareAppointments: row.share_appointments,
    shareBabyDevelopment: row.share_baby_development,
  };
}

function serializeLink(row: PartnerLinkRow) {
  return {
    id: row.id,
    inviteCode: row.invite_code,
    invitedEmail: row.invited_email,
    relationshipLabel: row.relationship_label,
    status: row.status,
    motherName: row.mother_name ?? null,
    motherEmail: row.mother_email ?? null,
    partnerName: row.partner_name ?? null,
    partnerEmail: row.partner_email ?? null,
    permissions: serializePermissions(row),
    expiresAt: row.expires_at,
    approvedAt: row.approved_at,
    revokedAt: row.revoked_at,
    createdAt: row.created_at,
    updatedAt: row.updated_at,
  };
}

async function createPartnerNotification(
  db: Database,
  params: {
    recipientUserId: string;
    linkId: string;
    category: "pregnancy_update" | "appointment" | "health_alert" | "shared_data" | "missed_appointment";
    title: string;
    body: string;
    metadata?: Record<string, unknown>;
  },
) {
  await db.query(
    `INSERT INTO partner_notifications (recipient_user_id, link_id, category, title, body, metadata)
     VALUES ($1, $2, $3, $4, $5, $6::jsonb)`,
    [
      params.recipientUserId,
      params.linkId,
      params.category,
      params.title,
      params.body,
      JSON.stringify(params.metadata ?? {}),
    ],
  );
}

export function createPartnerRoutes(resolve: (c: RequestContext) => Promise<ResolvedContext>) {
  const routes = new Hono<Bindings>();

  // ── Role Management ──────────────────────────────────────────────────────

  routes.get("/partner/role", async (c) => {
    const { db, identity } = await resolve(c);
    const userId = await resolveUserId(db, identity);
    const userResult = await db.query<{ role: "mother" | "partner" }>(
      "SELECT role FROM users WHERE id = $1",
      [userId],
    );
    const role = userResult.rows[0]?.role ?? "mother";
    const linkResult = await db.query<PartnerLinkRow>(
      `SELECT l.*, m.full_name AS mother_name, m.email AS mother_email,
              p.full_name AS partner_name, p.email AS partner_email
       FROM partner_links l
       JOIN users m ON m.id = l.mother_user_id
       LEFT JOIN users p ON p.id = l.partner_user_id
       WHERE l.partner_user_id = $1 AND l.status IN ('pending_approval', 'approved')
       ORDER BY l.updated_at DESC
       LIMIT 1`,
      [userId],
    );
    return success(c, {
      role,
      activePartnerLink: linkResult.rows[0] ? serializeLink(linkResult.rows[0]) : null,
    });
  });

  routes.put("/partner/role", async (c) => {
    const { db, identity } = await resolve(c);
    const input = await readJson(c, partnerRoleSchema);
    const userId = await resolveUserId(db, identity);
    const result = await db.query<{ id: string; role: "mother" | "partner" }>(
      "UPDATE users SET role = $1 WHERE id = $2 RETURNING id, role",
      [input.role, userId],
    );
    return success(c, result.rows[0], "Role updated");
  });

  // ── Mother-Side Invite & Permission Management ───────────────────────────

  routes.post("/partner/invites", async (c) => {
    const { db, identity } = await resolve(c);
    const input = await readJson(c, partnerInviteCreateSchema);
    const motherUserId = await resolveUserId(db, identity);
    const invitedEmail = input.invitedEmail ? input.invitedEmail.toLowerCase() : null;
    if (invitedEmail && identity.email && invitedEmail === identity.email.toLowerCase()) {
      throw new HttpError(422, "SELF_INVITE_NOT_ALLOWED", "You cannot invite your own account as a partner.");
    }

    const p = input.permissions ?? {};
    const inviteCode = generateInviteCode();
    const result = await db.query<PartnerLinkRow>(
      `INSERT INTO partner_links (
        mother_user_id, invite_code, invited_email, relationship_label, status,
        share_pregnancy_overview, share_blood_pressure, share_weight, share_blood_sugar,
        share_symptoms, share_mood, share_health_updates, share_visit_summaries,
        share_appointments, share_baby_development
      ) VALUES (
        $1, $2, $3, $4, 'pending_partner',
        $5, $6, $7, $8, $9, $10, $11, $12, $13, $14
      )
      RETURNING *`,
      [
        motherUserId,
        inviteCode,
        invitedEmail,
        input.relationshipLabel,
        p.sharePregnancyOverview ?? true,
        p.shareBloodPressure ?? false,
        p.shareWeight ?? false,
        p.shareBloodSugar ?? false,
        p.shareSymptoms ?? false,
        p.shareMood ?? false,
        p.shareHealthUpdates ?? false,
        p.shareVisitSummaries ?? false,
        p.shareAppointments ?? true,
        p.shareBabyDevelopment ?? true,
      ],
    );
    return success(c, serializeLink(result.rows[0]!), "Partner invitation created", 201);
  });

  routes.get("/partner/links", async (c) => {
    const { db, identity } = await resolve(c);
    const motherUserId = await resolveUserId(db, identity);
    const result = await db.query<PartnerLinkRow>(
      `SELECT l.*, p.full_name AS partner_name, p.email AS partner_email
       FROM partner_links l
       LEFT JOIN users p ON p.id = l.partner_user_id
       WHERE l.mother_user_id = $1
       ORDER BY l.created_at DESC
       LIMIT 50`,
      [motherUserId],
    );
    return success(c, result.rows.map(serializeLink));
  });

  routes.post("/partner/links/:id/approve", async (c) => {
    const { db, identity } = await resolve(c);
    const motherUserId = await resolveUserId(db, identity);
    const id = validId(c.req.param("id"));

    const result = await db.query<PartnerLinkRow>(
      `UPDATE partner_links
       SET status = 'approved', approved_at = NOW(), revoked_at = NULL
       WHERE id = $1 AND mother_user_id = $2 AND partner_user_id IS NOT NULL AND status = 'pending_approval'
       RETURNING *`,
      [id, motherUserId],
    );
    const link = result.rows[0];
    if (!link) {
      return failure(
        c,
        "LINK_NOT_APPROVABLE",
        "No pending partner request was found to approve.",
        404,
      );
    }

    if (link.partner_user_id) {
      await createPartnerNotification(db, {
        recipientUserId: link.partner_user_id,
        linkId: link.id,
        category: "shared_data",
        title: "Connection Approved",
        body: `${identity.fullName ?? "Your partner"} approved your MatCare Partner connection.`,
      });
    }

    return success(c, serializeLink(link), "Partner connection approved");
  });

  routes.post("/partner/links/:id/revoke", async (c) => {
    const { db, identity } = await resolve(c);
    const motherUserId = await resolveUserId(db, identity);
    const id = validId(c.req.param("id"));

    const result = await db.query<PartnerLinkRow>(
      `UPDATE partner_links
       SET status = 'revoked', revoked_at = NOW()
       WHERE id = $1 AND mother_user_id = $2 AND status IN ('pending_partner', 'pending_approval', 'approved')
       RETURNING *`,
      [id, motherUserId],
    );
    const link = result.rows[0];
    if (!link) {
      return failure(c, "NOT_FOUND", "Partner link not found.", 404);
    }

    if (link.partner_user_id) {
      await createPartnerNotification(db, {
        recipientUserId: link.partner_user_id,
        linkId: link.id,
        category: "pregnancy_update",
        title: "Access Updated",
        body: "Your partner access has been revoked.",
      });
    }

    return success(c, serializeLink(link), "Partner access revoked");
  });

  routes.put("/partner/links/:id/permissions", async (c) => {
    const { db, identity } = await resolve(c);
    const motherUserId = await resolveUserId(db, identity);
    const id = validId(c.req.param("id"));
    const input = await readJson(
      c,
      partnerPermissionsSchema.refine((v) => Object.keys(v).length > 0, {
        message: "Provide at least one permission to update.",
      }),
    );

    const fieldMap: Array<[keyof typeof input, string]> = [
      ["sharePregnancyOverview", "share_pregnancy_overview"],
      ["shareBloodPressure", "share_blood_pressure"],
      ["shareWeight", "share_weight"],
      ["shareBloodSugar", "share_blood_sugar"],
      ["shareSymptoms", "share_symptoms"],
      ["shareMood", "share_mood"],
      ["shareHealthUpdates", "share_health_updates"],
      ["shareVisitSummaries", "share_visit_summaries"],
      ["shareAppointments", "share_appointments"],
      ["shareBabyDevelopment", "share_baby_development"],
    ];

    const values: unknown[] = [id, motherUserId];
    const sets: string[] = [];
    for (const [key, column] of fieldMap) {
      if (input[key] !== undefined) {
        values.push(input[key]);
        sets.push(`${column} = $${values.length}`);
      }
    }

    const result = await db.query<PartnerLinkRow>(
      `UPDATE partner_links
       SET ${sets.join(", ")}
       WHERE id = $1 AND mother_user_id = $2 AND status <> 'revoked'
       RETURNING *`,
      values,
    );
    const link = result.rows[0];
    if (!link) {
      return failure(c, "NOT_FOUND", "Partner link not found.", 404);
    }

    if (link.partner_user_id && link.status === "approved") {
      await createPartnerNotification(db, {
        recipientUserId: link.partner_user_id,
        linkId: link.id,
        category: "shared_data",
        title: "Sharing Preferences Updated",
        body: "Your partner updated what pregnancy and health details are shared with you.",
      });
    }

    return success(c, serializeLink(link), "Sharing permissions updated");
  });

  // ── Partner-Side Linking ─────────────────────────────────────────────────

  routes.post("/partner/join", async (c) => {
    const { db, identity } = await resolve(c);
    const partnerUserId = await resolveUserId(db, identity);
    const input = await readJson(c, partnerJoinSchema);
    const normalizedCode = input.inviteCode.trim().toUpperCase();

    const lookup = await db.query<PartnerLinkRow>(
      `SELECT l.*, m.full_name AS mother_name, m.email AS mother_email
       FROM partner_links l
       JOIN users m ON m.id = l.mother_user_id
       WHERE l.invite_code = $1`,
      [normalizedCode],
    );
    const existing = lookup.rows[0];
    if (!existing) {
      throw new HttpError(404, "INVITE_NOT_FOUND", "No invitation matched that code.");
    }
    if (existing.mother_user_id === partnerUserId) {
      throw new HttpError(422, "SELF_LINK_NOT_ALLOWED", "You cannot link your own pregnancy profile as a partner.");
    }
    if (existing.status === "revoked" || existing.status === "declined") {
      throw new HttpError(410, "INVITE_REVOKED", "This invitation is no longer active.");
    }
    if (new Date(existing.expires_at).getTime() < Date.now() && existing.status === "pending_partner") {
      throw new HttpError(410, "INVITE_EXPIRED", "This invitation code has expired.");
    }
    if (existing.invited_email && identity.email && existing.invited_email !== identity.email.toLowerCase()) {
      throw new HttpError(403, "INVITE_EMAIL_MISMATCH", "This invitation was issued for a different email address.");
    }
    if (existing.partner_user_id && existing.partner_user_id !== partnerUserId) {
      throw new HttpError(409, "INVITE_ALREADY_CLAIMED", "This invitation code has already been used.");
    }

    const updated = await db.query<PartnerLinkRow>(
      `UPDATE partner_links
       SET partner_user_id = $1, status = 'pending_approval'
       WHERE id = $2
       RETURNING *`,
      [partnerUserId, existing.id],
    );
    await db.query("UPDATE users SET role = 'partner' WHERE id = $1", [partnerUserId]);

    const row = updated.rows[0]!;
    row.mother_name = existing.mother_name;
    row.mother_email = existing.mother_email;
    return success(c, serializeLink(row), "Connection requested. Waiting for approval.", 201);
  });

  routes.get("/partner/my-links", async (c) => {
    const { db, identity } = await resolve(c);
    const partnerUserId = await resolveUserId(db, identity);
    const result = await db.query<PartnerLinkRow>(
      `SELECT l.*, m.full_name AS mother_name, m.email AS mother_email
       FROM partner_links l
       JOIN users m ON m.id = l.mother_user_id
       WHERE l.partner_user_id = $1
          OR (l.invited_email IS NOT NULL AND l.invited_email = $2 AND l.status = 'pending_partner')
       ORDER BY l.updated_at DESC
       LIMIT 20`,
      [partnerUserId, identity.email?.toLowerCase() ?? ""],
    );
    return success(c, result.rows.map(serializeLink));
  });

  // ── Partner-Side Read-Only Dashboard ─────────────────────────────────────

  routes.get("/partner/dashboard", async (c) => {
    const { db, identity } = await resolve(c);
    const partnerUserId = await resolveUserId(db, identity);

    const linkResult = await db.query<PartnerLinkRow>(
      `SELECT l.*, m.full_name AS mother_name, m.email AS mother_email,
              p.full_name AS partner_name, p.email AS partner_email
       FROM partner_links l
       JOIN users m ON m.id = l.mother_user_id
       JOIN users p ON p.id = l.partner_user_id
       WHERE l.partner_user_id = $1 AND l.status = 'approved'
       ORDER BY l.approved_at DESC NULLS LAST, l.updated_at DESC
       LIMIT 1`,
      [partnerUserId],
    );
    const link = linkResult.rows[0];
    if (!link) {
      return success(c, {
        connected: false,
        link: null,
        pregnancyOverview: null,
        appointments: null,
        health: null,
        notifications: [],
        unreadNotificationCount: 0,
      });
    }

    const motherId = link.mother_user_id;

    // 1. Pregnancy overview (only if share_pregnancy_overview is true)
    let pregnancyOverview: Record<string, unknown> | null = null;
    if (link.share_pregnancy_overview) {
      const pregResult = await db.query<{
        id: string;
        pregnancy_start_date: string | null;
        estimated_due_date: string | null;
        pregnancy_status: string;
        pregnancy_week: number | null;
      }>(
        `SELECT id, pregnancy_start_date, estimated_due_date, pregnancy_status, pregnancy_week
         FROM pregnancy_profile_timeline
         WHERE user_id = $1 AND pregnancy_status = 'active'
         ORDER BY created_at DESC
         LIMIT 1`,
        [motherId],
      );
      const preg = pregResult.rows[0];
      if (preg) {
        pregnancyOverview = {
          id: preg.id,
          pregnancyStartDate: preg.pregnancy_start_date,
          estimatedDueDate: preg.estimated_due_date,
          pregnancyStatus: preg.pregnancy_status,
          pregnancyWeek: preg.pregnancy_week,
        };
      }
    }

    // 2. Appointments (only if share_appointments is true)
    let appointments: unknown[] | null = null;
    if (link.share_appointments) {
      const apptResult = await db.query(
        `SELECT id, title, appointment_type, appointment_date, appointment_time, location, notes, status
         FROM appointments
         WHERE user_id = $1
         ORDER BY appointment_date ASC, appointment_time ASC NULLS LAST
         LIMIT 100`,
        [motherId],
      );
      appointments = apptResult.rows;
    }

    // 3. Health information (strictly gated per permission)
    const health: Record<string, unknown> = {};
    let latestBp: { systolic: number; diastolic: number; recorded_at: string } | null = null;
    let latestBloodSugar: { value_mg_dl: number; reading_context: string; recorded_at: string } | null = null;

    if (link.share_blood_pressure) {
      const bp = await db.query<{ id: string; systolic: number; diastolic: number; recorded_at: string }>(
        "SELECT id, systolic, diastolic, recorded_at FROM blood_pressure_logs WHERE user_id = $1 ORDER BY recorded_at DESC LIMIT 15",
        [motherId],
      );
      health.bloodPressure = bp.rows;
      latestBp = bp.rows[0] ?? null;
    }

    if (link.share_weight) {
      const weight = await db.query(
        "SELECT id, value, unit, recorded_at FROM weight_logs WHERE user_id = $1 ORDER BY recorded_at DESC LIMIT 15",
        [motherId],
      );
      health.weight = weight.rows;
    }

    if (link.share_blood_sugar) {
      const sugar = await db.query<{ id: string; value_mg_dl: number; reading_context: string; recorded_at: string }>(
        "SELECT id, value_mg_dl, reading_context, recorded_at FROM blood_sugar_logs WHERE user_id = $1 ORDER BY recorded_at DESC LIMIT 15",
        [motherId],
      );
      health.bloodSugar = sugar.rows;
      latestBloodSugar = sugar.rows[0] ?? null;
    }

    if (link.share_symptoms) {
      const symptoms = await db.query(
        "SELECT id, symptoms, recorded_at FROM symptom_logs WHERE user_id = $1 ORDER BY recorded_at DESC LIMIT 15",
        [motherId],
      );
      health.symptoms = symptoms.rows;
    }

    if (link.share_mood) {
      const mood = await db.query(
        "SELECT id, mood, recorded_at FROM mood_logs WHERE user_id = $1 ORDER BY recorded_at DESC LIMIT 15",
        [motherId],
      );
      health.mood = mood.rows;
    }

    if (link.share_health_updates) {
      const alerts: Array<{ severity: string; title: string; message: string }> = [];
      if (latestBp && (latestBp.systolic >= 140 || latestBp.diastolic >= 90)) {
        alerts.push({
          severity: "high",
          title: "Elevated Blood Pressure Alert",
          message: `Latest reading is ${latestBp.systolic}/${latestBp.diastolic} mmHg. Contact a healthcare provider if symptoms like headache or vision changes occur.`,
        });
      } else if (latestBp && (latestBp.systolic >= 130 || latestBp.diastolic >= 80)) {
        alerts.push({
          severity: "moderate",
          title: "Blood Pressure Watch",
          message: `Latest reading (${latestBp.systolic}/${latestBp.diastolic} mmHg) is slightly elevated. Encourage rest and follow-up monitoring.`,
        });
      }
      if (latestBloodSugar && Number(latestBloodSugar.value_mg_dl) >= 140) {
        alerts.push({
          severity: "moderate",
          title: "Blood Sugar Follow-up",
          message: `Recent blood sugar reading (${latestBloodSugar.value_mg_dl} mg/dL) is above typical target. Support balanced meals and clinician review.`,
        });
      }
      health.alerts = alerts;
    }

    if (link.share_visit_summaries) {
      const visits = await db.query(
        `SELECT id, title, appointment_type, appointment_date, location, notes
         FROM appointments
         WHERE user_id = $1 AND status = 'completed'
         ORDER BY appointment_date DESC
         LIMIT 10`,
        [motherId],
      );
      health.visitSummaries = visits.rows;
    }

    const notifResult = await db.query(
      `SELECT id, category, title, body, is_read, metadata, created_at
       FROM partner_notifications
       WHERE recipient_user_id = $1
       ORDER BY created_at DESC
       LIMIT 30`,
      [partnerUserId],
    );
    const unreadCount = notifResult.rows.filter((n: Record<string, unknown>) => !n.is_read).length;

    return success(c, {
      connected: true,
      link: serializeLink(link),
      pregnancyOverview,
      appointments,
      health,
      notifications: notifResult.rows,
      unreadNotificationCount: unreadCount,
    });
  });

  routes.get("/partner/notifications", async (c) => {
    const { db, identity } = await resolve(c);
    const partnerUserId = await resolveUserId(db, identity);
    const result = await db.query(
      `SELECT id, category, title, body, is_read, metadata, created_at
       FROM partner_notifications
       WHERE recipient_user_id = $1
       ORDER BY created_at DESC
       LIMIT 50`,
      [partnerUserId],
    );
    return success(c, result.rows);
  });

  routes.put("/partner/notifications/:id/read", async (c) => {
    const { db, identity } = await resolve(c);
    const partnerUserId = await resolveUserId(db, identity);
    const id = validId(c.req.param("id"));
    const result = await db.query(
      `UPDATE partner_notifications
       SET is_read = true
       WHERE id = $1 AND recipient_user_id = $2
       RETURNING id, is_read`,
      [id, partnerUserId],
    );
    return result.rows[0]
      ? success(c, result.rows[0])
      : failure(c, "NOT_FOUND", "Notification not found.", 404);
  });

  routes.put("/partner/notifications/read-all", async (c) => {
    const { db, identity } = await resolve(c);
    const partnerUserId = await resolveUserId(db, identity);
    await db.query(
      "UPDATE partner_notifications SET is_read = true WHERE recipient_user_id = $1 AND is_read = false",
      [partnerUserId],
    );
    return success(c, { updated: true });
  });

  return routes;
}
