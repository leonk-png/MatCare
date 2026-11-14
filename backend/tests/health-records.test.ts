import { describe, expect, it } from "vitest";
import { createApp } from "../src/app.js";
import type { Database } from "../src/types/context.js";
import type { StorageService } from "../src/services/storage.js";

const ENV = { APP_ENV: "test", API_VERSION: "1", CORS_ORIGINS: "", DATABASE_URL: "postgres://test", AUTH_JWT_ISSUER: "https://issuer.example", AUTH_JWT_AUDIENCE: "https://api.example", AUTH_JWT_JWKS_URL: "https://issuer.example/jwks" } as unknown as Env;
type StoredRecord = { id: string; user_id: string; storage_key: string; title: string; record_type: string; original_filename: string; mime_type: string; file_size: number; uploaded_at: string; deleted_at: string | null };

class RecordDatabase implements Database {
  calls: Array<{ text: string; params: unknown[] }> = [];
  records = new Map<string, StoredRecord>();
  failInsert = false;
  failMetadataDelete = false;

  async query<Row>(text: string, params: unknown[] = []): Promise<{ rows: Row[] }> {
    this.calls.push({ text, params });
    let rows: unknown[] = [];
    if (text.includes("INSERT INTO users")) {
      rows = [{ id: params[0] === "user-b" ? "db-user-b" : "db-user-a" }];
    } else if (text.includes("INSERT INTO health_records")) {
      if (this.failInsert) throw new Error("database unavailable");
      const row: StoredRecord = { id: String(params[0]), user_id: String(params[1]), storage_key: String(params[5]), title: String(params[3]), record_type: String(params[4]), original_filename: String(params[6]), mime_type: String(params[7]), file_size: Number(params[8]), uploaded_at: "2026-11-06T10:00:00.000Z", deleted_at: null };
      this.records.set(row.id, row);
      const metadata = { id: row.id, pregnancy_profile_id: null, title: row.title, record_type: row.record_type, uploaded_at: row.uploaded_at, created_at: row.uploaded_at, updated_at: row.uploaded_at, original_filename: row.original_filename, mime_type: row.mime_type, file_size: row.file_size };
      rows = [metadata];
    } else if (text.includes("DELETE FROM health_records")) {
      if (this.failMetadataDelete) throw new Error("database unavailable");
      const row = this.records.get(String(params[0]));
      if (row && row.user_id === params[1] && row.deleted_at !== null) this.records.delete(row.id);
    } else if (text.includes("UPDATE health_records")) {
      const row = this.records.get(String(params[0]));
      if (row && row.user_id === params[1]) { row.deleted_at = row.deleted_at ?? "2026-11-06T10:00:00.000Z"; rows = [{ storage_key: row.storage_key }]; }
    } else if (text.includes("FROM health_records")) {
      const userId = String(params[1] ?? params[0]);
      const row = this.records.get(String(params[0]));
      if (text.includes("LIMIT $3 OFFSET $4")) {
        rows = [...this.records.values()].filter((item) => item.user_id === String(params[0]) && item.deleted_at === null && (params[1] == null || item.record_type === params[1])).slice(Number(params[3]), Number(params[3]) + Number(params[2]));
      } else if (row && row.user_id === userId && (text.includes("deleted_at IS NULL") ? row.deleted_at === null : true)) {
        rows = [row];
      }
    }
    return { rows: rows as Row[] };
  }
}

class MemoryStorage implements StorageService {
  objects = new Map<string, Uint8Array>();
  failUpload = false;
  failDelete = false;
  async upload(key: string, bytes: Uint8Array): Promise<void> { if (this.failUpload) throw new Error("R2 down"); this.objects.set(key, bytes); }
  async download(key: string) { const bytes = this.objects.get(key); return bytes ? { body: new Blob([new Uint8Array(bytes).buffer]).stream(), httpMetadata: { contentType: "image/jpeg" } } : null; }
  async delete(key: string): Promise<void> { if (this.failDelete) throw new Error("R2 down"); this.objects.delete(key); }
  async deletePrefix(prefix: string): Promise<void> { for (const key of [...this.objects.keys()]) if (key.startsWith(prefix)) await this.delete(key); }
}

function multipartRequest(fields: Record<string, string>, file?: { name: string; type: string; bytes: Uint8Array }): RequestInit {
  const boundary = "matcare-test-boundary";
  const chunks: Uint8Array[] = [];
  const add = (value: string | Uint8Array) => chunks.push(typeof value === "string" ? new TextEncoder().encode(value) : value);
  for (const [name, value] of Object.entries(fields)) add(`--${boundary}\r\nContent-Disposition: form-data; name="${name}"\r\n\r\n${value}\r\n`);
  if (file) { add(`--${boundary}\r\nContent-Disposition: form-data; name="file"; filename="${file.name}"\r\nContent-Type: ${file.type}\r\n\r\n`); add(file.bytes); add("\r\n"); }
  add(`--${boundary}--\r\n`);
  const body = new Uint8Array(chunks.reduce((size, chunk) => size + chunk.length, 0));
  let offset = 0;
  for (const chunk of chunks) { body.set(chunk, offset); offset += chunk.length; }
  return { method: "POST", headers: { "Content-Type": `multipart/form-data; boundary=${boundary}`, "Content-Length": String(body.length) }, body };
}

function harness() {
  const db = new RecordDatabase();
  const storage = new MemoryStorage();
  const app = createApp({
    databaseFactory: () => db,
    storageFactory: () => storage,
    verifyToken: async (token) => ({ subject: token, email: `${token}@example.test`, fullName: null }),
  });
  const request = (path: string, init: RequestInit = {}, token = "user-a") => app.request(`/api${path}`, { ...init, headers: { ...(init.headers ?? {}), Authorization: `Bearer ${token}` } }, ENV);
  return { app, db, storage, request };
}

const jpg = new Uint8Array([0xff, 0xd8, 0xff, 0x01]);
const uploadFields = { title: "Scan result", recordType: "scan" };
const validUpload = () => multipartRequest(uploadFields, { name: "scan.jpg", type: "image/jpeg", bytes: jpg });

describe("private health records", () => {
  it("requires JWT authentication", async () => {
    const { app } = harness();
    expect((await app.request("/api/health-records", {}, ENV)).status).toBe(401);
  });

  it("uploads a signature-checked file to R2 and returns metadata only", async () => {
    const { request, db, storage } = harness();
    const response = await request("/health-records/upload", validUpload());
    expect(response.status).toBe(201);
    const json = await response.json() as { data: Record<string, unknown> };
    expect(json.data).toMatchObject({ title: "Scan result", record_type: "scan", mime_type: "image/jpeg", file_size: 4 });
    expect(json.data.id).toMatch(/^[\da-f-]{36}$/i);
    expect(json.data).not.toHaveProperty("storage_key");
    expect([...storage.objects.keys()][0]).toMatch(/^users\/user-a\/health-records\//);
    expect(db.calls.find((call) => call.text.includes("INSERT INTO health_records"))?.text).toContain("pregnancy_profiles");
  });

  it("rejects missing files, unsupported MIME/signatures, and invalid categories", async () => {
    const { request, storage } = harness();
    expect((await request("/health-records/upload", multipartRequest(uploadFields))).status).toBe(400);
    expect((await request("/health-records/upload", multipartRequest(uploadFields, { name: "bad.jpg", type: "image/jpeg", bytes: new Uint8Array([1, 2, 3]) }))).status).toBe(422);
    expect((await request("/health-records/upload", multipartRequest({ ...uploadFields, recordType: "exe" }, { name: "scan.jpg", type: "image/jpeg", bytes: jpg }))).status).toBe(422);
    expect(storage.objects.size).toBe(0);
  });

  it("enforces the configured request limit even when the client lies about content length", async () => {
    const { app } = harness();
    const payload = new Uint8Array(64 * 1024 + 11);
    const response = await app.request("/api/health-records/upload", {
      method: "POST",
      headers: { Authorization: "Bearer user-a", "Content-Type": "multipart/form-data; boundary=unused", "Content-Length": "1" },
      body: payload,
    }, { ...ENV, MAX_UPLOAD_BYTES: "10" });
    expect(response.status).toBe(413);
  });

  it("cleans up R2 when the database insert fails", async () => {
    const { request, db, storage } = harness(); db.failInsert = true;
    const response = await request("/health-records/upload", validUpload());
    expect(response.status).toBe(503);
    expect(storage.objects.size).toBe(0);
    expect(db.records.size).toBe(0);
  });

  it("scopes list, metadata, download and delete to the verified user", async () => {
    const { request, db, storage } = harness();
    const recordId = "33333333-3333-4333-8333-333333333333";
    db.records.set(recordId, { id: recordId, user_id: "db-user-a", storage_key: "users/user-a/health-records/a/scan.jpg", title: "Scan", record_type: "scan", original_filename: "scan.jpg", mime_type: "image/jpeg", file_size: 4, uploaded_at: "2026-11-06T10:00:00.000Z", deleted_at: null });
    storage.objects.set("users/user-a/health-records/a/scan.jpg", jpg);
    expect((await request(`/health-records/${recordId}`, {}, "user-b")).status).toBe(404);
    expect((await request(`/health-records/${recordId}/download`, {}, "user-b")).status).toBe(404);
    expect((await request(`/health-records/${recordId}`, { method: "DELETE" }, "user-b")).status).toBe(404);
    const download = await request(`/health-records/${recordId}/download`);
    expect(download.status).toBe(200);
    expect(new Uint8Array(await download.arrayBuffer())).toEqual(jpg);
    expect(download.headers.get("cache-control")).toBe("private, no-store");
    expect((await request("/health-records?page=2&pageSize=1&category=scan")).status).toBe(200);
    expect((await request(`/health-records/${recordId}`, { method: "DELETE" })).status).toBe(200);
    expect(storage.objects.size).toBe(0);
    expect(db.records.has(recordId)).toBe(false);
    const scopedQueries = db.calls.filter((call) => call.text.includes("health_records"));
    expect(scopedQueries.filter((call) => /SELECT|UPDATE/.test(call.text)).every((call) => call.text.includes("user_id"))).toBe(true);
  });

  it("returns safe errors for R2 failures and retries tombstoned deletes", async () => {
    const { request, db, storage } = harness();
    storage.failUpload = true;
    expect((await request("/health-records/upload", validUpload())).status).toBe(503);
    storage.failUpload = false;
    const recordId = "33333333-3333-4333-8333-333333333333";
    db.records.set(recordId, { id: recordId, user_id: "db-user-a", storage_key: "users/user-a/health-records/a/file.jpg", title: "Scan", record_type: "scan", original_filename: "scan.jpg", mime_type: "image/jpeg", file_size: 4, uploaded_at: "2026-11-06T10:00:00.000Z", deleted_at: null });
    storage.objects.set("users/user-a/health-records/a/file.jpg", jpg);
    storage.failDelete = true;
    expect((await request(`/health-records/${recordId}`, { method: "DELETE" })).status).toBe(503);
    expect((await request(`/health-records/${recordId}`, { method: "DELETE" })).status).toBe(503);
    storage.failDelete = false;
    db.failMetadataDelete = true;
    expect((await request(`/health-records/${recordId}`, { method: "DELETE" })).status).toBe(503);
    expect(db.records.get(recordId)?.deleted_at).not.toBeNull();
    db.failMetadataDelete = false;
    expect((await request(`/health-records/${recordId}`, { method: "DELETE" })).status).toBe(200);
    expect(db.records.has(recordId)).toBe(false);
    expect(storage.objects.size).toBe(0);
  });
});
