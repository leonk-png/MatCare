# MatCare

A Flutter maternal health and care application.

## App

The Flutter app runs without an account and keeps onboarding and local health data on the device. In VS Code, choose **MatCare (Chrome, Neon Auth)** from Run and Debug. Its pre-launch task copies only the public Auth URL and provider flags from `.env.local` into an ignored Flutter defines file before starting the web app.

To launch from PowerShell instead, use:

```powershell
.\scripts\run_flutter.ps1 -Device chrome
```

The helper reads only the public Neon Auth URL and provider enable flags from
`.env.local`, rebuilds the web auth bridge, and passes those settings to Flutter.
Direct `flutter run` commands need the same auth Dart defines; without them the
auth actions are disabled.

The app does not connect directly to PostgreSQL. API URL configuration is optional; personal-data API calls remain protected and unavailable until a trusted sign-in provider supplies access tokens.

## Backend

The `backend/` package provides the Cloudflare Worker API, Neon PostgreSQL access, and private R2 health-record storage. Public care-locator routes work without an account. Personal-data routes require a valid bearer JWT and configured `AUTH_JWT_ISSUER` and `AUTH_JWT_JWKS_URL` settings. Keep those routes protected; never expose them without user authentication.

See [backend setup](backend/README.md), [database setup](database/README.md), [care locator documentation](docs/CARE_LOCATOR.md), and [health records progress](docs/PHASE_6_PROGRESS.md).

## MatCare AI (Phase 5)

The AI screen uses the local demo unless the Worker URL and a supported signed-in session are configured. The authenticated Worker endpoint keeps the Gemini API key server-side. Before the first live request, the app explains that text is sent to Google Gemini, is not saved by MatCare, and may be used by Google to improve products on the free tier. Users can cancel before sending. See [Phase 5 setup, safeguards, privacy, and validation](docs/PHASE_5_PROGRESS.md).

## Email account setup

Managed Better Auth is enabled on the linked Neon production branch. Flutter Web
uses Neon's `@neon/auth` client through a local JavaScript bridge. Rebuild that
bridge after changing its source with `npm run build:auth-bridge`.

Pass only the public Auth URL and provider UI flags to Flutter. Use the helper
in PowerShell to read those selected settings from `.env.local` without
forwarding its server credentials:

```powershell
.\scripts\run_flutter.ps1 -Device chrome
```

Never pass all of `.env.local` to Flutter; it also contains server credentials.
The linked production branch has Neon Auth's shared Google provider enabled for
development. The local build now enables the Apple button too, but Apple OAuth
still needs its Services ID, Team ID, Key ID, and `.p8` key added to Neon Auth
before the provider can complete sign-in.
The Flutter web build supports email signup, sign-in, session readback, and
sign-out. Native Flutter targets currently show a web-only notice because
Neon's official client is JavaScript-based.

`npm run auth:smoke` creates a unique synthetic user on the linked branch,
reads its current session back with the Neon Auth SDK, and reports the user ID
and test email. It generates the password in memory and never prints it.
