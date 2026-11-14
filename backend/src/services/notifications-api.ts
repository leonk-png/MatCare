import { Hono, type Context } from "hono";
import { z } from "zod";
import { resolveUserId } from "../repositories/users.js";
import type { Database, Variables } from "../types/context.js";
import { failure, readJson, success } from "../utils/responses.js";

type Bindings = { Bindings: Env & { DATABASE_URL?: string; FCM_PROJECT_ID?: string; FCM_SERVICE_ACCOUNT_JSON?: string; NOTIFICATION_LIMITER?: RateLimit }; Variables: Variables };
type Ctx = Context<Bindings>;
type Resolved = { db: Database; identity: Variables["identity"] };
export type NotificationCategory = "pregnancy_education" | "appointments" | "milestones" | "general";
export type PushSender = (env: Bindings["Bindings"], token: string, message: { title: string; body: string; category: NotificationCategory; type: string; destination: string }) => Promise<"sent" | "invalid">;
type Options = { resolve: (c: Ctx) => Promise<Resolved>; sender?: PushSender; rateLimiter?: (key: string, env: Bindings["Bindings"]) => Promise<boolean> };

const registerSchema = z.object({ token: z.string().trim().min(20).max(4096), platform: z.enum(["android", "ios"]) }).strict();
const preferencesSchema = z.object({ pushNotificationsEnabled: z.boolean(), pregnancyEducationEnabled: z.boolean(), appointmentRemindersEnabled: z.boolean(), milestoneNotificationsEnabled: z.boolean(), generalUpdatesEnabled: z.boolean() }).strict();
const preferencesSelect = `push_notifications_enabled AS "pushNotificationsEnabled", pregnancy_education_enabled AS "pregnancyEducationEnabled", appointment_reminders_enabled AS "appointmentRemindersEnabled", milestone_notifications_enabled AS "milestoneNotificationsEnabled", general_updates_enabled AS "generalUpdatesEnabled"`;

export function createNotificationRoutes(options: Options) {
  const routes = new Hono<Bindings>();
  const rateAllowed = async (key: string, env: Bindings["Bindings"]) => {
    try { return options.rateLimiter ? await options.rateLimiter(key, env) : (await env.NOTIFICATION_LIMITER?.limit({ key }))?.success ?? false; }
    catch { return false; }
  };
  routes.post("/notifications/register-device", async (c) => {
    if (!(await rateAllowed(`register:${c.get("identity").subject}`, c.env))) return failure(c, "RATE_LIMITED", "Please wait before updating this device again.", 429);
    const body = await readJson(c, registerSchema);
    const { db, identity } = await options.resolve(c);
    const userId = await resolveUserId(db, identity);
    const saved = await db.query<{ id: string }>(`INSERT INTO device_tokens (user_id, token, platform) VALUES ($1,$2,$3)
      ON CONFLICT (token) DO UPDATE SET platform = EXCLUDED.platform, is_active = TRUE, updated_at = NOW(), last_seen_at = NOW()
      WHERE device_tokens.user_id = EXCLUDED.user_id RETURNING id`, [userId, body.token, body.platform]);
    if (!saved.rows[0]) return failure(c, "DEVICE_OWNERSHIP_CONFLICT", "This device token is already associated with another account.", 409);
    return success(c, { registered: true }, "Device registered", 201);
  });
  routes.post("/notifications/unregister-device", async (c) => {
    const body = await readJson(c, z.object({ token: registerSchema.shape.token }).strict());
    const { db, identity } = await options.resolve(c);
    const userId = await resolveUserId(db, identity);
    await db.query("UPDATE device_tokens SET is_active = FALSE, updated_at = NOW() WHERE token = $1 AND user_id = $2", [body.token, userId]);
    return success(c, { removed: true });
  });
  routes.get("/notifications/preferences", async (c) => {
    const { db, identity } = await options.resolve(c);
    const userId = await resolveUserId(db, identity);
    await db.query("INSERT INTO notification_preferences (user_id) VALUES ($1) ON CONFLICT (user_id) DO NOTHING", [userId]);
    const result = await db.query(`SELECT ${preferencesSelect} FROM notification_preferences WHERE user_id = $1`, [userId]);
    return success(c, result.rows[0]);
  });
  routes.put("/notifications/preferences", async (c) => {
    const body = await readJson(c, preferencesSchema);
    const { db, identity } = await options.resolve(c);
    const userId = await resolveUserId(db, identity);
    const result = await db.query(`INSERT INTO notification_preferences (user_id, push_notifications_enabled, pregnancy_education_enabled, appointment_reminders_enabled, milestone_notifications_enabled, general_updates_enabled)
      VALUES ($1,$2,$3,$4,$5,$6) ON CONFLICT (user_id) DO UPDATE SET push_notifications_enabled=EXCLUDED.push_notifications_enabled, pregnancy_education_enabled=EXCLUDED.pregnancy_education_enabled, appointment_reminders_enabled=EXCLUDED.appointment_reminders_enabled, milestone_notifications_enabled=EXCLUDED.milestone_notifications_enabled, general_updates_enabled=EXCLUDED.general_updates_enabled, updated_at=NOW()
      RETURNING ${preferencesSelect}`, [userId, body.pushNotificationsEnabled, body.pregnancyEducationEnabled, body.appointmentRemindersEnabled, body.milestoneNotificationsEnabled, body.generalUpdatesEnabled]);
    return success(c, result.rows[0]);
  });
  routes.post("/notifications/test", async (c) => {
    await readJson(c, z.object({}).strict());
    if (!(await rateAllowed(`test:${c.get("identity").subject}`, c.env))) return failure(c, "RATE_LIMITED", "Please wait before sending another test notification.", 429);
    const { db, identity } = await options.resolve(c);
    const userId = await resolveUserId(db, identity);
    const preferences = await db.query<{ push_notifications_enabled: boolean; general_updates_enabled: boolean }>("SELECT push_notifications_enabled, general_updates_enabled FROM notification_preferences WHERE user_id=$1", [userId]);
    if (!preferences.rows[0]?.push_notifications_enabled || !preferences.rows[0]?.general_updates_enabled) return failure(c, "NOTIFICATIONS_DISABLED", "Enable push notifications and general updates before sending a test.", 409);
    const tokens = await db.query<{ token: string }>("SELECT token FROM device_tokens WHERE user_id=$1 AND is_active=TRUE", [userId]);
    if (!tokens.rows.length) return failure(c, "NO_REGISTERED_DEVICES", "Allow notifications on this device first.", 409);
    const sender = options.sender;
    if (!sender || !c.env.FCM_PROJECT_ID || !c.env.FCM_SERVICE_ACCOUNT_JSON) return failure(c, "FCM_NOT_CONFIGURED", "Push delivery is not configured on the server.", 503);
    const outcomes = await Promise.all(tokens.rows.map(async ({ token }) => {
      try { const outcome = await sender(c.env, token, { title: "MatCare notifications", body: "Your MatCare reminder is ready.", category: "general", type: "test", destination: "settings" }); if (outcome === "invalid") await db.query("UPDATE device_tokens SET is_active=FALSE, updated_at=NOW() WHERE token=$1 AND user_id=$2", [token, userId]); return outcome; }
      catch { return "failed" as const; }
    }));
    return outcomes.some((x) => x === "sent") ? success(c, { sent: true }) : failure(c, "DELIVERY_FAILED", "MatCare could not deliver a test notification. Please try again later.", 502);
  });
  return routes;
}

const tokenCache = new Map<string, { token: string; expiry: number }>();
const FCM_REQUEST_TIMEOUT_MS = 15_000;
const b64url = (data: Uint8Array) => btoa(String.fromCharCode(...data)).replace(/\+/g, "-").replace(/\//g, "_").replace(/=+$/, "");
const encodeText = (value: string) => b64url(new TextEncoder().encode(value));
function pemBytes(pem: string): Uint8Array<ArrayBuffer> {
  const decoded = Uint8Array.from(atob(pem.replace(/-----[^-]+-----/g, "").replace(/\s/g, "")), (c) => c.charCodeAt(0));
  const bytes = new Uint8Array(decoded.byteLength);
  bytes.set(decoded);
  return bytes;
}

async function fcmAccessToken(env: Bindings["Bindings"], fetcher: typeof fetch): Promise<string> {
  const project = env.FCM_PROJECT_ID;
  if (!project || !env.FCM_SERVICE_ACCOUNT_JSON) throw new Error("FCM unavailable");
  const cached = tokenCache.get(project);
  if (cached && cached.expiry > Date.now() + 60_000) return cached.token;
  const account = JSON.parse(env.FCM_SERVICE_ACCOUNT_JSON) as { client_email?: string; private_key?: string; token_uri?: string };
  if (!account.client_email || !account.private_key) throw new Error("FCM unavailable");
  const now = Math.floor(Date.now() / 1000);
  const unsigned = `${encodeText(JSON.stringify({ alg: "RS256", typ: "JWT" }))}.${encodeText(JSON.stringify({ iss: account.client_email, scope: "https://www.googleapis.com/auth/firebase.messaging", aud: account.token_uri ?? "https://oauth2.googleapis.com/token", iat: now, exp: now + 3600 }))}`;
  const key = await crypto.subtle.importKey("pkcs8", pemBytes(account.private_key), { name: "RSASSA-PKCS1-v1_5", hash: "SHA-256" }, false, ["sign"]);
  const signature = new Uint8Array(await crypto.subtle.sign("RSASSA-PKCS1-v1_5", key, new TextEncoder().encode(unsigned)));
  const response = await fetcher(account.token_uri ?? "https://oauth2.googleapis.com/token", { method: "POST", headers: { "Content-Type": "application/x-www-form-urlencoded" }, body: new URLSearchParams({ grant_type: "urn:ietf:params:oauth:grant-type:jwt-bearer", assertion: `${unsigned}.${b64url(signature)}` }), signal: AbortSignal.timeout(FCM_REQUEST_TIMEOUT_MS) });
  if (!response.ok) throw new Error("OAuth token request failed");
  const data = await response.json() as { access_token?: string; expires_in?: number };
  if (!data.access_token) throw new Error("OAuth token missing");
  tokenCache.set(project, { token: data.access_token, expiry: Date.now() + (data.expires_in ?? 3600) * 1000 });
  return data.access_token;
}

export async function sendFcm(env: Bindings["Bindings"], token: string, message: Parameters<PushSender>[2], fetcher: typeof fetch = fetch): Promise<"sent" | "invalid"> {
  if (!env.FCM_PROJECT_ID || !env.FCM_SERVICE_ACCOUNT_JSON) throw new Error("FCM is not configured");
  const url = `https://fcm.googleapis.com/v1/projects/${encodeURIComponent(env.FCM_PROJECT_ID)}/messages:send`;
  const payload = JSON.stringify({ message: { fid: token, notification: { title: message.title, body: message.body }, data: { category: message.category, type: message.type, destination: message.destination } } });
  let accessToken = await fcmAccessToken(env, fetcher);
  let response = await fetcher(url, { method: "POST", headers: { Authorization: `Bearer ${accessToken}`, "Content-Type": "application/json" }, body: payload, signal: AbortSignal.timeout(FCM_REQUEST_TIMEOUT_MS) });
  if (response.status === 401) {
    tokenCache.delete(env.FCM_PROJECT_ID);
    accessToken = await fcmAccessToken(env, fetcher);
    response = await fetcher(url, { method: "POST", headers: { Authorization: `Bearer ${accessToken}`, "Content-Type": "application/json" }, body: payload, signal: AbortSignal.timeout(FCM_REQUEST_TIMEOUT_MS) });
  }
  if (response.ok) return "sent";
  let code = "";
  try { const data = await response.json() as { error?: { details?: Array<{ errorCode?: string }> } }; code = data.error?.details?.map((detail) => detail.errorCode ?? "").join(",") ?? ""; } catch { /* response body is not trusted */ }
  if (["UNREGISTERED", "FID_NOT_FOUND", "FIDNOTFOUND", "INVALID_ARGUMENT"].some((invalid) => code.toUpperCase().includes(invalid))) return "invalid";
  throw new Error(`FCM request failed (${response.status})`);
}

/** Sends one generic, idempotent reminder per eligible appointment and user. */
export async function sendScheduledAppointmentReminders(db: Database, env: Bindings["Bindings"], sender: PushSender = sendFcm): Promise<void> {
  const due = await db.query<{ appointment_id: string; user_id: string; token: string }>(
    `SELECT a.id AS appointment_id, a.user_id, d.token FROM appointments a
     JOIN notification_preferences p ON p.user_id=a.user_id AND p.push_notifications_enabled AND p.appointment_reminders_enabled
     JOIN device_tokens d ON d.user_id=a.user_id AND d.is_active
     WHERE a.status='scheduled' AND a.appointment_date=CURRENT_DATE+1
     ORDER BY a.user_id, a.id`,
  );
  const groups = new Map<string, { userId: string; tokens: string[] }>();
  for (const item of due.rows) {
    const key = `${item.appointment_id}:${item.user_id}`;
    const group = groups.get(key) ?? { userId: item.user_id, tokens: [] };
    group.tokens.push(item.token);
    groups.set(key, group);
  }
  for (const [key, group] of groups) {
    const claim = await db.query<{ id: string }>(`INSERT INTO notification_deliveries (user_id, dedupe_key, category, status) VALUES ($1,$2,'appointments','pending')
      ON CONFLICT (dedupe_key) DO UPDATE SET status='pending', attempts=notification_deliveries.attempts+1, updated_at=NOW()
      WHERE notification_deliveries.status='failed' RETURNING id`, [group.userId, `appointment:${key}:day-before`]);
    if (!claim.rows[0]) continue;
    let anySent = false;
    for (const token of group.tokens) {
      try {
        const outcome = await sender(env, token, { title: "MatCare reminder", body: "Your MatCare reminder is ready.", category: "appointments", type: "appointment_reminder", destination: "appointments" });
        if (outcome === "sent") anySent = true;
        else await db.query("UPDATE device_tokens SET is_active=FALSE, updated_at=NOW() WHERE token=$1 AND user_id=$2", [token, group.userId]);
      } catch { /* Continue other devices; delivery row records aggregate outcome only. */ }
    }
    await db.query("UPDATE notification_deliveries SET status=$1, updated_at=NOW() WHERE id=$2", [anySent ? "sent" : "failed", claim.rows[0].id]);
  }
}

/** Sends one weekly educational or milestone push update per eligible user. */
export async function sendScheduledEducationAndMilestoneNotifications(
  db: Database,
  env: Bindings["Bindings"],
  sender: PushSender = sendFcm,
): Promise<void> {
  const activeProfiles = await db.query<{
    pregnancy_id: string;
    user_id: string;
    token: string;
    pregnancy_start_date: string | null;
    estimated_due_date: string | null;
  }>(
    `SELECT pp.id AS pregnancy_id, pp.user_id, d.token,
            pp.pregnancy_start_date, pp.estimated_due_date
     FROM pregnancy_profiles pp
     JOIN notification_preferences p ON p.user_id = pp.user_id
          AND p.push_notifications_enabled
          AND (p.pregnancy_education_enabled OR p.milestone_notifications_enabled)
     JOIN device_tokens d ON d.user_id = pp.user_id AND d.is_active
     WHERE pp.pregnancy_status = 'active'
     ORDER BY pp.user_id, pp.id`,
  );

  const userTokens = new Map<string, {
    userId: string;
    tokens: string[];
    startDate: string | null;
    dueDate: string | null;
  }>();

  for (const row of activeProfiles.rows) {
    const existing = userTokens.get(row.user_id) ?? {
      userId: row.user_id,
      tokens: [],
      startDate: row.pregnancy_start_date,
      dueDate: row.estimated_due_date,
    };
    if (!existing.tokens.includes(row.token)) {
      existing.tokens.push(row.token);
    }
    userTokens.set(row.user_id, existing);
  }

  const nowMs = Date.now();
  for (const group of userTokens.values()) {
    let week: number | null = null;
    if (group.startDate) {
      const days = Math.floor((nowMs - new Date(group.startDate).getTime()) / (24 * 3600 * 1000));
      week = Math.floor(days / 7) + 1;
    } else if (group.dueDate) {
      const daysRemaining = Math.floor((new Date(group.dueDate).getTime() - nowMs) / (24 * 3600 * 1000));
      week = 40 - Math.floor(daysRemaining / 7);
    }

    if (!week || week < 1 || week > 45) continue;

    const dedupeKey = `education:${group.userId}:week-${week}`;
    const claim = await db.query<{ id: string }>(
      `INSERT INTO notification_deliveries (user_id, dedupe_key, category, status)
       VALUES ($1, $2, 'pregnancy_education', 'pending')
       ON CONFLICT (dedupe_key) DO UPDATE SET status='pending', attempts=notification_deliveries.attempts+1, updated_at=NOW()
       WHERE notification_deliveries.status='failed' RETURNING id`,
      [group.userId, dedupeKey],
    );
    if (!claim.rows[0]) continue;

    const tip = await db.query<{ title: string }>(
      "SELECT title FROM pregnancy_education WHERE pregnancy_week = $1 ORDER BY id LIMIT 1",
      [week],
    );
    const title = tip.rows[0]?.title ?? `Week ${week} updates`;

    let anySent = false;
    for (const token of group.tokens) {
      try {
        const outcome = await sender(env, token, {
          title: `Week ${week} Milestone`,
          body: title,
          category: "pregnancy_education",
          type: "milestone_update",
          destination: "journey",
        });
        if (outcome === "sent") anySent = true;
        else await db.query("UPDATE device_tokens SET is_active=FALSE, updated_at=NOW() WHERE token=$1 AND user_id=$2", [token, group.userId]);
      } catch {
        // Continue other devices
      }
    }
    await db.query("UPDATE notification_deliveries SET status=$1, updated_at=NOW() WHERE id=$2", [anySent ? "sent" : "failed", claim.rows[0].id]);
  }
}

