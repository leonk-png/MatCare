import { Hono, type Context } from "hono";
import { z } from "zod";
import type { Database, Identity, Variables } from "../types/context.js";
import { resolveUserId } from "../repositories/users.js";
import { HttpError, success } from "../utils/responses.js";
import { R2StorageService, type StorageService } from "./storage.js";

const DEFAULT_MAX_UPLOAD_BYTES = 15 * 1024 * 1024;
const categories = ["antenatal_card", "lab_result", "scan", "prescription", "other"] as const;
const categorySchema = z.enum(categories);
const uuidSchema = z.uuid();
type Bindings = { Bindings: Env; Variables: Variables };
type RequestContext = Context<Bindings>;
type RecordContext = { db: Database; identity: Identity };
type RecordRow = {
  id: string; pregnancy_profile_id: string | null; title: string; record_type: string;
  storage_key: string; uploaded_at: string; created_at: string; updated_at: string;
  original_filename: string | null; mime_type: string | null; file_size: number | null;
};

function safeFilename(value: string): string {
  const leaf = value.replaceAll("\\", "/").split("/").pop() ?? "document";
  const cleaned = leaf.normalize("NFKC").replace(/[^A-Za-z0-9._-]/g, "_").replace(/\.{2,}/g, ".").slice(0, 120);
  return cleaned && cleaned !== "." ? cleaned : "document";
}

function detectedMime(bytes: Uint8Array): string | null {
  if (bytes.length >= 5 && bytes[0] === 0x25 && bytes[1] === 0x50 && bytes[2] === 0x44 && bytes[3] === 0x46 && bytes[4] === 0x2d) return "application/pdf";
  if (bytes.length >= 3 && bytes[0] === 0xff && bytes[1] === 0xd8 && bytes[2] === 0xff) return "image/jpeg";
  if (bytes.length >= 8 && [137, 80, 78, 71, 13, 10, 26, 10].every((byte, i) => bytes[i] === byte)) return "image/png";
  if (bytes.length >= 12 && String.fromCharCode(...bytes.slice(0, 4)) === "RIFF" && String.fromCharCode(...bytes.slice(8, 12)) === "WEBP") return "image/webp";
  return null;
}

function parseRecordId(value: string): string {
  const parsed = uuidSchema.safeParse(value);
  if (!parsed.success) throw new HttpError(400, "INVALID_ID", "The document id must be a UUID.");
  return parsed.data;
}

function configuredMaximum(env: Env): number {
  const value = Number(env.MAX_UPLOAD_BYTES);
  return Number.isSafeInteger(value) && value > 0 && value <= 25 * 1024 * 1024 ? value : DEFAULT_MAX_UPLOAD_BYTES;
}

async function limitUploadBody(c: RequestContext, next: () => Promise<void>): Promise<Response | void> {
  const maxBytes = configuredMaximum(c.env) + 64 * 1024;
  const declaredLength = Number(c.req.header("content-length"));
  if (Number.isFinite(declaredLength) && declaredLength > maxBytes) {
    throw new HttpError(413, "FILE_TOO_LARGE", "The upload request exceeds the configured file size limit.");
  }
  const reader = c.req.raw.body?.getReader();
  if (!reader) return next();
  const chunks: Uint8Array[] = [];
  let totalBytes = 0;
  try {
    while (true) {
      const { done, value } = await reader.read();
      if (done) break;
      totalBytes += value.byteLength;
      if (totalBytes > maxBytes) {
        await reader.cancel();
        throw new HttpError(413, "FILE_TOO_LARGE", "The upload request exceeds the configured file size limit.");
      }
      chunks.push(value);
    }
  } finally { reader.releaseLock(); }
  const body = new ReadableStream<Uint8Array>({ start(controller) { for (const chunk of chunks) controller.enqueue(chunk); controller.close(); } });
  const requestInit: RequestInit = { body };
  Object.assign(requestInit, { duplex: "half" });
  c.req.raw = new Request(c.req.raw, requestInit);
  return next();
}

export function createHealthRecordRoutes(
  resolve: (context: RequestContext) => Promise<RecordContext>,
  storageFactory: (context: RequestContext) => StorageService = (context) => new R2StorageService(context.env.MATCARE_FILES),
) {
  const routes = new Hono<Bindings>();

  routes.post("/health-records/upload", limitUploadBody, async (c) => {
    const maxUploadBytes = configuredMaximum(c.env);
    const declaredLength = Number(c.req.header("content-length"));
    if (!Number.isFinite(declaredLength) || declaredLength <= 0) throw new HttpError(400, "CONTENT_LENGTH_REQUIRED", "The upload request must include its content length.");
    if (declaredLength > maxUploadBytes + 64 * 1024) throw new HttpError(413, "FILE_TOO_LARGE", `Files must be ${Math.floor(maxUploadBytes / (1024 * 1024))} MB or smaller.`);

    let form: FormData;
    try { form = await c.req.raw.formData(); }
    catch { throw new HttpError(400, "INVALID_MULTIPART", "Upload a file using multipart form data."); }
    const file = form.get("file");
    if (!(file instanceof File)) throw new HttpError(400, "FILE_REQUIRED", "Choose a document to upload.");
    if (file.size < 1) throw new HttpError(400, "EMPTY_FILE", "The selected file is empty.");
    if (file.size > maxUploadBytes) throw new HttpError(413, "FILE_TOO_LARGE", `Files must be ${Math.floor(maxUploadBytes / (1024 * 1024))} MB or smaller.`);

    const title = z.string().trim().min(1).max(160).safeParse(form.get("title"));
    const category = categorySchema.safeParse(form.get("recordType"));
    const pregnancyProfile = form.get("pregnancyProfileId");
    const profileId = pregnancyProfile === null || pregnancyProfile === "" ? null : uuidSchema.safeParse(pregnancyProfile);
    if (!title.success || !category.success || (profileId !== null && !profileId.success)) {
      throw new HttpError(422, "VALIDATION_ERROR", "Provide a title, valid document category, and valid pregnancy profile id.");
    }

    const bytes = new Uint8Array(await file.arrayBuffer());
    const mimeType = detectedMime(bytes);
    if (!mimeType || file.type.toLowerCase() !== mimeType) throw new HttpError(422, "UNSUPPORTED_FILE", "Upload a valid PDF, JPEG, PNG, or WebP file.");
    const { db, identity } = await resolve(c);
    const userId = await resolveUserId(db, identity);
    const id = crypto.randomUUID();
    const filename = safeFilename(file.name);
    const key = `users/${encodeURIComponent(identity.subject)}/health-records/${id}/${filename}`;
    const storage = storageFactory(c);
    try {
      await storage.upload(key, bytes, mimeType);
    } catch {
      throw new HttpError(503, "FILE_STORAGE_UNAVAILABLE", "The document could not be stored. Please try again.");
    }
    try {
      const result = await db.query<RecordRow>(
        `INSERT INTO health_records (id, user_id, pregnancy_profile_id, title, record_type, storage_key, original_filename, mime_type, file_size)
         SELECT $1, $2, $3, $4, $5, $6, $7, $8, $9
         WHERE $3::uuid IS NULL OR EXISTS (SELECT 1 FROM pregnancy_profiles WHERE id = $3 AND user_id = $2)
         RETURNING id, pregnancy_profile_id, title, record_type, uploaded_at, created_at, updated_at, original_filename, mime_type, file_size`,
        [id, userId, profileId === null ? null : profileId.data, title.data, category.data, key, filename, mimeType, file.size],
      );
      if (!result.rows[0]) {
        await storage.delete(key);
        throw new HttpError(422, "INVALID_PREGNANCY_PROFILE", "The selected pregnancy profile is unavailable.");
      }
      return success(c, result.rows[0], "Document uploaded", 201);
    } catch (error) {
      if (error instanceof HttpError) throw error;
      try { await storage.delete(key); }
      catch { console.error(JSON.stringify({ event: "health_record_orphan_cleanup_failed" })); }
      throw new HttpError(503, "RECORD_SAVE_FAILED", "The document details could not be saved. Please try again.");
    }
  });

  routes.get("/health-records", async (c) => {
    const { db, identity } = await resolve(c);
    const userId = await resolveUserId(db, identity);
    const page = Number(c.req.query("page") ?? "1");
    const pageSize = Number(c.req.query("pageSize") ?? "20");
    if (!Number.isInteger(page) || page < 1 || page > 10000 || !Number.isInteger(pageSize) || pageSize < 1 || pageSize > 50) throw new HttpError(400, "INVALID_PAGINATION", "Use page 1 or higher and a pageSize from 1 to 50.");
    const rawCategory = c.req.query("category");
    if (rawCategory !== undefined && !categorySchema.safeParse(rawCategory).success) throw new HttpError(400, "INVALID_CATEGORY", "The document category is not supported.");
    const result = await db.query<RecordRow>(
      `SELECT id, pregnancy_profile_id, title, record_type, uploaded_at, created_at, updated_at, original_filename, mime_type, file_size
       FROM health_records WHERE user_id = $1 AND deleted_at IS NULL AND ($2::text IS NULL OR record_type = $2)
       ORDER BY uploaded_at DESC, id DESC LIMIT $3 OFFSET $4`,
      [userId, rawCategory ?? null, pageSize, (page - 1) * pageSize],
    );
    return success(c, { items: result.rows, page, pageSize, hasMore: result.rows.length === pageSize });
  });

  routes.get("/health-records/:id", async (c) => {
    const { db, identity } = await resolve(c);
    const userId = await resolveUserId(db, identity);
    const id = parseRecordId(c.req.param("id"));
    const result = await db.query<RecordRow>(
      `SELECT id, pregnancy_profile_id, title, record_type, uploaded_at, created_at, updated_at, original_filename, mime_type, file_size
       FROM health_records WHERE id = $1 AND user_id = $2 AND deleted_at IS NULL`, [id, userId]);
    if (!result.rows[0]) throw new HttpError(404, "NOT_FOUND", "Health record not found.");
    return success(c, result.rows[0]);
  });

  routes.get("/health-records/:id/download", async (c) => {
    const { db, identity } = await resolve(c);
    const userId = await resolveUserId(db, identity);
    const id = parseRecordId(c.req.param("id"));
    const result = await db.query<RecordRow>("SELECT id, storage_key, original_filename, mime_type FROM health_records WHERE id = $1 AND user_id = $2 AND deleted_at IS NULL", [id, userId]);
    const record = result.rows[0];
    if (!record) throw new HttpError(404, "NOT_FOUND", "Health record not found.");
    const object = await storageFactory(c).download(record.storage_key);
    if (!object?.body) throw new HttpError(404, "FILE_NOT_FOUND", "The stored document is not available.");
    const filename = safeFilename(record.original_filename ?? "document");
    return new Response(object.body, { headers: {
      "Content-Type": record.mime_type ?? "application/octet-stream",
      "Content-Disposition": `attachment; filename="${filename}"`,
      "Cache-Control": "private, no-store",
      "X-Content-Type-Options": "nosniff",
    } });
  });

  routes.delete("/health-records/:id", async (c) => {
    const { db, identity } = await resolve(c);
    const userId = await resolveUserId(db, identity);
    const id = parseRecordId(c.req.param("id"));
    const result = await db.query<{ storage_key: string }>(
      "UPDATE health_records SET deleted_at = COALESCE(deleted_at, now()) WHERE id = $1 AND user_id = $2 RETURNING storage_key", [id, userId]);
    const record = result.rows[0];
    if (!record) throw new HttpError(404, "NOT_FOUND", "Health record not found.");
    try { await storageFactory(c).delete(record.storage_key); }
    catch { throw new HttpError(503, "FILE_DELETE_PENDING", "The document was hidden, but storage cleanup could not finish. Retry deletion later."); }
    try {
      await db.query("DELETE FROM health_records WHERE id = $1 AND user_id = $2 AND deleted_at IS NOT NULL", [id, userId]);
    } catch {
      throw new HttpError(503, "RECORD_DELETE_PENDING", "The file was removed, but its details could not be cleared. Retry deletion later.");
    }
    return success(c, { id, deleted: true }, "Document permanently deleted");
  });
  return routes;
}
