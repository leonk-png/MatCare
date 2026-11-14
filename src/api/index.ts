import { attachDatabasePool } from "@neon/functions";
import { sealAppointmentsLiveQuery } from "./realtime.js";
import { Hono } from "hono";
import { jwtVerify, createRemoteJWKSet } from "jose";
import { Pool } from "pg";

type AppVariables = { user: AuthenticatedUser };
type AuthenticatedUser = { externalAuthId: string; email: string; fullName: string | null };

const pool = new Pool({ connectionString: process.env.DATABASE_URL, max: 5 });
pool.on("error", (error) => console.error("Postgres pool error", error));
attachDatabasePool(pool);

const jwksUrl = process.env.AUTH_JWT_JWKS_URL;
const issuer = process.env.AUTH_JWT_ISSUER;
const audience = process.env.AUTH_JWT_AUDIENCE;
const jwks = jwksUrl ? createRemoteJWKSet(new URL(jwksUrl)) : null;
const app = new Hono<{ Variables: AppVariables }>();

app.get("/health", async (c) => {
  await pool.query("SELECT 1");
  return c.json({ status: "ok" });
});

app.use("/api/*", async (c, next) => {
  if (!jwks || !issuer || !audience) {
    return c.json({ error: "authentication_not_configured" }, 503);
  }
  const authorization = c.req.header("Authorization");
  if (!authorization?.startsWith("Bearer ")) {
    return c.json({ error: "unauthorized" }, 401);
  }
  try {
    const { payload } = await jwtVerify(authorization.slice(7), jwks, { issuer, audience });
    const externalAuthId = typeof payload.sub === "string" ? payload.sub : "";
    const email = typeof payload.email === "string" ? payload.email.toLowerCase() : "";
    const fullName = typeof payload.name === "string" ? payload.name : null;
    if (!externalAuthId || !email) return c.json({ error: "invalid_identity_claims" }, 401);
    c.set("user", { externalAuthId, email, fullName });
    await next();
  } catch {
    return c.json({ error: "unauthorized" }, 401);
  }
});

async function databaseUser(user: AuthenticatedUser) {
  const result = await pool.query<{ id: string }>(
    `INSERT INTO users (external_auth_id, email, full_name)
     VALUES ($1, $2, $3)
     ON CONFLICT (external_auth_id) DO UPDATE
       SET email = EXCLUDED.email, full_name = COALESCE(EXCLUDED.full_name, users.full_name)
     RETURNING id`,
    [user.externalAuthId, user.email, user.fullName],
  );
  return result.rows[0].id;
}

app.get("/api/profile", async (c) => {
  const userId = await databaseUser(c.get("user"));
  const result = await pool.query(
    "SELECT id, email, full_name, created_at, updated_at FROM users WHERE id = $1",
    [userId],
  );
  return c.json(result.rows[0]);
});

app.get("/api/pregnancy", async (c) => {
  const userId = await databaseUser(c.get("user"));
  const result = await pool.query(
    `SELECT * FROM pregnancy_profile_timeline
     WHERE user_id = $1 AND pregnancy_status = 'active'
     ORDER BY created_at DESC LIMIT 1`,
    [userId],
  );
  return c.json(result.rows[0] ?? null);
});

app.get("/api/appointments", async (c) => {
  const userId = await databaseUser(c.get("user"));
  const status = c.req.query("status");
  const result = await pool.query(
    `SELECT * FROM appointments WHERE user_id = $1
     AND ($2::text IS NULL OR status = $2)
     ORDER BY appointment_date, appointment_time NULLS LAST`,
    [userId, status ?? null],
  );
  return c.json(result.rows);
});

app.get("/api/appointments/live-query", async (c) => {
  if (!process.env.NEON_REALTIME_SECRET) {
    return c.json({ error: "realtime_not_configured" }, 503);
  }
  try {
    const userId = await databaseUser(c.get("user"));
    return c.json(await sealAppointmentsLiveQuery(userId));
  } catch {
    return c.json({ error: "realtime_query_unavailable" }, 503);
  }
});

app.post("/api/appointments", async (c) => {
  const userId = await databaseUser(c.get("user"));
  const body = await c.req.json<Record<string, unknown>>();
  if (typeof body.title !== "string" || typeof body.appointmentDate !== "string") {
    return c.json({ error: "title_and_appointmentDate_are_required" }, 400);
  }
  const result = await pool.query(
    `INSERT INTO appointments (user_id, pregnancy_profile_id, title, appointment_type, appointment_date, appointment_time, location, notes)
     SELECT $1, $2, $3, $4, $5, $6, $7, $8
     WHERE $2::uuid IS NULL OR EXISTS (
       SELECT 1 FROM pregnancy_profiles WHERE id = $2 AND user_id = $1
     )
     RETURNING *`,
    [userId, body.pregnancyProfileId ?? null, body.title, body.appointmentType ?? "antenatal", body.appointmentDate, body.appointmentTime ?? null, body.location ?? null, body.notes ?? null],
  );
  if (!result.rows[0]) {
    return c.json({ error: "pregnancy_profile_not_found" }, 400);
  }
  return c.json(result.rows[0], 201);
});

app.put("/api/appointments/:id", async (c) => {
  const userId = await databaseUser(c.get("user"));
  const body = await c.req.json<Record<string, unknown>>();
  const result = await pool.query(
    `UPDATE appointments SET title = COALESCE($3, title), appointment_type = COALESCE($4, appointment_type),
       appointment_date = COALESCE($5, appointment_date), appointment_time = COALESCE($6, appointment_time),
       location = COALESCE($7, location), notes = COALESCE($8, notes), status = COALESCE($9, status)
     WHERE id = $1 AND user_id = $2 RETURNING *`,
    [c.req.param("id"), userId, body.title ?? null, body.appointmentType ?? null, body.appointmentDate ?? null, body.appointmentTime ?? null, body.location ?? null, body.notes ?? null, body.status ?? null],
  );
  return result.rows[0] ? c.json(result.rows[0]) : c.json({ error: "not_found" }, 404);
});

app.delete("/api/appointments/:id", async (c) => {
  const userId = await databaseUser(c.get("user"));
  const result = await pool.query(
    "UPDATE appointments SET status = 'cancelled' WHERE id = $1 AND user_id = $2 RETURNING id",
    [c.req.param("id"), userId],
  );
  return result.rows[0] ? c.body(null, 204) : c.json({ error: "not_found" }, 404);
});

app.get("/api/education/:week", async (c) => {
  const week = Number(c.req.param("week"));
  if (!Number.isInteger(week) || week < 1 || week > 45) return c.json({ error: "invalid_week" }, 400);
  const result = await pool.query(
    "SELECT id, pregnancy_week, title, content, category FROM pregnancy_education WHERE pregnancy_week = $1 ORDER BY category, title",
    [week],
  );
  return c.json(result.rows);
});

export default app;
