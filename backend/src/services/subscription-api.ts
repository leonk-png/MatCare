import { Hono, type Context } from "hono";
import { failure } from "../utils/responses.js";

type Bindings = { Bindings: Env };
type RequestContext = Context<Bindings>;

function unavailable(c: RequestContext) {
  return failure(
    c,
    "SUBSCRIPTIONS_NOT_CONFIGURED",
    "Subscriptions are unavailable until a payment provider and signed webhook verification are configured.",
    503,
  );
}

export function createSubscriptionRoutes() {
  const routes = new Hono<Bindings>();

  routes.get("/subscription", (c) => unavailable(c));
  routes.post("/subscription/checkout", (c) => unavailable(c));
  routes.post("/subscription/cancel", (c) => unavailable(c));

  return routes;
}

export function createSubscriptionWebhookRoute() {
  const routes = new Hono<Bindings>();
  routes.post("/subscription/webhook", (c) => unavailable(c));
  return routes;
}
