# Phase 2: Neon PostgreSQL foundation

> Historical implementation snapshot. Phase 3 replaced the original Neon Function
> integration plan with the Cloudflare Worker described in the current README and
> `backend/README.md`; use those documents for current authentication and API setup.

## Implemented

- Six reproducible PostgreSQL migrations for users, pregnancy profiles, appointments, weekly education, health-record metadata and subscription metadata.
- Foreign keys, data validation, indexes, update timestamps and a derived pregnancy-week view.
- Development-only education seed data and an SQL tutorial.
- Repository interfaces and memory implementations in Flutter for the future Worker API boundary.
- Deployed Neon Function API at `https://br-red-cell-be60y2sf-matcareapi.compute.c-9.us-east-2.aws.neon.tech/` with profile, pregnancy, appointment, education, and health routes.
- Production schema migrations applied and tracked in `schema_migrations`.
- `.env.example`, Neon setup instructions, security guidance and Phase 3 endpoint plan.

## Architecture

`Flutter app -> Cloudflare Worker API (Phase 3) -> Neon PostgreSQL`.

Flutter continues using its existing `SharedPreferences` local storage in Phase 2. It has no database URL and does not open PostgreSQL connections. identity provider authentication belongs at the Worker boundary; `users.external_auth_id` stores its compatible external identifier.

## Tables

| Table | Purpose |
|---|---|
| users | Application identity mapped to identity provider |
| pregnancy_profiles | Historical and active pregnancy timelines |
| appointments | Scheduled, completed and cancelled care visits |
| pregnancy_education | Week-specific editorial content |
| health_records | R2 document metadata only |
| subscriptions | Future provider subscription metadata |

## Validation

The six migrations were applied to the linked Neon production branch using its direct/unpooled connection and are tracked in `schema_migrations`. `npm run build` passes. The deployed `/health` route returned `{"status":"ok"}`; unauthenticated `/api/profile` returned HTTP 503 with `identity_provider_not_configured`, as intended. Flutter UI and local storage remain unchanged.

Protected API routes require a real identity provider. The current Flutter sign-in is local demo behavior and issues no verifiable token. Configure identity provider's issuer, JWKS URL, and a JWT template that includes `email`, provide those variables to the Neon Function, and wire the Flutter repository to attach the session token before enabling user-data API calls.

## Phase 3

Connect the Flutter auth flow to identity provider (or another selected identity provider), configure its issuer and JWKS URL in the Neon Function, and update the login UI to provide verified session JWTs. Then wire `matcare_repositories.dart` to the API. Review the need for Cloudflare Workers; the deployed Neon Function already provides the initial API layer. Add record metadata endpoints and upload files to object storage when that feature is enabled.
