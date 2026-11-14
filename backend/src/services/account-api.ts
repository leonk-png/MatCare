import { Hono, type Context } from "hono";
import type { Database, Identity, Variables } from "../types/context.js";
import { HttpError, success } from "../utils/responses.js";
import { R2StorageService, type StorageService } from "./storage.js";

type Bindings = { Bindings: Env; Variables: Variables };
type RequestContext = Context<Bindings>;
type AccountContext = { db: Database; identity: Identity };

/** Deletes MatCare-owned cloud data before the identity provider removes login state. */
export function createAccountRoutes(
  resolve: (context: RequestContext) => Promise<AccountContext>,
  storageFactory: (context: RequestContext) => StorageService = (context) =>
    new R2StorageService(context.env.MATCARE_FILES),
) {
  const routes = new Hono<Bindings>();

  routes.delete("/account/data", async (c) => {
    const { db, identity } = await resolve(c);
    const userResult = await db.query<{ id: string }>(
      "SELECT id FROM users WHERE external_auth_id = $1",
      [identity.subject],
    );
    const userId = userResult.rows[0]?.id;
    const storagePrefix = `users/${encodeURIComponent(identity.subject)}/`;
    const storage = storageFactory(c);
    if (!userId) {
      try {
        await storage.deletePrefix(storagePrefix);
      } catch {
        throw new HttpError(
          503,
          "ACCOUNT_FILE_DELETE_PENDING",
          "Account files are being removed. Retry account deletion to finish cleanup.",
        );
      }
      return success(c, { deleted: true }, "Account data already removed");
    }

    const subscriptionResult = await db.query<{ id: string }>(
      "SELECT id FROM subscriptions WHERE user_id = $1 AND status IN ('trialing', 'active', 'past_due') LIMIT 1",
      [userId],
    );
    if (subscriptionResult.rows.length > 0) {
      throw new HttpError(
        409,
        "SUBSCRIPTION_REVIEW_REQUIRED",
        "The account has a subscription that needs review before deletion.",
      );
    }

    await db.query(
      "UPDATE health_records SET deleted_at = COALESCE(deleted_at, now()) WHERE user_id = $1",
      [userId],
    );

    try {
      await storage.deletePrefix(storagePrefix);
    } catch {
      throw new HttpError(
        503,
        "ACCOUNT_FILE_DELETE_PENDING",
        "Account files are being removed. Retry account deletion to finish cleanup.",
      );
    }

    try {
      await db.query(
        "DELETE FROM users WHERE id = $1 AND external_auth_id = $2",
        [userId, identity.subject],
      );
    } catch {
      throw new HttpError(
        503,
        "ACCOUNT_DATA_DELETE_PENDING",
        "Account data cleanup could not finish. Retry account deletion.",
      );
    }

    return success(c, { deleted: true }, "Account data deleted");
  });

  return routes;
}
