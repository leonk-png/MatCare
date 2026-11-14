import { describe, expect, it } from "vitest";
import { createApp } from "../src/app.js";
import type { Database } from "../src/types/context.js";

const ENV = {
  APP_ENV: "test",
  API_VERSION: "1",
  CORS_ORIGINS: "https://matcare.example",
  DATABASE_URL: "postgres://test",
  AUTH_JWT_ISSUER: "https://issuer.example",
  AUTH_JWT_AUDIENCE: "https://api.example",
  AUTH_JWT_JWKS_URL: "https://issuer.example/.well-known/jwks.json",
} as unknown as Env;

class TrackingDatabase implements Database {
  readonly calls: string[] = [];
  async query<Row>(text: string): Promise<{ rows: Row[] }> {
    this.calls.push(text);
    return { rows: [] };
  }
}

function harness() {
  const db = new TrackingDatabase();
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

describe("Subscription API fail-closed behavior", () => {
  it("keeps subscription reads disabled until a provider is configured", async () => {
    const { request, db } = harness();
    const response = await request("/subscription");
    expect(response.status).toBe(503);
    expect(await response.json()).toMatchObject({
      success: false,
      error: { code: "SUBSCRIPTIONS_NOT_CONFIGURED" },
    });
    expect(db.calls).toEqual([]);
  });

  it("does not create an active subscription without processing payment", async () => {
    const { request, db } = harness();
    const response = await request("/subscription/checkout", {
      method: "POST",
      headers: { "Content-Type": "application/json" },
      body: JSON.stringify({ planName: "premium_annual", provider: "mock" }),
    });
    expect(response.status).toBe(503);
    expect(await response.json()).toMatchObject({
      success: false,
      error: { code: "SUBSCRIPTIONS_NOT_CONFIGURED" },
    });
    expect(db.calls).toEqual([]);
  });

  it("does not claim cancellation until a provider integration can cancel it", async () => {
    const { request, db } = harness();
    const response = await request("/subscription/cancel", { method: "POST" });
    expect(response.status).toBe(503);
    expect(await response.json()).toMatchObject({
      success: false,
      error: { code: "SUBSCRIPTIONS_NOT_CONFIGURED" },
    });
    expect(db.calls).toEqual([]);
  });

  it("rejects unsigned public webhook updates without touching subscription records", async () => {
    const { app, db } = harness();
    const response = await app.request("/api/subscription/webhook", {
      method: "POST",
      headers: { "Content-Type": "application/json" },
      body: JSON.stringify({
        provider: "stripe",
        providerReference: "existing_ref",
        status: "active",
      }),
    }, ENV);
    expect(response.status).toBe(503);
    expect(await response.json()).toMatchObject({
      success: false,
      error: { code: "SUBSCRIPTIONS_NOT_CONFIGURED" },
    });
    expect(db.calls).toEqual([]);
  });
});
