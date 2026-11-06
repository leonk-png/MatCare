import type { Database, Identity } from "../types/context.js";
import { HttpError } from "../utils/responses.js";

export async function resolveUserId(db: Database, identity: Identity): Promise<string> {
  if (!identity.email) throw new HttpError(422, "EMAIL_CLAIM_REQUIRED", "The verified access token must include an email claim for first-time profile setup.");
  const result = await db.query<{ id: string }>(
    `INSERT INTO users (external_auth_id, email, full_name)
     VALUES ($1, $2, $3)
     ON CONFLICT (external_auth_id) DO UPDATE
       SET email = EXCLUDED.email, full_name = COALESCE(EXCLUDED.full_name, users.full_name)
     RETURNING id`,
    [identity.subject, identity.email, identity.fullName],
  );
  return result.rows[0]!.id;
}
