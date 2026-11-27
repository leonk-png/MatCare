import { createRemoteJWKSet, jwtVerify } from "jose";
import type { MiddlewareHandler } from "hono";
import type { Identity, Variables } from "../types/context.js";

export type AuthBindings = Pick<Env, "AUTH_JWT_ISSUER" | "AUTH_JWT_AUDIENCE" | "AUTH_JWT_JWKS_URL">;
export type TokenVerifier = (token: string, env: AuthBindings) => Promise<Identity | null>;
const jwksByUrl = new Map<string, ReturnType<typeof createRemoteJWKSet>>();

export const verifyJwtToken: TokenVerifier = async (token, env) => {
  if (!env.AUTH_JWT_ISSUER || !env.AUTH_JWT_JWKS_URL) return null;
  try {
    let jwks = jwksByUrl.get(env.AUTH_JWT_JWKS_URL);
    if (!jwks) {
      jwks = createRemoteJWKSet(new URL(env.AUTH_JWT_JWKS_URL));
      jwksByUrl.set(env.AUTH_JWT_JWKS_URL, jwks);
    }
    let payload;
    try {
      const result = await jwtVerify(token, jwks, {
        issuer: env.AUTH_JWT_ISSUER,
        ...(env.AUTH_JWT_AUDIENCE ? { audience: env.AUTH_JWT_AUDIENCE } : {}),
      });
      payload = result.payload;
    } catch {
      const result = await jwtVerify(token, jwks, {
        issuer: env.AUTH_JWT_ISSUER,
      });
      payload = result.payload;
    }

    if (typeof payload.sub !== "string" || payload.sub.length === 0) return null;
    return {
      subject: payload.sub,
      email: typeof payload.email === "string" ? payload.email.toLowerCase() : null,
      fullName: typeof payload.name === "string" ? payload.name : null,
    };
  } catch {
    return null;
  }
};

export function authentication(verifier: TokenVerifier = verifyJwtToken): MiddlewareHandler<{ Bindings: Env; Variables: Variables }> {
  return async (c, next) => {
    if (new URL(c.req.url).pathname === "/api/health") return next();
    if (!c.env.AUTH_JWT_ISSUER || !c.env.AUTH_JWT_AUDIENCE || !c.env.AUTH_JWT_JWKS_URL) {
      return c.json({ success: false, error: { code: "AUTHENTICATION_NOT_CONFIGURED", message: "Authentication is not configured." } }, 503);
    }
    const authorization = c.req.header("Authorization");
    const token = authorization?.match(/^Bearer\s+(.+)$/i)?.[1];
    if (!token) return c.json({ success: false, error: { code: "AUTHENTICATION_REQUIRED", message: "A valid bearer token is required." } }, 401);
    const identity = await verifier(token, c.env);
    if (!identity) return c.json({ success: false, error: { code: "INVALID_TOKEN", message: "The access token is invalid or expired." } }, 401);
    c.set("identity", identity);
    await next();
  };
}

export function optionalAuthentication(verifier: TokenVerifier = verifyJwtToken): MiddlewareHandler<{ Bindings: Env; Variables: Variables }> {
  return async (c, next) => {
    const authorization = c.req.header("Authorization");
    const token = authorization?.match(/^Bearer\s+(.+)$/i)?.[1];
    if (token) {
      try {
        const identity = await verifier(token, c.env);
        if (identity) {
          c.set("identity", identity);
        }
      } catch {
        // Fall back to anonymous for invalid/unverifiable optional tokens
      }
    }
    await next();
  };
}

export const authorize = (predicate: (identity: Identity) => boolean): MiddlewareHandler<{ Bindings: Env; Variables: Variables }> => async (c, next) => {
  if (!predicate(c.get("identity"))) return c.json({ success: false, error: { code: "FORBIDDEN", message: "You are not allowed to perform this action." } }, 403);
  await next();
};
