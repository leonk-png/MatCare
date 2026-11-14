import { describe, expect, it } from "vitest";
import { createApp } from "../src/app.js";
import type { Database } from "../src/types/context.js";
import type { StorageService } from "../src/services/storage.js";

const ENV = {
  APP_ENV: "test",
  API_VERSION: "1",
  CORS_ORIGINS: "",
  DATABASE_URL: "postgres://test",
  AUTH_JWT_ISSUER: "https://issuer.example",
  AUTH_JWT_AUDIENCE: "https://api.example",
  AUTH_JWT_JWKS_URL: "https://issuer.example/jwks",
} as unknown as Env;

class AccountDatabase implements Database {
  hasUser = true;
  activeSubscription = false;
  userDeleted = false;
  tombstoned = false;
  calls: Array<{ text: string; params: unknown[] }> = [];

  async query<Row>(text: string, params: unknown[] = []): Promise<{ rows: Row[] }> {
    this.calls.push({ text, params });
    let rows: unknown[] = [];
    if (text.includes("SELECT id FROM users")) {
      rows = this.hasUser ? [{ id: "app-user-id" }] : [];
    } else if (text.includes("SELECT id FROM subscriptions")) {
      rows = this.activeSubscription ? [{ id: "active-subscription" }] : [];
    } else if (text.includes("UPDATE health_records")) {
      this.tombstoned = true;
    } else if (text.includes("DELETE FROM users")) {
      this.hasUser = false;
      this.userDeleted = true;
    }
    return { rows: rows as Row[] };
  }
}

class AccountStorage implements StorageService {
  objects = new Set([
    "users/auth-user/health-records/one/file.pdf",
    "users/auth-user/health-records/two/file.png",
  ]);
  failKey: string | null = null;

  async upload(): Promise<void> {}
  async download() { return null; }
  async delete(key: string): Promise<void> {
    if (key === this.failKey) throw new Error("storage unavailable");
    this.objects.delete(key);
  }
  async deletePrefix(prefix: string): Promise<void> {
    for (const key of [...this.objects]) {
      if (key.startsWith(prefix)) await this.delete(key);
    }
  }
}

function harness() {
  const db = new AccountDatabase();
  const storage = new AccountStorage();
  const app = createApp({
    databaseFactory: () => db,
    storageFactory: () => storage,
    verifyToken: async (token) => ({
      subject: token,
      email: `${token}@example.test`,
      fullName: null,
    }),
  });
  const request = () => app.request(
    "/api/account/data",
    { method: "DELETE", headers: { Authorization: "Bearer auth-user" } },
    ENV,
  );
  return { request, db, storage };
}

describe("account data deletion", () => {
  it("tombstones files and can retry cleanup before cascading account data", async () => {
    const { request, db, storage } = harness();
    storage.failKey = "users/auth-user/health-records/two/file.png";

    const failed = await request();
    expect(failed.status).toBe(503);
    expect(db.tombstoned).toBe(true);
    expect(db.userDeleted).toBe(false);
    expect(storage.objects.size).toBe(1);

    storage.failKey = null;
    const retried = await request();
    expect(retried.status).toBe(200);
    expect(db.userDeleted).toBe(true);
    expect(storage.objects.size).toBe(0);
    expect(db.calls.some((call) => call.text.includes("DELETE FROM users") && call.params[1] === "auth-user")).toBe(true);
  });

  it("blocks account deletion when a paid or pending subscription needs review", async () => {
    const { request, db, storage } = harness();
    db.activeSubscription = true;

    const response = await request();
    const body = await response.json() as { error: { code: string } };
    expect(response.status).toBe(409);
    expect(body.error.code).toBe("SUBSCRIPTION_REVIEW_REQUIRED");
    expect(db.tombstoned).toBe(false);
    expect(db.userDeleted).toBe(false);
    expect(storage.objects.size).toBe(2);
  });

  it("treats an account with no MatCare row as already cleaned", async () => {
    const { request, db, storage } = harness();
    db.hasUser = false;

    const response = await request();
    expect(response.status).toBe(200);
    expect(db.calls.some((call) => call.text.includes("DELETE FROM users"))).toBe(false);
    expect(storage.objects.size).toBe(0);
  });
});
