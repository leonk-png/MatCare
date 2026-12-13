import { Hono, type Context as HonoContext } from "hono";
import { z } from "zod";
import { appointmentSchema, appointmentUpdateSchema, pregnancyCreateSchema, pregnancySchema, profileSchema } from "../schemas/api.js";
import type { Database, Identity, Variables } from "../types/context.js";
import { failure, HttpError, readJson, success } from "../utils/responses.js";
import { resolveUserId } from "../repositories/users.js";

type Bindings = { Bindings: Env; Variables: Variables };
type ResolvedContext = { db: Database; identity: Identity };
type RequestContext = HonoContext<{ Bindings: Env; Variables: Variables }>;
const uuid = z.uuid();

function validId(raw: string): string {
  const parsed = uuid.safeParse(raw);
  if (!parsed.success) throw new HttpError(400, "INVALID_ID", "The record id must be a UUID.");
  return parsed.data;
}

export function createPrivateRoutes(resolve: (c: RequestContext) => Promise<ResolvedContext>) {
  const routes = new Hono<Bindings>();

  routes.get("/profile", async (c) => {
    const { db, identity } = await resolve(c);
    const userId = await resolveUserId(db, identity);
    const result = await db.query("SELECT id, email, full_name, onboarding_completed, onboarding_completed_at, created_at, updated_at FROM users WHERE id = $1", [userId]);
    return success(c, result.rows[0] ?? null);
  });
  routes.post("/profile", async (c) => {
    const { db, identity } = await resolve(c);
    const input = await readJson(c, profileSchema);
    const userId = await resolveUserId(db, identity);
    if (input.fullName !== undefined) await db.query("UPDATE users SET full_name = $1 WHERE id = $2", [input.fullName, userId]);
    const result = await db.query("SELECT id, email, full_name, onboarding_completed, onboarding_completed_at, created_at, updated_at FROM users WHERE id = $1", [userId]);
    return success(c, result.rows[0], "Profile created or retrieved", 201);
  });
  routes.put("/profile", async (c) => {
    const { db, identity } = await resolve(c);
    const input = await readJson(c, profileSchema);
    const userId = await resolveUserId(db, identity);
    if (input.fullName === undefined && input.onboardingCompleted !== true) throw new HttpError(422, "VALIDATION_ERROR", "Provide a profile field to update.");
    const result = await db.query("UPDATE users SET full_name = COALESCE($1, full_name), onboarding_completed = CASE WHEN $2 THEN true ELSE onboarding_completed END, onboarding_completed_at = CASE WHEN $2 THEN COALESCE(onboarding_completed_at, now()) ELSE onboarding_completed_at END WHERE id = $3 RETURNING id, email, full_name, onboarding_completed, onboarding_completed_at, created_at, updated_at", [input.fullName ?? null, input.onboardingCompleted === true, userId]);
    return success(c, result.rows[0]);
  });

  routes.get("/pregnancy", async (c) => {
    const { db, identity } = await resolve(c);
    const userId = await resolveUserId(db, identity);
    const result = await db.query("SELECT id, pregnancy_start_date, estimated_due_date, pregnancy_status, created_at, updated_at FROM pregnancy_profiles WHERE user_id = $1 ORDER BY created_at DESC", [userId]);
    return success(c, result.rows);
  });
  routes.post("/pregnancy", async (c) => {
    const { db, identity } = await resolve(c);
    const input = await readJson(c, pregnancyCreateSchema);
    const userId = await resolveUserId(db, identity);
    const result = await db.query(
      "INSERT INTO pregnancy_profiles (user_id, pregnancy_start_date, estimated_due_date, pregnancy_status) VALUES ($1, $2, $3, $4) RETURNING id, pregnancy_start_date, estimated_due_date, pregnancy_status, created_at, updated_at",
      [userId, input.pregnancyStartDate ?? null, input.estimatedDueDate ?? null, input.pregnancyStatus],
    );
    return success(c, result.rows[0], "Pregnancy profile created", 201);
  });
  routes.get("/pregnancy/:id", async (c) => {
    const { db, identity } = await resolve(c);
    const userId = await resolveUserId(db, identity);
    const id = validId(c.req.param("id"));
    const result = await db.query("SELECT id, pregnancy_start_date, estimated_due_date, pregnancy_status, created_at, updated_at FROM pregnancy_profiles WHERE id = $1 AND user_id = $2", [id, userId]);
    return result.rows[0] ? success(c, result.rows[0]) : failure(c, "NOT_FOUND", "Pregnancy profile not found.", 404);
  });
  routes.put("/pregnancy/:id", async (c) => {
    const { db, identity } = await resolve(c);
    const input = await readJson(c, pregnancySchema.refine((v) => Object.keys(v).length > 0, { message: "Provide at least one field to update." }));
    const userId = await resolveUserId(db, identity);
    const id = validId(c.req.param("id"));
    const existing = await db.query<{ pregnancy_start_date: string | null; estimated_due_date: string | null }>(
      "SELECT pregnancy_start_date, estimated_due_date FROM pregnancy_profiles WHERE id = $1 AND user_id = $2", [id, userId]);
    if (!existing.rows[0]) return failure(c, "NOT_FOUND", "Pregnancy profile not found.", 404);
    const nextStart = input.pregnancyStartDate === undefined ? existing.rows[0].pregnancy_start_date : input.pregnancyStartDate;
    const nextDue = input.estimatedDueDate === undefined ? existing.rows[0].estimated_due_date : input.estimatedDueDate;
    if (nextStart && nextDue && nextDue < nextStart) throw new HttpError(422, "VALIDATION_ERROR", "Estimated due date must not precede the pregnancy start date.");
    const fields: Array<[keyof typeof input, string]> = [["pregnancyStartDate", "pregnancy_start_date"], ["estimatedDueDate", "estimated_due_date"], ["pregnancyStatus", "pregnancy_status"]];
    const values: unknown[] = [id, userId];
    const sets: string[] = [];
    for (const [key, column] of fields) if (input[key] !== undefined) { values.push(input[key]); sets.push(`${column} = $${values.length}`); }
    const result = await db.query(`UPDATE pregnancy_profiles SET ${sets.join(", ")} WHERE id = $1 AND user_id = $2 RETURNING id, pregnancy_start_date, estimated_due_date, pregnancy_status, created_at, updated_at`, values);
    return result.rows[0] ? success(c, result.rows[0]) : failure(c, "NOT_FOUND", "Pregnancy profile not found.", 404);
  });

  routes.get("/appointments", async (c) => {
    const { db, identity } = await resolve(c);
    const userId = await resolveUserId(db, identity);
    const period = c.req.query("period") ?? "all";
    if (!["all", "upcoming", "history"].includes(period)) throw new HttpError(400, "VALIDATION_ERROR", "period must be all, upcoming, or history.");
    const result = await db.query(
      `SELECT id, pregnancy_profile_id, title, appointment_type, appointment_date, appointment_time, location, notes, status, created_at, updated_at
       FROM appointments WHERE user_id = $1
       AND ($2 = 'all' OR ($2 = 'upcoming' AND appointment_date >= CURRENT_DATE AND status = 'scheduled') OR ($2 = 'history' AND (appointment_date < CURRENT_DATE OR status IN ('completed', 'cancelled'))))
       ORDER BY appointment_date, appointment_time NULLS LAST LIMIT 200`, [userId, period]);
    return success(c, result.rows);
  });
  routes.post("/appointments", async (c) => {
    const { db, identity } = await resolve(c);
    const input = await readJson(c, appointmentSchema);
    const userId = await resolveUserId(db, identity);
    const result = await db.query(
      `INSERT INTO appointments (user_id, pregnancy_profile_id, title, appointment_type, appointment_date, appointment_time, location, notes, status)
       SELECT $1, $2, $3, $4, $5, $6, $7, $8, COALESCE($9, 'scheduled')
       WHERE $2::uuid IS NULL OR EXISTS (SELECT 1 FROM pregnancy_profiles WHERE id = $2 AND user_id = $1)
       RETURNING id, pregnancy_profile_id, title, appointment_type, appointment_date, appointment_time, location, notes, status, created_at, updated_at`,
      [userId, input.pregnancyProfileId ?? null, input.title, input.appointmentType, input.appointmentDate, input.appointmentTime ?? null, input.location ?? null, input.notes ?? null, input.status ?? null]);
    if (!result.rows[0]) throw new HttpError(422, "INVALID_PREGNANCY_PROFILE", "The selected pregnancy profile is unavailable.");
    return success(c, result.rows[0], "Appointment created", 201);
  });
  routes.get("/appointments/:id", async (c) => {
    const { db, identity } = await resolve(c);
    const userId = await resolveUserId(db, identity);
    const id = validId(c.req.param("id"));
    const result = await db.query("SELECT id, pregnancy_profile_id, title, appointment_type, appointment_date, appointment_time, location, notes, status, created_at, updated_at FROM appointments WHERE id = $1 AND user_id = $2", [id, userId]);
    return result.rows[0] ? success(c, result.rows[0]) : failure(c, "NOT_FOUND", "Appointment not found.", 404);
  });
  routes.put("/appointments/:id", async (c) => {
    const { db, identity } = await resolve(c);
    const input = await readJson(c, appointmentUpdateSchema);
    const userId = await resolveUserId(db, identity);
    const id = validId(c.req.param("id"));
    const columns: Record<string, string> = { pregnancyProfileId: "pregnancy_profile_id", title: "title", appointmentType: "appointment_type", appointmentDate: "appointment_date", appointmentTime: "appointment_time", location: "location", notes: "notes", status: "status" };
    const values: unknown[] = [id, userId];
    const sets: string[] = [];
    for (const [key, value] of Object.entries(input)) { values.push(value); sets.push(`${columns[key]} = $${values.length}`); }
    const profileGuard = input.pregnancyProfileId !== undefined
      ? ` AND ($${values.length + 1}::uuid IS NULL OR EXISTS (SELECT 1 FROM pregnancy_profiles WHERE id = $${values.length + 1} AND user_id = $2))`
      : "";
    if (input.pregnancyProfileId !== undefined) values.push(input.pregnancyProfileId);
    const result = await db.query(`UPDATE appointments SET ${sets.join(", ")} WHERE id = $1 AND user_id = $2${profileGuard} RETURNING id, pregnancy_profile_id, title, appointment_type, appointment_date, appointment_time, location, notes, status, created_at, updated_at`, values);
    return result.rows[0] ? success(c, result.rows[0]) : failure(c, "NOT_FOUND", "Appointment not found.", 404);
  });
  routes.delete("/appointments/:id", async (c) => {
    const { db, identity } = await resolve(c);
    const userId = await resolveUserId(db, identity);
    const id = validId(c.req.param("id"));
    const result = await db.query("UPDATE appointments SET status = 'cancelled' WHERE id = $1 AND user_id = $2 AND status <> 'cancelled' RETURNING id", [id, userId]);
    return result.rows[0] ? success(c, { id: result.rows[0].id, status: "cancelled" }, "Appointment cancelled") : failure(c, "NOT_FOUND", "Appointment not found.", 404);
  });

  routes.get("/education", async (c) => {
    const { db } = await resolve(c);
    const rawWeek = c.req.query("week");
    if (rawWeek !== undefined && (!/^\d+$/.test(rawWeek) || Number(rawWeek) < 1 || Number(rawWeek) > 45)) throw new HttpError(400, "VALIDATION_ERROR", "week must be a whole number from 1 to 45.");
    const result = await db.query("SELECT id, pregnancy_week, title, content, category FROM pregnancy_education WHERE ($1::smallint IS NULL OR pregnancy_week = $1) ORDER BY pregnancy_week, category, title LIMIT 500", [rawWeek ? Number(rawWeek) : null]);
    return success(c, result.rows);
  });
  routes.get("/education/:week", async (c) => {
    const raw = c.req.param("week");
    if (!/^\d+$/.test(raw) || Number(raw) < 1 || Number(raw) > 45) throw new HttpError(400, "VALIDATION_ERROR", "week must be a whole number from 1 to 45.");
    const { db } = await resolve(c);
    const result = await db.query("SELECT id, pregnancy_week, title, content, category FROM pregnancy_education WHERE pregnancy_week = $1 ORDER BY category, title", [Number(raw)]);
    return success(c, result.rows);
  });
  return routes;
}
