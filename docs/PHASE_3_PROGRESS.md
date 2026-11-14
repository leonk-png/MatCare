# Phase 3: Cloudflare Workers API foundation

> Historical implementation log. The current Worker routes, setup, and limits
> are documented in [`backend/README.md`](../backend/README.md); use that guide
> over this phase-by-phase development history.

## Architecture

```text
Flutter API client -> Cloudflare Worker (Hono) -> Neon PostgreSQL
```

The Worker lives in `backend/` with its own package and Wrangler config. It uses
`@neondatabase/serverless` over HTTP with parameterized queries. Each request
creates a lightweight SQL function; the Worker does not retain a database
connection or credentials in process state.

## Endpoints

- Public `GET /api/health` returns status, environment, and API version without
  checking or disclosing the database configuration.
- Authenticated `GET|POST|PUT /api/profile` exposes only identity profile fields
  available in the existing `users` schema.
- Authenticated `GET|POST /api/pregnancy` and `GET|PUT /api/pregnancy/:id` provide
  owner-scoped pregnancy profile access and validate chronology.
- Authenticated `GET|POST /api/appointments`, `GET|PUT|DELETE
  /api/appointments/:id` provide owner-scoped CRUD; DELETE sets status to
  `cancelled`. `period=upcoming|history|all` filters list results.
- Authenticated `GET /api/education` and `GET /api/education/:week` return
  read-only editorial data for weeks 1–45.

Responses use a success envelope with `data` and `message`, or an error envelope
with stable `code` and safe `message` values.

## Database and schema

Queries target the Phase 2 `users`, `pregnancy_profiles`, `appointments`, and
`pregnancy_education` tables from migrations 001–004. They use bound parameters,
explicit selected columns, and user id predicates for private rows. A selected
pregnancy profile is checked against the same user before it can be attached to
an appointment. No schema migration was needed.

The existing schema requires `users.email`; therefore, first profile
provisioning expects an email claim in the verified identity provider JWT. The schema does
not represent several local maternal profile fields or separate provider and
facility appointment fields. These gaps are documented rather than silently
discarding health data.

## Authentication and security

The Worker includes Neon Auth JWT verification using issuer and audience validation
with remote JWKS verification. `AUTH_JWT_ISSUER`, `AUTH_JWT_AUDIENCE`, and
`AUTH_JWT_JWKS_URL` are non-secret settings. If any is missing, private
routes return 503; missing/invalid bearer tokens return 401. No fake production
identity is accepted. Authorization helpers and a consistent identity context
are provided for later role policies.

`DATABASE_URL` is a required secret binding, `.dev.vars` is ignored, and
`.dev.vars.example` contains placeholders only. The identity provider secret key is not
needed to verify session tokens and is not required by this phase. CORS uses an
allowlist, JSON request bodies are capped at 64 KB, SQL errors do not reach
clients, logs omit tokens, database URLs, email addresses, and health data, and
observability logs/traces are enabled with trace sampling.

## Flutter integration

`WorkerApiClient` provides JSON envelopes, bearer-token injection, API errors,
and environment-defined base URLs. Tokens come from the configured Neon Auth session.
The Worker issuer and audience must match the Neon Auth base URL, including `/neondb/auth`;
JWKS is served below that URL. Worker-backed profile, pregnancy, appointment,
and education repository implementations are available alongside the existing
local repositories. Existing screens continue using local storage until
deliberately switched; this avoids sending clinical data unsupported by the
current schema.

Run Flutter with `--dart-define=MATCARE_API_BASE_URL=https://your-worker-host`
and a valid Neon Auth session. Never pass private
credentials as Dart defines.

## Testing and status

Backend tests executed with Vitest in the Cloudflare Workers runtime cover the
public health endpoint, missing/unconfigured and invalid authentication, a
denied authorization policy, malformed input and date validation, pregnancy
CRUD/user scoping, appointment CRUD/user scoping, education validation, and
sanitized error handling. The final run results appear below.

Validation completed:

- `npm install` — completed in `backend/`.
- `npm run typecheck` — passed.
- `npm run test` — passed, 8 tests.
- `npm run lint` — passed.
- `npm run dev` — started locally; `/api/health` returned HTTP 200 and
  `/api/profile` returned HTTP 503 because identity provider settings were intentionally
  absent.
- `flutter pub get --offline` — passed.
- `flutter analyze lib/services/worker_api_client.dart lib/repositories/matcare_repositories.dart` — passed.
- No deployment or remote database writes were performed.

## Files created or changed

- `backend/`: Worker config, TypeScript application, auth middleware, schemas,
  database adapter, private routes, tests, lint/typecheck setup, and beginner
  setup guide.
- `lib/services/worker_api_client.dart` and
  `lib/repositories/matcare_repositories.dart`: opt-in Flutter API boundary and
  API-backed repository implementations.
- `pubspec.yaml` and `pubspec.lock`: HTTP client dependency.
- `README.md`, `.gitignore`, and this progress report.

## Remaining work and Phase 4

1. Configure production Neon Auth issuer, audience, and JWKS settings, then verify the
   claims of a real staging token before enabling protected routes.
2. Configure the production Worker `DATABASE_URL` secret and allowlisted web
   origins, then deploy through Wrangler.
3. Pass the Worker URL to Flutter and opt screens into Worker-backed
   repositories where schema mappings are appropriate.
4. Add schema and API fields for any clinical data intended for server sync,
   with explicit consent and retention rules.
5. Confirm database region and consider Worker placement near Neon before
   production traffic; no location was inferred from a connection string.
6. Add production integration checks against a non-production Neon branch and
   verify deployed identity provider claims and per-user data isolation.
