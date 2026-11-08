import { describe, expect, it } from "vitest";
import { createApp } from "../src/app.js";
import type { Database } from "../src/types/context.js";

const ENV = {
  APP_ENV: "test",
  API_VERSION: "1",
  CORS_ORIGINS: "https://matcare.example",
  DATABASE_URL: "postgres://test",
  AUTH_JWT_ISSUER: "https://issuer.example",
  AUTH_JWT_JWKS_URL: "https://issuer.example/.well-known/jwks.json",
} as unknown as Env;

class FakeSubscriptionDb implements Database {
  readonly calls: Array<{ text: string; params: unknown[] }> = [];
  async query<Row>(text: string, params: unknown[] = []): Promise<{ rows: Row[] }> {
    this.calls.push({ text, params });
    let rows: unknown[] = [];

    if (text.includes("INSERT INTO users")) {
      rows = [{ id: "test-user-uuid" }];
    } else if (text.includes("SELECT id, plan_name, status") && text.includes("FROM subscriptions")) {
      rows = [{
        id: "sub-1",
        plan_name: "premium_monthly",
        status: "active",
        provider: "mock",
        provider_reference: "ref_123",
        start_date: "2026-11-01",
        end_date: null,
        created_at: "2026-11-01T00:00:00Z",
      }];
    } else if (text.includes("INSERT INTO subscriptions")) {
      rows = [{
        id: "sub-new",
        plan_name: params[1],
        status: "active",
        provider: params[2] ?? "mock",
        provider_reference: params[3] ?? "ref",
        start_date: "2026-11-08",
        end_date: null,
        created_at: "2026-11-08T00:00:00Z",
      }];
    } else if (text.includes("UPDATE subscriptions") && text.includes("status = 'cancelled'")) {
      rows = [{ id: "sub-1", plan_name: "premium_monthly", status: "cancelled" }];
    } else if (text.includes("SELECT id, user_id FROM subscriptions WHERE provider_reference")) {
      if (params[0] === "existing_ref") {
        rows = [{ id: "sub-1", user_id: "test-user-uuid" }];
      }
    } else if (text.includes("SELECT id FROM users WHERE email")) {
      if (params[0] === "webhook_user@example.com") {
        rows = [{ id: "webhook-user-uuid" }];
      }
    }

    return { rows: rows as Row[] };
  }
}

function harness(db = new FakeSubscriptionDb()) {
  const app = createApp({
    databaseFactory: () => db,
    verifyToken: async () => ({ subject: "user-test", email: "user@example.com", fullName: "User Test" }),
  });
  const request = (path: string, init: RequestInit = {}) =>
    app.request(`/api${path}`, {
      ...init,
      headers: { ...(init.headers ?? {}), Authorization: "Bearer token" },
    }, ENV);
  return { app, db, request };
}

describe("Subscription & Billing API", () => {
  it("retrieves caller current subscription", async () => {
    const { request } = harness();
    const res = await request("/subscription");
    expect(res.status).toBe(200);
    const json = (await res.json()) as { data: { plan_name: string; status: string } };
    expect(json.data.plan_name).toBe("premium_monthly");
    expect(json.data.status).toBe("active");
  });

  it("creates checkout subscription session", async () => {
    const { request } = harness();
    const res = await request("/subscription/checkout", {
      method: "POST",
      headers: { "Content-Type": "application/json" },
      body: JSON.stringify({ planName: "premium_annual", provider: "mock" }),
    });
    expect(res.status).toBe(201);
    const json = (await res.json()) as { data: { checkoutUrl: string; subscription: { id: string } } };
    expect(json.data.checkoutUrl).toContain("checkout");
  });

  it("cancels an active subscription", async () => {
    const { request } = harness();
    const res = await request("/subscription/cancel", {
      method: "POST",
      headers: { "Content-Type": "application/json" },
      body: JSON.stringify({}),
    });
    expect(res.status).toBe(200);
    const json = (await res.json()) as { data: { status: string } };
    expect(json.data.status).toBe("cancelled");
  });

  it("handles provider webhook updates for existing subscriptions", async () => {
    const { app } = harness();
    const res = await app.request("/api/subscription/webhook", {
      method: "POST",
      headers: { "Content-Type": "application/json" },
      body: JSON.stringify({
        provider: "stripe",
        providerReference: "existing_ref",
        status: "active",
      }),
    }, ENV);
    expect(res.status).toBe(200);
    const json = (await res.json()) as { data: { updated: boolean } };
    expect(json.data.updated).toBe(true);
  });

  it("handles provider webhook creating subscription by email", async () => {
    const { app } = harness();
    const res = await app.request("/api/subscription/webhook", {
      method: "POST",
      headers: { "Content-Type": "application/json" },
      body: JSON.stringify({
        provider: "stripe",
        providerReference: "new_ref_123",
        status: "active",
        planName: "premium_monthly",
        userEmail: "webhook_user@example.com",
      }),
    }, ENV);
    expect(res.status).toBe(201);
    const json = (await res.json()) as { data: { created: boolean } };
    expect(json.data.created).toBe(true);
  });
});

