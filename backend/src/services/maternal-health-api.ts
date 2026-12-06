import { Hono, type Context as HonoContext } from "hono";
import {
  bloodPressureSchema,
  bloodSugarSchema,
  contractionLogSchema,
  kickCounterSchema,
  maternalHealthProfileSchema,
  moodLogSchema,
  symptomLogSchema,
  weightLogSchema,
} from "../schemas/api.js";
import type { Database, Identity, Variables } from "../types/context.js";
import { resolveUserId } from "../repositories/users.js";
import { readJson, success } from "../utils/responses.js";

type Bindings = { Bindings: Env; Variables: Variables };
type ResolvedContext = { db: Database; identity: Identity };
type RequestContext = HonoContext<Bindings>;

export function createMaternalHealthRoutes(resolve: (c: RequestContext) => Promise<ResolvedContext>) {
  const routes = new Hono<Bindings>();

  routes.get("/health/profile-details", async (c) => {
    const { db, identity } = await resolve(c);
    const userId = await resolveUserId(db, identity);
    const result = await db.query(
      `SELECT blood_type, height_cm, allergies, pre_existing_conditions,
              emergency_contact_name, emergency_contact_phone, emergency_contact_relation,
              created_at, updated_at
       FROM maternal_health_profiles WHERE user_id = $1`,
      [userId],
    );
    const row = result.rows[0];
    return success(c, row ?? {
      blood_type: "unknown",
      height_cm: null,
      allergies: [],
      pre_existing_conditions: [],
      emergency_contact_name: null,
      emergency_contact_phone: null,
      emergency_contact_relation: null,
    });
  });

  routes.put("/health/profile-details", async (c) => {
    const { db, identity } = await resolve(c);
    const input = await readJson(c, maternalHealthProfileSchema);
    const userId = await resolveUserId(db, identity);
    const result = await db.query(
      `INSERT INTO maternal_health_profiles (
        user_id, blood_type, height_cm, allergies, pre_existing_conditions,
        emergency_contact_name, emergency_contact_phone, emergency_contact_relation
      ) VALUES ($1, COALESCE($2, 'unknown'), $3, COALESCE($4, '{}'), COALESCE($5, '{}'), $6, $7, $8)
      ON CONFLICT (user_id) DO UPDATE SET
        blood_type = COALESCE(EXCLUDED.blood_type, maternal_health_profiles.blood_type),
        height_cm = COALESCE(EXCLUDED.height_cm, maternal_health_profiles.height_cm),
        allergies = COALESCE(EXCLUDED.allergies, maternal_health_profiles.allergies),
        pre_existing_conditions = COALESCE(EXCLUDED.pre_existing_conditions, maternal_health_profiles.pre_existing_conditions),
        emergency_contact_name = COALESCE(EXCLUDED.emergency_contact_name, maternal_health_profiles.emergency_contact_name),
        emergency_contact_phone = COALESCE(EXCLUDED.emergency_contact_phone, maternal_health_profiles.emergency_contact_phone),
        emergency_contact_relation = COALESCE(EXCLUDED.emergency_contact_relation, maternal_health_profiles.emergency_contact_relation),
        updated_at = NOW()
      RETURNING blood_type, height_cm, allergies, pre_existing_conditions,
                emergency_contact_name, emergency_contact_phone, emergency_contact_relation,
                created_at, updated_at`,
      [
        userId,
        input.bloodType ?? null,
        input.heightCm ?? null,
        input.allergies ?? null,
        input.preExistingConditions ?? null,
        input.emergencyContactName ?? null,
        input.emergencyContactPhone ?? null,
        input.emergencyContactRelation ?? null,
      ],
    );
    return success(c, result.rows[0]);
  });

  routes.get("/health/vitals", async (c) => {
    const { db, identity } = await resolve(c);
    const userId = await resolveUserId(db, identity);
    const bp = await db.query("SELECT id, systolic, diastolic, recorded_at FROM blood_pressure_logs WHERE user_id = $1 ORDER BY recorded_at DESC LIMIT 5", [userId]);
    const weight = await db.query("SELECT id, value, unit, recorded_at FROM weight_logs WHERE user_id = $1 ORDER BY recorded_at DESC LIMIT 5", [userId]);
    const mood = await db.query("SELECT id, mood, recorded_at FROM mood_logs WHERE user_id = $1 ORDER BY recorded_at DESC LIMIT 5", [userId]);
    const symptoms = await db.query("SELECT id, symptoms, recorded_at FROM symptom_logs WHERE user_id = $1 ORDER BY recorded_at DESC LIMIT 5", [userId]);
    const kicks = await db.query("SELECT id, count, duration_seconds, recorded_at FROM kick_counter_logs WHERE user_id = $1 ORDER BY recorded_at DESC LIMIT 5", [userId]);
    return success(c, {
      bloodPressure: bp.rows,
      weight: weight.rows,
      mood: mood.rows,
      symptoms: symptoms.rows,
      kicks: kicks.rows,
    });
  });

  routes.get("/health/blood-pressure", async (c) => {
    const { db, identity } = await resolve(c);
    const userId = await resolveUserId(db, identity);
    const result = await db.query("SELECT id, systolic, diastolic, recorded_at, created_at FROM blood_pressure_logs WHERE user_id = $1 ORDER BY recorded_at DESC LIMIT 100", [userId]);
    return success(c, result.rows);
  });

  routes.post("/health/blood-pressure", async (c) => {
    const { db, identity } = await resolve(c);
    const input = await readJson(c, bloodPressureSchema);
    const userId = await resolveUserId(db, identity);
    const result = await db.query(
      `INSERT INTO blood_pressure_logs (user_id, systolic, diastolic, recorded_at)
       VALUES ($1, $2, $3, COALESCE($4::timestamptz, NOW()))
       RETURNING id, systolic, diastolic, recorded_at, created_at`,
      [userId, input.systolic, input.diastolic, input.recordedAt ?? null],
    );
    return success(c, result.rows[0], "Blood pressure logged", 201);
  });

  routes.get("/health/weight", async (c) => {
    const { db, identity } = await resolve(c);
    const userId = await resolveUserId(db, identity);
    const result = await db.query("SELECT id, value, unit, recorded_at, created_at FROM weight_logs WHERE user_id = $1 ORDER BY recorded_at DESC LIMIT 100", [userId]);
    return success(c, result.rows);
  });

  routes.post("/health/weight", async (c) => {
    const { db, identity } = await resolve(c);
    const input = await readJson(c, weightLogSchema);
    const userId = await resolveUserId(db, identity);
    const result = await db.query(
      `INSERT INTO weight_logs (user_id, value, unit, recorded_at)
       VALUES ($1, $2, $3, COALESCE($4::timestamptz, NOW()))
       RETURNING id, value, unit, recorded_at, created_at`,
      [userId, input.value, input.unit, input.recordedAt ?? null],
    );
    return success(c, result.rows[0], "Weight logged", 201);
  });

  routes.get("/health/mood", async (c) => {
    const { db, identity } = await resolve(c);
    const userId = await resolveUserId(db, identity);
    const result = await db.query("SELECT id, mood, recorded_at, created_at FROM mood_logs WHERE user_id = $1 ORDER BY recorded_at DESC LIMIT 100", [userId]);
    return success(c, result.rows);
  });

  routes.post("/health/mood", async (c) => {
    const { db, identity } = await resolve(c);
    const input = await readJson(c, moodLogSchema);
    const userId = await resolveUserId(db, identity);
    const result = await db.query(
      `INSERT INTO mood_logs (user_id, mood, recorded_at)
       VALUES ($1, $2, COALESCE($3::timestamptz, NOW()))
       RETURNING id, mood, recorded_at, created_at`,
      [userId, input.mood, input.recordedAt ?? null],
    );
    return success(c, result.rows[0], "Mood logged", 201);
  });

  routes.get("/health/symptoms", async (c) => {
    const { db, identity } = await resolve(c);
    const userId = await resolveUserId(db, identity);
    const result = await db.query("SELECT id, symptoms, recorded_at, created_at FROM symptom_logs WHERE user_id = $1 ORDER BY recorded_at DESC LIMIT 100", [userId]);
    return success(c, result.rows);
  });

  routes.post("/health/symptoms", async (c) => {
    const { db, identity } = await resolve(c);
    const input = await readJson(c, symptomLogSchema);
    const userId = await resolveUserId(db, identity);
    const result = await db.query(
      `INSERT INTO symptom_logs (user_id, symptoms, recorded_at)
       VALUES ($1, $2, COALESCE($3::timestamptz, NOW()))
       RETURNING id, symptoms, recorded_at, created_at`,
      [userId, input.symptoms, input.recordedAt ?? null],
    );
    return success(c, result.rows[0], "Symptoms logged", 201);
  });

  routes.get("/health/kicks", async (c) => {
    const { db, identity } = await resolve(c);
    const userId = await resolveUserId(db, identity);
    const result = await db.query("SELECT id, count, duration_seconds, recorded_at, created_at FROM kick_counter_logs WHERE user_id = $1 ORDER BY recorded_at DESC LIMIT 100", [userId]);
    return success(c, result.rows);
  });

  routes.post("/health/kicks", async (c) => {
    const { db, identity } = await resolve(c);
    const input = await readJson(c, kickCounterSchema);
    const userId = await resolveUserId(db, identity);
    const result = await db.query(
      `INSERT INTO kick_counter_logs (user_id, count, duration_seconds, recorded_at)
       VALUES ($1, $2, $3, COALESCE($4::timestamptz, NOW()))
       RETURNING id, count, duration_seconds, recorded_at, created_at`,
      [userId, input.count, input.durationSeconds ?? null, input.recordedAt ?? null],
    );
    return success(c, result.rows[0], "Kick count logged", 201);
  });

  routes.get("/health/contractions", async (c) => {
    const { db, identity } = await resolve(c);
    const userId = await resolveUserId(db, identity);
    const result = await db.query("SELECT id, duration_seconds, interval_seconds, recorded_at, created_at FROM contraction_logs WHERE user_id = $1 ORDER BY recorded_at DESC LIMIT 100", [userId]);
    return success(c, result.rows);
  });

  routes.post("/health/contractions", async (c) => {
    const { db, identity } = await resolve(c);
    const input = await readJson(c, contractionLogSchema);
    const userId = await resolveUserId(db, identity);
    const result = await db.query(
      `INSERT INTO contraction_logs (user_id, duration_seconds, interval_seconds, recorded_at)
       VALUES ($1, $2, $3, COALESCE($4::timestamptz, NOW()))
       RETURNING id, duration_seconds, interval_seconds, recorded_at, created_at`,
      [userId, input.durationSeconds, input.intervalSeconds ?? null, input.recordedAt ?? null],
    );
    return success(c, result.rows[0], "Contraction logged", 201);
  });

  routes.get("/health/blood-sugar", async (c) => {
    const { db, identity } = await resolve(c);
    const userId = await resolveUserId(db, identity);
    const result = await db.query(
      "SELECT id, value_mg_dl, reading_context, recorded_at, created_at FROM blood_sugar_logs WHERE user_id = $1 ORDER BY recorded_at DESC LIMIT 100",
      [userId],
    );
    return success(c, result.rows);
  });

  routes.post("/health/blood-sugar", async (c) => {
    const { db, identity } = await resolve(c);
    const input = await readJson(c, bloodSugarSchema);
    const userId = await resolveUserId(db, identity);
    const result = await db.query(
      `INSERT INTO blood_sugar_logs (user_id, value_mg_dl, reading_context, recorded_at)
       VALUES ($1, $2, $3, COALESCE($4::timestamptz, NOW()))
       RETURNING id, value_mg_dl, reading_context, recorded_at, created_at`,
      [userId, input.valueMgDl, input.readingContext, input.recordedAt ?? null],
    );
    return success(c, result.rows[0], "Blood sugar logged", 201);
  });

  return routes;
}

