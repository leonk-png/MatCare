import { Hono, type Context as HonoContext } from "hono";
import { z } from "zod";
import { doctorContactSchema, doctorContactUpdateSchema } from "../schemas/api.js";
import { resolveUserId } from "../repositories/users.js";
import type { Database, Identity, Variables } from "../types/context.js";
import { HttpError, readJson, success } from "../utils/responses.js";

type Bindings = { Bindings: Env; Variables: Variables };
type RequestContext = HonoContext<Bindings>;
type ResolvedContext = { db: Database; identity: Identity };
const uuid = z.uuid();
const returning = `id, name, phone, clinic_name, email, specialization, location,
  notes, created_at, updated_at`;
const qualifiedReturning = `c.id, c.name, c.phone, c.clinic_name, c.email,
  c.specialization, c.location, c.notes, c.created_at, c.updated_at`;

function idFromPath(value: string): string {
  const parsed = uuid.safeParse(value);
  if (!parsed.success) throw new HttpError(400, "INVALID_ID", "The contact id is invalid.");
  return parsed.data;
}

function isUniqueViolation(error: unknown): boolean {
  return typeof error === "object" && error !== null && "code" in error &&
    (error as { code?: unknown }).code === "23505";
}

function databaseUnavailable(): HttpError {
  return new HttpError(503, "DOCTOR_CONTACTS_UNAVAILABLE", "Doctor contacts could not be saved. Check your connection and try again.");
}

export function createDoctorContactRoutes(resolve: (context: RequestContext) => Promise<ResolvedContext>) {
  const routes = new Hono<Bindings>();

  routes.get("/doctor-contacts", async (c) => {
    const { db, identity } = await resolve(c);
    const userId = await resolveUserId(db, identity);
    const result = await db.query(
      `SELECT ${qualifiedReturning},
              COALESCE(p.contact_id = c.id, false) AS is_primary
       FROM doctor_contacts c
       LEFT JOIN doctor_contact_preferences p ON p.user_id = c.user_id
       WHERE c.user_id = $1
       ORDER BY is_primary DESC, lower(c.name), c.created_at DESC`,
      [userId],
    );
    return success(c, result.rows);
  });

  routes.post("/doctor-contacts", async (c) => {
    const { db, identity } = await resolve(c);
    const input = await readJson(c, doctorContactSchema);
    const userId = await resolveUserId(db, identity);
    try {
      const result = await db.query(
        `INSERT INTO doctor_contacts
          (user_id, name, phone, clinic_name, email, specialization, location, notes)
         VALUES ($1, $2, $3, $4, NULLIF($5, ''), $6, $7, $8)
         RETURNING ${returning}`,
        [userId, input.name, input.phone, input.clinicName ?? null, input.email ?? null,
          input.specialization ?? null, input.location ?? null, input.notes ?? null],
      );
      return success(c, result.rows[0], "Doctor contact saved", 201);
    } catch (error) {
      if (isUniqueViolation(error)) {
        throw new HttpError(409, "DOCTOR_CONTACT_EXISTS", "A contact with this phone number is already saved.");
      }
      throw databaseUnavailable();
    }
  });

  routes.put("/doctor-contacts/:id", async (c) => {
    const { db, identity } = await resolve(c);
    const contactId = idFromPath(c.req.param("id"));
    const input = await readJson(c, doctorContactUpdateSchema);
    const userId = await resolveUserId(db, identity);
    try {
      const result = await db.query(
        `UPDATE doctor_contacts SET
           name = $3, phone = $4, clinic_name = $5, email = NULLIF($6, ''),
           specialization = $7, location = $8, notes = $9, updated_at = now()
         WHERE user_id = $1 AND id = $2
         RETURNING ${returning}`,
        [userId, contactId, input.name, input.phone, input.clinicName ?? null,
          input.email ?? null, input.specialization ?? null, input.location ?? null,
          input.notes ?? null],
      );
      if (!result.rows[0]) throw new HttpError(404, "DOCTOR_CONTACT_NOT_FOUND", "Doctor contact not found.");
      return success(c, result.rows[0], "Doctor contact updated");
    } catch (error) {
      if (error instanceof HttpError) throw error;
      if (isUniqueViolation(error)) {
        throw new HttpError(409, "DOCTOR_CONTACT_EXISTS", "A contact with this phone number is already saved.");
      }
      throw databaseUnavailable();
    }
  });

  routes.put("/doctor-contacts/:id/primary", async (c) => {
    const { db, identity } = await resolve(c);
    const contactId = idFromPath(c.req.param("id"));
    const userId = await resolveUserId(db, identity);
    const result = await db.query(
      `INSERT INTO doctor_contact_preferences (user_id, contact_id)
       SELECT $1, id FROM doctor_contacts WHERE user_id = $1 AND id = $2
       ON CONFLICT (user_id) DO UPDATE SET contact_id = EXCLUDED.contact_id
       RETURNING contact_id`,
      [userId, contactId],
    );
    if (!result.rows[0]) throw new HttpError(404, "DOCTOR_CONTACT_NOT_FOUND", "Doctor contact not found.");
    return success(c, { id: contactId, is_primary: true }, "Preferred doctor updated");
  });

  routes.delete("/doctor-contacts/:id", async (c) => {
    const { db, identity } = await resolve(c);
    const contactId = idFromPath(c.req.param("id"));
    const userId = await resolveUserId(db, identity);
    const result = await db.query(
      "DELETE FROM doctor_contacts WHERE user_id = $1 AND id = $2 RETURNING id",
      [userId, contactId],
    );
    if (!result.rows[0]) throw new HttpError(404, "DOCTOR_CONTACT_NOT_FOUND", "Doctor contact not found.");
    return success(c, { deleted: true });
  });

  return routes;
}
