import type { Context } from "hono";

export function success<T>(c: Context, data: T, message = "Request completed successfully", status: 200 | 201 = 200) {
  return c.json({ success: true as const, data, message }, status);
}

export function failure(c: Context, code: string, message: string, status: 400 | 403 | 404 | 409 | 410 | 413 | 422 | 429 | 500 | 502 | 503 = 400) {
  return c.json({ success: false as const, error: { code, message } }, status);
}

export class HttpError extends Error {
  constructor(readonly status: 400 | 403 | 404 | 409 | 410 | 413 | 422 | 429 | 502 | 503, readonly code: string, message: string) { super(message); }
}

export async function readJson<T>(c: Context, schema: { safeParse(value: unknown): { success: true; data: T } | { success: false; error: { issues: Array<{ path: PropertyKey[]; message: string }> } } }): Promise<T> {
  const reader = c.req.raw.body?.getReader();
  if (!reader) throw new HttpError(400, "INVALID_JSON", "A JSON request body is required.");
  const chunks: Uint8Array[] = [];
  let length = 0;
  try {
    while (true) {
      const { done, value } = await reader.read();
      if (done) break;
      length += value.byteLength;
      if (length > 64 * 1024) { await reader.cancel(); throw new HttpError(413, "REQUEST_TOO_LARGE", "Request body exceeds 64 KB."); }
      chunks.push(value);
    }
  } finally { reader.releaseLock(); }
  let body: unknown;
  try {
    const merged = new Uint8Array(length);
    let offset = 0;
    for (const chunk of chunks) { merged.set(chunk, offset); offset += chunk.length; }
    body = JSON.parse(new TextDecoder().decode(merged));
  } catch { throw new HttpError(400, "INVALID_JSON", "Request body must contain valid JSON."); }
  const parsed = schema.safeParse(body);
  if (!parsed.success) throw new HttpError(422, "VALIDATION_ERROR", parsed.error.issues.map((issue) => `${issue.path.join(".")}: ${issue.message}`).join("; "));
  return parsed.data;
}
