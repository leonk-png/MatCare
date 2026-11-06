import { Hono, type Context } from "hono";
import { cors } from "hono/cors";
import { createDatabase } from "./config/database.js";
import { authentication, type TokenVerifier } from "./middleware/auth.js";
import { createPrivateRoutes } from "./services/private-api.js";
import { createHealthRecordRoutes } from "./services/health-records-api.js";
import { createHealthcareRoutes } from "./services/healthcare-api.js";
import { createAiRoutes } from "./services/ai-api.js";
import { createNotificationRoutes, sendFcm, type PushSender } from "./services/notifications-api.js";
import type { StorageService } from "./services/storage.js";
import type { Database, Variables } from "./types/context.js";
import { failure, HttpError, success } from "./utils/responses.js";

type Bindings = { Bindings: Env; Variables: Variables };
type RequestContext = Context<Bindings>;
export type AppOptions = { databaseFactory?: (connectionString: string) => Database; verifyToken?: TokenVerifier; storageFactory?: (env: Env) => StorageService; fetcher?: typeof fetch; cache?: Cache; aiRateLimiter?: (key: string, env: Env) => Promise<boolean>; notificationSender?: PushSender; notificationRateLimiter?: (key: string, env: Env) => Promise<boolean> };

export function createApp(options: AppOptions = {}) {
  const app = new Hono<Bindings>();
  const allowedOrigins = (env: Env) => new Set((env.CORS_ORIGINS ?? "").split(",").map((origin) => origin.trim()).filter(Boolean));
  const isAllowedOrigin = (origin: string, env: Env) => {
    if (allowedOrigins(env).has(origin)) return true;
    if ((env.APP_ENV ?? "development") !== "production") {
      try {
        const hostname = new URL(origin).hostname;
        return hostname === "localhost" || hostname === "127.0.0.1";
      } catch {
        return false;
      }
    }
    return false;
  };
  app.use("/api/*", cors({ origin: (origin, c) => !origin || isAllowedOrigin(origin, c.env) ? origin || "" : "", allowMethods: ["GET", "POST", "PUT", "DELETE", "OPTIONS"], allowHeaders: ["Authorization", "Content-Type"], maxAge: 600 }));

  app.get("/api/health", (c) => success(c, { status: "ok", environment: c.env.APP_ENV ?? "development", version: c.env.API_VERSION ?? "1" }));

  // Facility discovery is public and carries only a coarse map center, never a user identity.
  app.route("/api", createHealthcareRoutes(options));

  const auth = authentication(options.verifyToken);
  app.use("/api/*", auth);
  const privateRoutes = createPrivateRoutes(async (c) => {
    const connectionString = c.env.DATABASE_URL;
    if (!connectionString) throw new HttpError(503, "DATABASE_NOT_CONFIGURED", "The database service is not configured.");
    return {
      db: (options.databaseFactory ?? createDatabase)(connectionString),
      identity: c.get("identity"),
    };
  });
  app.route("/api", privateRoutes);
  app.route("/api", createAiRoutes(options));
  const resolveRecordContext = async (c: RequestContext) => {
    if (!c.env.DATABASE_URL) throw new HttpError(503, "DATABASE_NOT_CONFIGURED", "The database service is not configured.");
    return {
      db: (options.databaseFactory ?? createDatabase)(c.env.DATABASE_URL),
      identity: c.get("identity"),
    };
  };
  const storageFactory = options.storageFactory
    ? (c: RequestContext) => options.storageFactory!(c.env)
    : undefined;
  app.route("/api", createHealthRecordRoutes(resolveRecordContext, storageFactory));
  app.route("/api", createNotificationRoutes({
    resolve: async (c) => {
      if (!c.env.DATABASE_URL) throw new HttpError(503, "DATABASE_NOT_CONFIGURED", "The database service is not configured.");
      return { db: (options.databaseFactory ?? createDatabase)(c.env.DATABASE_URL), identity: c.get("identity") };
    },
    sender: options.notificationSender ?? ((env, token, message) => sendFcm(env, token, message, options.fetcher ?? fetch)),
    rateLimiter: options.notificationRateLimiter,
  }));

  app.notFound((c) => failure(c, "NOT_FOUND", "The requested endpoint was not found.", 404));
  app.onError((error, c) => {
    if (error instanceof HttpError) return failure(c, error.code, error.message, error.status);
    console.error(JSON.stringify({ event: "request_failed", requestId: c.req.header("cf-ray") ?? "local", path: new URL(c.req.url).pathname, errorType: error instanceof Error ? error.name : "unknown" }));
    return failure(c, "INTERNAL_ERROR", "The request could not be completed.", 500);
  });
  return app;
}

export const app = createApp();
