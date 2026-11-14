# Clerk authentication

MatCare uses Clerk for Flutter Web sign-in and sends a Clerk JWT to the protected
Cloudflare Worker API. Neon remains the database and Realtime provider; Neon Auth
is not used by the Flutter app.

## Flutter configuration

Put the Clerk publishable key in the ignored `.env.local` file:

```dotenv
CLERK_PUBLISHABLE_KEY=pk_test_...
MATCARE_ACCOUNT_CREATION_ENABLED=true
MATCARE_AUTH_GOOGLE_ENABLED=true
MATCARE_AUTH_APPLE_ENABLED=true
```

Start the app with `scripts/run_flutter.ps1` (or the VS Code launch configuration).
The script passes only public client settings to Flutter. Email/password
sign-up requests a Clerk email verification code when the instance requires it.
Google and Apple must also be enabled as social connections in the Clerk
Dashboard, with the local app URL allowed for redirects. These local flags are
for development; production builds keep account creation and social sign-in
disabled by default until their account lifecycle is ready.

Never place `CLERK_SECRET_KEY` in Flutter, a `--dart-define`, or a web asset.
The publishable key supplied to Flutter is public by design.

## API JWT template

In the Clerk Dashboard, create a JWT template named exactly `matcare-api` with
these claims:

```json
{
  "aud": "matcare-api",
  "email": "{{user.primary_email_address}}",
  "name": "{{user.full_name}}"
}
```

The Flutter bridge requests this template from the active Clerk session for
each protected API request. Clerk signs the JWT; the app never handles a
signing key. MatCare uses the token `sub` as the account identity, and the
email/name claims populate account metadata when present.

## Worker verification

Configure the Worker variables for the intended Clerk instance:

```text
AUTH_JWT_ISSUER=https://<instance>.clerk.accounts.dev
AUTH_JWT_AUDIENCE=matcare-api
AUTH_JWT_JWKS_URL=https://<instance>.clerk.accounts.dev/.well-known/jwks.json
```

The development Worker configuration points to the supplied Clerk development
instance. Production settings remain blank until the production Clerk instance
and domain are chosen. Set matching production issuer, audience, and JWKS URL
before enabling protected routes.

Google and Apple sign-in are disabled by default in release builds. Enable the
provider connections in Clerk and set the matching client flags for local
development. Native Android and iOS authentication remain unsupported by this
app build.
