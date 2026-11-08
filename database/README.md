# MatCare database

These ordered PostgreSQL migrations define the Neon database used by the future server API. They are deliberately independent of Flutter: the app must call a backend, never Neon directly.

## Neon setup

1. Create a Neon project and copy its pooled PostgreSQL connection string.
2. Copy `.env.example` to a server-only `.env` file and set `DATABASE_URL`. Do not put this value in a Flutter build, repository, or client-side configuration.
3. Apply migrations in numeric order from a machine or CI job that has `psql` and the server-only connection string:

```powershell
psql $env:DATABASE_URL -f database/migrations/001_create_users.sql
psql $env:DATABASE_URL -f database/migrations/002_create_pregnancy_profiles.sql
psql $env:DATABASE_URL -f database/migrations/003_create_appointments.sql
psql $env:DATABASE_URL -f database/migrations/004_create_pregnancy_education.sql
psql $env:DATABASE_URL -f database/migrations/005_create_health_records.sql
psql $env:DATABASE_URL -f database/migrations/006_create_subscriptions.sql
psql $env:DATABASE_URL -f database/migrations/007_create_realtime_smoke_events.sql
psql $env:DATABASE_URL -f database/migrations/008_extend_health_records_for_private_files.sql
psql $env:DATABASE_URL -f database/migrations/009_create_healthcare_facilities.sql
psql $env:DATABASE_URL -f database/migrations/010_create_notifications.sql
psql $env:DATABASE_URL -f database/migrations/011_create_maternal_health_tracking.sql
```

4. For development only, run `psql $env:DATABASE_URL -f database/seeds/development_seed.sql`.
5. Verify with `SELECT tablename FROM pg_tables WHERE schemaname = 'public';`.

## Security model

- **Database authentication** proves that a Worker, migration job, or administrator can connect to PostgreSQL.
- **Application authentication** proves who the user is. Phase 3 will validate identity provider sessions in Cloudflare Workers and map identity provider's subject to `users.external_auth_id`.
- **Authorization** decides whether that authenticated user may access a row. The Worker must scope every query to the authenticated `user_id`; Flutter cannot be trusted to do this.
- **Database permissions** limit which server roles can read or write database objects. Use a migration role separately from the least-privilege Worker role in production.

Foreign keys, check constraints, indexes and timestamp triggers protect data integrity. Health records contain metadata and a private R2 `storage_key`; no document bytes are stored in PostgreSQL. See [Phase 6](../docs/PHASE_6_PROGRESS.md) for the private upload API and R2 setup.

## Phase 3 API contract

Cloudflare Workers will authenticate the user and expose: `GET /api/profile`, `GET /api/pregnancy`, `GET /api/appointments`, `POST /api/appointments`, `PUT /api/appointments/:id`, and `DELETE /api/appointments/:id`. The Worker owns `DATABASE_URL`; it is never returned to Flutter.

## Deployed Neon Function API

The current API is deployed at `https://br-red-cell-be60y2sf-matcareapi.compute.c-9.us-east-2.aws.neon.tech/`. `GET /health` checks the function and database. Protected routes include `GET /api/profile`, `GET /api/pregnancy`, appointment list/create/update/cancel routes, `GET /api/appointments/live-query`, and `GET /api/education/:week`. The live-query route returns a short-lived sealed Realtime query scoped to the authenticated user's appointments; clients must use `@neon/realtime/client` with that capability, never the server secret.

Protected routes return `503 identity_provider_not_configured` until an identity provider is configured. The Flutter prototype currently has no verifiable user token. Before enabling data routes, configure identity provider `AUTH_ISSUER_URL` and `AUTH_JWKS_URL` as Neon Function environment values and use a identity provider JWT template that provides an `email` claim. Never put a server secret or database URL in Flutter.
