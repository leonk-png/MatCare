import { describe, expect, it } from "vitest";
import { createApp } from "../src/app.js";
import type { Database } from "../src/types/context.js";
import { sendFcm } from "../src/services/notifications-api.js";

const env = { APP_ENV: "test", API_VERSION: "1", DATABASE_URL: "postgres://test", AUTH_JWT_ISSUER: "https://issuer.example", AUTH_JWT_AUDIENCE: "https://api.example", AUTH_JWT_JWKS_URL: "https://issuer.example/jwks", FCM_PROJECT_ID: "project", FCM_SERVICE_ACCOUNT_JSON: "{}" } as unknown as Env;
class FakeDb implements Database {
  calls: Array<{ sql: string; params: unknown[] }> = [];
  mode: "enabled" | "disabled" | "token-conflict" = "enabled";
  async query<Row>(sql: string, params: unknown[] = []): Promise<{ rows: Row[] }> {
    this.calls.push({ sql, params });
    let rows: unknown[] = [];
    if (sql.includes("INSERT INTO users")) rows = [{ id: "account-a" }];
    else if (sql.includes("INSERT INTO device_tokens")) rows = this.mode === "token-conflict" ? [] : [{ id: "device-a" }];
    else if (sql.includes("SELECT push_notifications_enabled, general_updates_enabled")) rows = this.mode === "enabled" ? [{ push_notifications_enabled: true, general_updates_enabled: true }] : [{ push_notifications_enabled: false, general_updates_enabled: true }];
    else if (sql.includes("SELECT token FROM device_tokens")) rows = [{ token: "example-token-value-1234567890" }];
    else if (sql.includes("SELECT push_notifications_enabled AS")) rows = [{ pushNotificationsEnabled: false, pregnancyEducationEnabled: false, appointmentRemindersEnabled: false, milestoneNotificationsEnabled: false, generalUpdatesEnabled: false }];
    return { rows: rows as Row[] };
  }
}

function harness(db = new FakeDb()) {
  const app = createApp({ databaseFactory: () => db, verifyToken: async () => ({ subject: "auth-subject", email: "person@example.test", fullName: null }), notificationRateLimiter: async () => true, notificationSender: async (_env, _token, message) => { expect(message.body).toBe("Your MatCare reminder is ready."); return "sent"; } });
  const request = (path: string, init: RequestInit = {}) => app.request(`/api${path}`, { ...init, headers: { Authorization: "Bearer session", ...(init.headers ?? {}) } }, env);
  return { db, request, unauthenticated: () => app.request("/api/notifications/preferences", {}, env) };
}

describe("notification API", () => {
  it("bounds Google token and FCM requests with abort signals", async () => {
    const keyPair = await crypto.subtle.generateKey(
      { name: "RSASSA-PKCS1-v1_5", modulusLength: 2048, publicExponent: new Uint8Array([1, 0, 1]), hash: "SHA-256" },
      true,
      ["sign", "verify"],
    );
    const privateKeyBytes = new Uint8Array(await crypto.subtle.exportKey("pkcs8", keyPair.privateKey));
    const privateKeyBase64 = btoa(String.fromCharCode(...privateKeyBytes));
    const projectId = `timeout-test-${crypto.randomUUID()}`;
    const testEnv = {
      ...env,
      FCM_PROJECT_ID: projectId,
      FCM_SERVICE_ACCOUNT_JSON: JSON.stringify({
        client_email: "matcare-test@example.test",
        private_key: `-----BEGIN PRIVATE KEY-----\n${privateKeyBase64}\n-----END PRIVATE KEY-----`,
        token_uri: "https://oauth.example.test/token",
      }),
    } as unknown as Env;
    const signals: AbortSignal[] = [];
    let fcmPayload: Record<string, unknown> | undefined;
    const fetcher: typeof fetch = async (_input, init) => {
      if (!(init?.signal instanceof AbortSignal)) throw new Error("request signal missing");
      signals.push(init.signal);
      if (signals.length === 2) fcmPayload = JSON.parse(String(init.body)) as Record<string, unknown>;
      return signals.length === 1
        ? Response.json({ access_token: "test-access-token", expires_in: 3600 })
        : Response.json({ name: "projects/test/messages/1" });
    };

    await sendFcm(testEnv, "test-device-token", {
      title: "MatCare",
      body: "A reminder is ready.",
      category: "general",
      type: "test",
      destination: "settings",
    }, fetcher);

    expect(signals).toHaveLength(2);
    expect(signals.every((signal) => !signal.aborted)).toBe(true);
    expect(fcmPayload).toMatchObject({
      message: {
        fid: "test-device-token",
        notification: { title: "MatCare", body: "A reminder is ready." },
      },
    });
    expect(fcmPayload?.message).not.toHaveProperty("token");
  });

  it("requires the verified session before allowing preferences access", async () => {
    const { unauthenticated } = harness();
    expect((await unauthenticated()).status).toBe(401);
  });

  it("registers a validated device under the authenticated database user", async () => {
    const { db, request } = harness();
    const response = await request("/notifications/register-device", { method: "POST", headers: { "Content-Type": "application/json" }, body: JSON.stringify({ token: "example-token-value-1234567890", platform: "android" }) });
    expect(response.status).toBe(201);
    const insert = db.calls.find((call) => call.sql.includes("INSERT INTO device_tokens"));
    expect(insert?.params[0]).toBe("account-a");
    expect(insert?.sql).toContain("WHERE device_tokens.user_id = EXCLUDED.user_id");
  });

  it("does not transfer an existing FCM token to a second identity", async () => {
    const db = new FakeDb(); db.mode = "token-conflict";
    const { request } = harness(db);
    const response = await request("/notifications/register-device", { method: "POST", headers: { "Content-Type": "application/json" }, body: JSON.stringify({ token: "example-token-value-1234567890", platform: "ios" }) });
    expect(response.status).toBe(409);
  });

  it("refuses test delivery when preferences are disabled", async () => {
    const db = new FakeDb(); db.mode = "disabled";
    const { request } = harness(db);
    const response = await request("/notifications/test", { method: "POST", headers: { "Content-Type": "application/json" }, body: "{}" });
    expect(response.status).toBe(409);
    expect(db.calls.some((call) => call.sql.includes("SELECT token FROM device_tokens"))).toBe(false);
  });

  it("sends a test only to the authenticated user's active device", async () => {
    const { db, request } = harness();
    const response = await request("/notifications/test", { method: "POST", headers: { "Content-Type": "application/json" }, body: "{}" });
    expect(response.status).toBe(200);
    expect(db.calls.find((call) => call.sql.includes("SELECT token FROM device_tokens"))?.params).toEqual(["account-a"]);
  });

  it("sends scheduled education notifications idempotently", async () => {
    const sentMessages: unknown[] = [];
    class ScheduledFakeDb implements Database {
      calls: Array<{ sql: string; params: unknown[] }> = [];
      async query<Row>(sql: string, params: unknown[] = []): Promise<{ rows: Row[] }> {
        this.calls.push({ sql, params });
        let rows: unknown[] = [];
        if (sql.includes("FROM pregnancy_profiles pp")) {
          rows = [{
            pregnancy_id: "preg-1",
            user_id: "user-1",
            token: "fcm-token-1",
            pregnancy_start_date: "2026-06-01",
            estimated_due_date: null,
          }];
        } else if (sql.includes("INSERT INTO notification_deliveries")) {
          rows = [{ id: "delivery-1" }];
        } else if (sql.includes("SELECT title FROM pregnancy_education")) {
          rows = [{ title: "Your baby is the size of a mango" }];
        }
        return { rows: rows as Row[] };
      }
    }
    const db = new ScheduledFakeDb();
    const { sendScheduledEducationAndMilestoneNotifications } = await import("../src/services/notifications-api.js");
    await sendScheduledEducationAndMilestoneNotifications(
      db,
      env,
      async (_e, _t, msg) => {
        sentMessages.push(msg);
        return "sent";
      },
    );
    expect(sentMessages.length).toBe(1);
    expect((sentMessages[0] as { title: string }).title).toContain("Week");
    expect((sentMessages[0] as { body: string }).body).toBe("Your baby is the size of a mango");
    expect(db.calls.some((c) => c.sql.includes("UPDATE notification_deliveries SET status=$1"))).toBe(true);
  });
});

