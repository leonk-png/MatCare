# MatCare database

These ordered PostgreSQL migrations define MatCare's Neon database. The Flutter
app must call the Cloudflare Worker in `backend/`; never connect from a mobile
client directly to PostgreSQL or expose its connection string.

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
psql $env:DATABASE_URL -f database/migrations/012_create_healthcare_listing_reports.sql
psql $env:DATABASE_URL -f database/migrations/013_create_partner_links.sql
psql $env:DATABASE_URL -f database/migrations/014_add_onboarding_completion.sql
psql $env:DATABASE_URL -f database/migrations/015_create_health_summary_shares.sql
psql $env:DATABASE_URL -f database/migrations/016_create_doctor_contacts.sql
```

4. For development only, run `psql $env:DATABASE_URL -f database/seeds/development_seed.sql`.
5. Verify with `SELECT tablename FROM pg_tables WHERE schemaname = 'public';`.

## Security model

- **Database authentication** proves that a Worker, migration job, or administrator can connect to PostgreSQL.
- **Application authentication** proves who the user is. Phase 3 will validate identity provider sessions in Cloudflare Workers and map identity provider's subject to `users.external_auth_id`.
- **Authorization** decides whether that authenticated user may access a row. The Worker must scope every query to the authenticated `user_id`; Flutter cannot be trusted to do this.
- **Database permissions** limit which server roles can read or write database objects. Use a migration role separately from the least-privilege Worker role in production.

Foreign keys, check constraints, indexes and timestamp triggers protect data integrity. Health records contain metadata and a private R2 `storage_key`; no document bytes are stored in PostgreSQL. See [Phase 6](../docs/PHASE_6_PROGRESS.md) for the private upload API and R2 setup.

## Current API

The current API is the Cloudflare Worker in [`backend/`](../backend/README.md).
It resolves authenticated identities from verified bearer tokens and scopes
personal-data queries to the resulting database user. Public care discovery and
listing reports are documented in [`CARE_LOCATOR.md`](../docs/CARE_LOCATOR.md).
The root Neon CLI configuration is not the mobile API. No production migration
or deployment is performed by this repository's setup instructions.
