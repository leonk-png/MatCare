# Google and Apple sign-in

MatCare uses Neon Managed Better Auth through `@neon/auth`. The auth service,
provider credentials, and Better Auth schema are managed by Neon. This Flutter
app does not host a Better Auth server, so it has no local `betterAuth()`
configuration or Better Auth CLI migration to run. Do not put provider secrets
in Flutter defines, `.env`, or source control.

The sign-in and create-account screens call the Managed Better Auth client as
`signIn.social({ provider, callbackURL })`. Both return to `/`, where the app's
splash screen routes according to its saved onboarding state.

## Configure Google

1. In Google Cloud Console, configure the OAuth consent screen and create a
   Web application OAuth client.
2. In the Neon Console, open the production branch's Auth / Better Auth social
   provider settings and add Google with the client ID and client secret. Neon
   also offers shared Google credentials for development; use your own OAuth
   client for production.
3. Add this authorized redirect URI in Google Cloud Console, using the exact
   branch Auth URL from `NEON_AUTH_BASE_URL` (remove any trailing slash before
   appending the suffix):

   ```text
   <NEON_AUTH_BASE_URL>/callback/google
   ```

## Configure Apple

1. In Apple Developer > Certificates, Identifiers & Profiles, enable Sign in
   with Apple for an App ID, create a Services ID, and configure its domain and
   return URL. The Services ID is the OAuth client ID.
2. Create a Sign in with Apple key and download its `.p8` file. Keep it private.
   In the Neon Auth provider settings, add Apple with the Services ID, Team ID,
   Key ID, and `.p8` key. Neon Managed Auth signs the Apple client-secret JWT;
   do not generate or commit a static JWT in this app. Apple limits such JWTs
   to six months, and Neon handles their generation for the managed provider.
3. Register this return URL with Apple, using the branch Auth URL:

   ```text
   <NEON_AUTH_BASE_URL>/callback/apple
   ```

   Apple requires an HTTPS return URL and does not accept localhost as the
   provider callback. Use the Neon HTTPS Auth URL and test through a deployed
   app or HTTPS development tunnel if the local app redirect is rejected.

For Managed Better Auth, provider callbacks are hosted by Neon. Do not register
`https://<domain>/api/auth/callback/google` or
`https://<domain>/api/auth/callback/apple`; those are self-hosted Better Auth
server URLs and this repository has no such server. The exact callback base is
the `NEON_AUTH_BASE_URL` value supplied by Neon for the branch, plus the
provider-specific suffix above.

## Account linking

Better Auth links an OAuth login to an existing account when the emails match
and the provider confirms that email as verified. This is Better Auth's
default account-linking behavior. Neon Managed Auth owns that server-side
configuration; the client does not override it. Apple may return the user's
email only during the first authorization, so retain the account created from
that first sign-in.

## Enable the buttons in Flutter

The UI flags are public feature switches, not OAuth credentials. Keep each
false until that provider is configured in Neon Auth, then pass the matching
define when running or building Flutter Web:

```powershell
flutter run -d chrome `
  --dart-define=NEON_AUTH_BASE_URL=https://your-branch.neonauth.region.aws.neon.tech/database/auth `
  --dart-define=MATCARE_AUTH_GOOGLE_ENABLED=true `
  --dart-define=MATCARE_AUTH_APPLE_ENABLED=true
```

Replace the example Auth URL with the branch value from `.env.local`; pass only
the public Auth URL and these booleans to Flutter. Keep `DATABASE_URL`, signing
secrets, Google client secrets, and Apple's `.p8` key on the server/Neon side.
The providers can be enabled independently by setting only the corresponding
flag to `true`.

## If the app moves to self-hosted Better Auth

Only a self-hosted server needs to generate Apple's client-secret JWT itself.
Use Apple's `.p8` private key with ES256, Team ID as `iss`, the Services ID as
`sub`, `https://appleid.apple.com` as `aud`, and an expiration no more than six
months ahead. Rotate the JWT before it expires. Better Auth's current Apple
guide recommends a 180-day JWT and `jose`; do not put this generation code in
the Flutter client.

## Manual provider checklist

- **Google Cloud Console:** configure the consent screen, create a Web OAuth
  client, set the Neon Auth callback URI as an authorized redirect URI, and
  copy the ID/secret into Neon Auth's Google provider settings.
- **Apple Developer:** enable Sign in with Apple on an App ID, create a Services
  ID and configure its domain/return URL, create a Sign in with Apple key, then
  provide its Services ID, Team ID, Key ID, and `.p8` file in Neon Auth settings.
- Enable the corresponding Flutter UI flag only after completing provider setup.
