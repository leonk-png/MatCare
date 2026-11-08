import { Hono, type Context as HonoContext } from "hono";
import { subscriptionCheckoutSchema, subscriptionWebhookSchema } from "../schemas/api.js";
import type { Database, Identity, Variables } from "../types/context.js";
import { resolveUserId } from "../repositories/users.js";
import { failure, readJson, success } from "../utils/responses.js";

type Bindings = { Bindings: Env; Variables: Variables };
type ResolvedContext = { db: Database; identity: Identity };
type RequestContext = HonoContext<Bindings>;

export function createSubscriptionRoutes(
  resolve: (c: RequestContext) => Promise<ResolvedContext>,
) {
  const routes = new Hono<Bindings>();

  routes.get("/subscription", async (c) => {
    const { db, identity } = await resolve(c);
    const userId = await resolveUserId(db, identity);
    const result = await db.query<{
      id: string;
      plan_name: string;
      status: string;
      provider: string;
      provider_reference: string | null;
      start_date: string;
      end_date: string | null;
      created_at: string;
    }>(
      `SELECT id, plan_name, status, provider, provider_reference, start_date, end_date, created_at
       FROM subscriptions
       WHERE user_id = $1
       ORDER BY (CASE WHEN status IN ('active', 'trialing') THEN 0 ELSE 1 END), created_at DESC
       LIMIT 1`,
      [userId],
    );
    return success(c, result.rows[0] ?? null);
  });

  routes.post("/subscription/checkout", async (c) => {
    const { db, identity } = await resolve(c);
    const input = await readJson(c, subscriptionCheckoutSchema);
    const userId = await resolveUserId(db, identity);
    const ref = `sub_${Date.now()}_${Math.random().toString(36).slice(2, 9)}`;
    const today = new Date().toISOString().substring(0, 10);

    const result = await db.query(
      `INSERT INTO subscriptions (user_id, plan_name, status, provider, provider_reference, start_date)
       VALUES ($1, $2, 'active', $3, $4, $5)
       RETURNING id, plan_name, status, provider, provider_reference, start_date, end_date, created_at`,
      [userId, input.planName, input.provider, ref, today],
    );

    return success(c, {
      subscription: result.rows[0],
      checkoutUrl: input.returnUrl ?? `https://billing.matcare.local/checkout/${ref}`,
    }, "Subscription started", 201);
  });

  routes.post("/subscription/cancel", async (c) => {
    const { db, identity } = await resolve(c);
    const userId = await resolveUserId(db, identity);
    const result = await db.query<{ id: string }>(
      `UPDATE subscriptions
       SET status = 'cancelled', updated_at = NOW()
       WHERE user_id = $1 AND status IN ('active', 'trialing')
       RETURNING id, plan_name, status`,
      [userId],
    );
    if (!result.rows[0]) {
      return failure(c, "NO_ACTIVE_SUBSCRIPTION", "No active subscription found to cancel.", 404);
    }
    return success(c, result.rows[0], "Subscription cancelled");
  });

  return routes;
}

export function createSubscriptionWebhookRoute(dbFactory: (c: HonoContext<{ Bindings: Env }>) => Database | null) {
  const routes = new Hono<{ Bindings: Env }>();

  routes.post("/subscription/webhook", async (c) => {
    const db = dbFactory(c);
    if (!db) return failure(c, "DATABASE_NOT_CONFIGURED", "The database service is not configured.", 503);
    const input = await readJson(c, subscriptionWebhookSchema);

    // If existing subscription has this provider reference, update its status
    const existing = await db.query<{ id: string; user_id: string }>(
      "SELECT id, user_id FROM subscriptions WHERE provider_reference = $1",
      [input.providerReference],
    );

    if (existing.rows[0]) {
      await db.query(
        `UPDATE subscriptions
         SET status = $1, end_date = COALESCE($2, end_date), updated_at = NOW()
         WHERE id = $3`,
        [input.status, input.endDate ?? null, existing.rows[0].id],
      );
      return success(c, { updated: true, subscriptionId: existing.rows[0].id });
    }

    // If caller provided userEmail, locate user
    if (input.userEmail) {
      const user = await db.query<{ id: string }>("SELECT id FROM users WHERE email = $1", [input.userEmail]);
      if (user.rows[0]) {
        const today = new Date().toISOString().substring(0, 10);
        const inserted = await db.query<{ id: string }>(
          `INSERT INTO subscriptions (user_id, plan_name, status, provider, provider_reference, start_date, end_date)
           VALUES ($1, COALESCE($2, 'premium'), $3, $4, $5, COALESCE($6, $7), $8)
           RETURNING id`,
          [
            user.rows[0].id,
            input.planName ?? null,
            input.status,
            input.provider,
            input.providerReference,
            input.startDate ?? null,
            today,
            input.endDate ?? null,
          ],
        );
        return success(c, { created: true, subscriptionId: inserted.rows[0].id }, "Subscription created from webhook", 201);
      }
    }

    return failure(c, "USER_OR_SUBSCRIPTION_NOT_FOUND", "Could not associate subscription webhook with a user.", 404);
  });

  return routes;
}
