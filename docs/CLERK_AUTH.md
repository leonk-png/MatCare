# Clerk authentication and account lifecycle

MatCare uses Clerk for Flutter Web, Android, and iOS authentication. The native
bridge uses Clerk's Frontend API for email/password flows and stores session
material in Android Keystore or Apple Keychain. The Worker verifies Clerk JWTs
before accessing private MatCare data. Neon remains the database provider.

Native email/password flows are implemented, but Android/iOS sign-in, session
refresh, email verification, recovery, and deletion still need physical-device
verification against the production Clerk instance. Social sign-in is disabled
in release builds by default; native OAuth callback handling must be verified
before enabling Google or Apple.

## Flutter configuration

Development builds may use a Clerk development publishable key in the ignored
`.env.local` file. `scripts/run_flutter.ps1` forwards only public client values.
Never place `CLERK_SECRET_KEY` in Flutter, a `--dart-define`, or a web asset.

Release builds require a live key in the GitHub Actions secret
`CLERK_PUBLISHABLE_KEY`. Account creation and deletion are controlled by the
GitHub Actions variables `MATCARE_ACCOUNT_CREATION_ENABLED` and
`MATCARE_ACCOUNT_DELETION_ENABLED`; Google and Apple are controlled by
`MATCARE_AUTH_GOOGLE_ENABLED` and `MATCARE_AUTH_APPLE_ENABLED`. All four default
to false in release workflows. Keep deletion off until the end-to-end deletion
flow has been verified with a production-like account and subscription state.

In the Clerk Dashboard, enable only the authentication methods that have been
verified. Configure email verification and password reset delivery. For web
OAuth, allow the production application URL and callback URL. Native OAuth is
not ready to enable until Android/iOS redirect URIs and callback handling have
been tested on devices.

## API JWT template

Create a Clerk JWT template named exactly `matcare-api`:

```json
{
  "aud": "matcare-api",
  "email": "{{user.primary_email_address}}",
  "name": "{{user.full_name}}"
}
```

The app requests this template for protected API calls. The Worker validates
both the configured issuer and audience; it does not accept tokens with a
missing or different audience.

## Worker configuration

The production environment intentionally has blank Clerk issuer, audience, and
JWKS values. Replace those three blank values under `env.production.vars` in
`backend/wrangler.jsonc` with the publisher's production Clerk values before
deploying. Protected routes remain closed until all three values are present:

```text
AUTH_JWT_ISSUER=https://<production-clerk-domain>
AUTH_JWT_AUDIENCE=matcare-api
AUTH_JWT_JWKS_URL=https://<production-clerk-domain>/.well-known/jwks.json
```

Configure production `DATABASE_URL` and `GEMINI_API_KEY` as Worker secrets.
Confirm production CORS origins, Neon migrations, and the R2 bucket binding
before deployment. Never copy development Clerk domains, database credentials,
or AI keys into production.

## Account deletion

Settings first calls the authenticated Worker route `/api/account/data`. The
Worker removes the user's R2 files and MatCare database rows, and blocks
deletion if an active/trialing/past-due subscription needs review. The app then
clears local data and asks Clerk to delete the identity. If the final Clerk
step fails, the user can sign in again and retry; the Worker cleanup is
idempotent.

Before enabling deletion, verify failure/retry behavior with a disposable
account, including R2 and database cleanup, Clerk identity deletion, local
data removal, and subscription handling. The repository cannot configure
Clerk, Cloudflare, Neon, or payment-provider settings without owner access.

## Operational monitoring

Worker logs and traces are enabled in `backend/wrangler.jsonc`; this does not
create alert policies. The `/api/health` route is a liveness check and does not
verify Neon, R2, Clerk, or Gemini availability. Before launch, configure
Cloudflare alerts for elevated Worker errors, CPU/errors, and request volume,
and run an external uptime check against `/api/health`. Document an on-call
owner and a response path for database, authentication, upload, and deletion
incidents. Review logs for sensitive data before broadening retention or
sharing access.
