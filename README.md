# MatCare

A Flutter maternal health and care application.

## App

The Flutter app runs without an account and keeps onboarding and local health data on the device. In VS Code, choose **MatCare (Chrome, Clerk)** from Run and Debug. Its pre-launch task copies only the Clerk publishable key and provider flags from `.env.local` into an ignored Flutter defines file before starting the web app.

To launch from PowerShell instead, use:

```powershell
.\scripts\run_flutter.ps1 -Device chrome
```

The helper reads only the public Clerk publishable key and provider enable flags from
`.env.local`, rebuilds the web auth bridge, and passes those settings to Flutter.
Direct `flutter run` commands need the same auth Dart defines; without them the
auth actions are disabled.

The app does not connect directly to PostgreSQL. Clerk and API URLs have no project-specific defaults; configure the public key and provider flags for the intended deployment. Personal-data API calls remain protected and unavailable until Clerk supplies a valid session token.

Android builds use the checked-in Gradle 9.3.1 wrapper and require a supported JDK; use JDK 21 for local builds. The Android CI job pins Temurin 21.

## Backend

The `backend/` package provides the Cloudflare Worker API, Neon PostgreSQL access, and private R2 health-record storage. Public care-locator routes work without an account. Personal-data routes require a valid bearer JWT and configured `AUTH_JWT_ISSUER`, `AUTH_JWT_AUDIENCE`, and `AUTH_JWT_JWKS_URL` settings. Keep those routes protected; never expose them without user authentication.

Install Worker dependencies once with `npm --prefix backend ci`, then run `npm run dev` from the project root to start the local API on `127.0.0.1:8787` for Find Care. `npm run dev:neon` runs the separate Neon development CLI; run root `npm ci` first to install that CLI and the Neon config package.

See [backend setup](backend/README.md), [database setup](database/README.md), [care locator documentation](docs/CARE_LOCATOR.md), and [health records progress](docs/PHASE_6_PROGRESS.md).

## MatCare AI (Phase 5)

The AI screen uses the local demo unless the Worker URL and a supported signed-in session are configured. The authenticated Worker endpoint keeps the Gemini API key server-side. Before the first live request, the app explains that text is sent to Google Gemini, is not saved by MatCare, and may be used by Google to improve products on the free tier. Users can cancel before sending. See [Phase 5 setup, safeguards, privacy, and validation](docs/PHASE_5_PROGRESS.md).

## Authentication setup

Flutter Web uses Clerk through a local JavaScript bridge. The bridge requests
the `matcare-api` JWT template for protected Worker calls. Rebuild it after
changing its source with `npm run build:auth-bridge`. Pass only public settings
to Flutter. Use the helper to start Chrome:

```powershell
.\scripts\run_flutter.ps1 -Device chrome
```

Never pass server credentials from `.env.local` to Flutter. Account creation
and social sign-in are disabled by default until end-to-end account deletion
is implemented and verified. Do not enable
`MATCARE_ACCOUNT_CREATION_ENABLED` for a release before that verification.
Existing sign-in depends on the Clerk publishable key and provider configuration
supplied by the operator. Native Android and iOS auth is not implemented; native
targets retain local health-data features and are not authenticated cloud clients.
See [Clerk setup](docs/CLERK_AUTH.md) for the required JWT template and Worker settings.
