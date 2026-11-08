# MatCare Cloudflare Worker API

This folder contains the Cloudflare Worker API. It runs on Cloudflare Workers, uses Hono
for routing, and connects to the existing Neon PostgreSQL schema with Neon’s
serverless driver. The current Neon Function under the repository root remains
separate and unchanged.

## Requirements

- Node.js 20 or later and npm
- A Neon database with `database/migrations/001` through `006` applied
- Separate private R2 buckets for development and production
- A Cloudflare account for deployment (not needed for local tests)

## Install and run locally

From this directory:

```sh
npm install
Copy-Item .dev.vars.example .dev.vars
# Edit .dev.vars and set DATABASE_URL to your Neon pooled connection string.
npm run dev
```

The Worker listens at `http://localhost:8787`. Check the public endpoint:

```sh
curl http://localhost:8787/api/health
```

The first local run uses the placeholder URL in `.dev.vars.example`; health
checks do not use it. Replace the placeholder with a Neon pooled connection
string before testing any authenticated, database-backed endpoint.

It returns `success`, `data.status`, `data.environment`, and `data.version`. It
does not query the database. Protected routes return HTTP 503 until both identity provider
JWT public settings (`AUTH_JWT_ISSUER` and `AUTH_JWT_JWKS_URL`) are configured
in `wrangler.jsonc` under `vars`. For local identity provider development, use a dedicated
local Wrangler environment or local variables; never add credentials to source.

## Routes

All responses use `{ success, data, message }` for success and
`{ success: false, error: { code, message } }` for errors.

| Method | Route | Access | Notes |
|---|---|---|---|
| GET | `/api/health` | Public | API status, environment, version |
| GET, POST, PUT | `/api/profile` | Authenticated | Identity comes from the verified JWT; clients can update only `fullName` |
| GET, POST | `/api/pregnancy` | Authenticated | List/create the caller’s pregnancy profiles |
| GET, PUT | `/api/pregnancy/:id` | Authenticated | Owner scoped |
| GET, POST | `/api/appointments` | Authenticated | Optional `period=upcoming\|history\|all` filter |
| GET, PUT, DELETE | `/api/appointments/:id` | Authenticated | DELETE marks the appointment cancelled |
| GET | `/api/education?week=20` | Authenticated | Week is optional; ranges from 1 to 45 |
| GET | `/api/education/:week` | Authenticated | Empty weeks return an empty array |
| POST | `/api/health-records/upload` | Authenticated | Multipart file upload (15 MB maximum; PDF/JPEG/PNG/WebP) |
| GET | `/api/health-records` | Authenticated | Owner-only metadata list; `page`, `pageSize`, and `category` filters |
| GET | `/api/health-records/:id` | Authenticated | Owner-only metadata |
| GET | `/api/health-records/:id/download` | Authenticated | Streams the private file after ownership verification |
| DELETE | `/api/health-records/:id` | Authenticated | Soft-hides metadata, then permanently deletes the R2 object |
| POST | `/api/ai/chat` | Authenticated | Educational Gemini response; bounded input/context and per-user rate limit |
| GET, PUT | `/api/health/profile-details` | Authenticated | Blood type, height, allergies, pre-existing conditions, emergency contacts |
| GET | `/api/health/vitals` | Authenticated | Recent summary of BP, weight, mood, symptoms, and kicks |
| GET, POST | `/api/health/blood-pressure` | Authenticated | Owner-scoped blood pressure log entries |
| GET, POST | `/api/health/weight` | Authenticated | Owner-scoped maternal weight logs |
| GET, POST | `/api/health/mood` | Authenticated | Owner-scoped mood entries |
| GET, POST | `/api/health/symptoms` | Authenticated | Owner-scoped symptom logs |
| GET, POST | `/api/health/kicks` | Authenticated | Owner-scoped kick counter logs |
| GET, POST | `/api/health/contractions` | Authenticated | Owner-scoped contraction timer logs |
| GET | `/api/subscription` | Authenticated | Current active/trialing user subscription status |
| POST | `/api/subscription/checkout` | Authenticated | Initiate subscription checkout session |
| POST | `/api/subscription/cancel` | Authenticated | Cancel active user subscription |
| POST | `/api/subscription/webhook` | Public | Provider webhook ingestion for subscription status |


POST/PUT bodies are JSON. Appointment dates and pregnancy dates use
`YYYY-MM-DD`; time uses `HH:mm:ss`. JSON bodies are limited to 64 KB. SQL uses
positional parameters, user-owned queries include the authenticated database
user id, and appointment pregnancy references are checked for ownership.

## Environment and secrets

`DATABASE_URL` is a Worker secret. Locally, set it in ignored `.dev.vars`; in
Cloudflare, set it with:

```sh
npx wrangler secret put DATABASE_URL
```

For the production environment, add the database secret to its separately
named Worker with `npx wrangler secret put DATABASE_URL --env production`.

`APP_ENV`, `API_VERSION`, `CORS_ORIGINS`, and the identity provider issuer/JWKS URLs are
non-secret Worker variables in `wrangler.jsonc`. Restrict `CORS_ORIGINS` to the
web clients you actually host. Native Flutter requests do not rely on CORS.
The identity provider secret key is not used for verifying JWTs and is deliberately not a
required Phase 3 binding. If a later server-side identity provider API integration needs it,
store it as a Worker secret, never as a variable or Flutter define.

Gemini uses a `GEMINI_API_KEY` Worker secret and a non-secret `GEMINI_MODEL`
variable. Set the local key in ignored `backend/.dev.vars` and set the
production key with `npx wrangler secret put GEMINI_API_KEY --env production`.
Do not add this key to Flutter or `wrangler.jsonc`. Gemini quotas depend on the
model and AI Studio project; see [Phase 5 setup and limits](../docs/PHASE_5_PROGRESS.md).

The R2 binding is `MATCARE_FILES`. `wrangler dev` uses local R2 emulation and
does not write to the real bucket unless remote bindings are explicitly
enabled. The `production` environment uses a separate
`matcare-files-production` bucket. Follow [Phase 6 setup](../docs/PHASE_6_PROGRESS.md)
before creating or deploying either resource. Keep both buckets private; do not
configure an R2 custom domain or public bucket access.

For authenticated calls, Phase 4 must provide identity provider’s issuer and JWKS URL and
configure a identity provider JWT template named `matcare-api` with an email claim. The
Worker verifies signature, issuer, expiry, and token subject. The database
identity always comes from that verified subject; request bodies cannot select
a user id. Until configuration is present, protected routes fail closed.

## Checks and deployment

```sh
npm run typecheck
npm run test
npm run lint
npm run dev
```

To deploy, set the Cloudflare account with `npx wrangler login`, configure the
production Worker variables and `DATABASE_URL` secret, then run:

```sh
npm run deploy
```

`wrangler.jsonc` enables Worker logs and sampled traces. No production secret,
database migration, or deployment is performed by these setup instructions.

## Current limitations

- Phase 4 must configure identity provider’s JWT template and production issuer/JWKS URLs.
- Flutter API repositories are available but existing screens still use local
  repositories by default. Supply `MATCARE_API_BASE_URL` to Flutter and pass a
  valid identity provider session token before opting into the Worker repositories.
- The Phase 2 schema has no fields for maternal measurements, allergies,
  medications, or health conditions. These remain local and are not sent here.
- The schema has no separate appointment provider/facility fields; the API maps
  the app’s provider to `appointment_type` and facility to `location`.
- Email must be present in the identity provider JWT on first profile creation because the
  existing `users.email` column is required. This can be revisited in Phase 4.
- No remote account, Neon, identity provider or Cloudflare resource was changed.
