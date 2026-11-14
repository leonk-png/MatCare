# Phase 7: Firebase Cloud Messaging

This adds FCM registration, account-scoped preferences, safe test delivery, and a Cloudflare scheduled appointment-reminder foundation. The application uses Neon Managed Auth. The Worker keeps its existing JWT/JWKS verification and resolves the verified subject to a MatCare user; Flutter never supplies a user ID.

## What this provides

- Firebase Installation ID (FID) registration and refresh for Android/iOS, including multiple devices and ownership checks. The existing `device_tokens.token` column and API `token` field store the FID.
- Neon preferences for the master switch, education, appointments, milestones, and general updates. Every setting defaults to off.
- Foreground local notification display, background handler registration, tap navigation through an allowlist, and an app notification settings shortcut.
- Server-only FCM HTTP v1 OAuth signing via Web Crypto. Tokens and service credentials are never written to logs.
- A daily Cloudflare cron that sends one generic day-before reminder per eligible API-backed appointment. It sends no title, facility, date, medical record, or other appointment details. It will not notify appointments stored only in device SharedPreferences.

## 1. Firebase project and mobile configuration

1. Create a Firebase project in the Firebase Console; record its actual project ID.
2. Add an Android app whose package ID exactly matches `applicationId` in `android/app/build.gradle.kts` (`com.example.flutter_application_2` unless you change it first). Download `google-services.json` into `android/app/`. This credential/config file is gitignored. Gradle applies Google Services only when this file exists, so an unconfigured local build can still open the app, with push unavailable.
3. For iOS, add the matching bundle ID in Xcode/Firebase, download `GoogleService-Info.plist`, and add it to the Runner target in Xcode. The file is gitignored. Configure an APNs authentication key in Firebase Console and enable Push Notifications plus Background Modes (Remote notifications) for the Runner target. iOS delivery cannot be verified without APNs and a signed Apple build.
4. Enable Cloud Messaging in the Firebase project. Android and iOS opt into Firebase Installation IDs. Use a physical Android device or a Google Play-enabled emulator for Android FCM.
5. Run `flutter pub get`, then rebuild the app. Firebase is initialized once during startup; missing native Firebase configuration is caught so other app screens remain available. The app only requests permission after the user enables push in Settings and sees the explanation.
6. Android 13+ runtime permission is requested by FCM. The app manifest includes `POST_NOTIFICATIONS`. The foreground channel ID is `matcare_updates`.

Flutter package versions are pinned to compatible stable release ranges in `pubspec.yaml`. No generated Firebase options or project identifiers are fabricated here.

## 2. Neon migration

Apply migrations in order, including the existing healthcare-facility migration and the new notification migration:

```powershell
psql $env:DATABASE_URL -f database/migrations/009_create_healthcare_facilities.sql
psql $env:DATABASE_URL -f database/migrations/010_create_notifications.sql
psql $env:DATABASE_URL -f database/migrations/011_create_maternal_health_tracking.sql
psql $env:DATABASE_URL -f database/migrations/012_create_healthcare_listing_reports.sql
```

`device_tokens` has a unique token, owner foreign key, platform constraint, active state, and owner/active indexes. A token conflict cannot transfer ownership to another user. `notification_preferences` has one row per user and conservative disabled defaults. `notification_deliveries` stores only category, status, and a dedupe key; it does not persist notification text or appointment details.

## 3. Cloudflare Worker

Configure the existing Worker JWT issuer/JWKS values and Neon `DATABASE_URL` as before. Set the Firebase project and service account as server secrets, separately in development and production:

```powershell
npx wrangler secret put FCM_PROJECT_ID
npx wrangler secret put FCM_SERVICE_ACCOUNT_JSON
npx wrangler secret put FCM_PROJECT_ID --env production
npx wrangler secret put FCM_SERVICE_ACCOUNT_JSON --env production
```

For local development, copy `.dev.vars.example` to `.dev.vars` and replace placeholders with your actual Firebase project ID and one-line service-account JSON. Never commit the real file or paste the service account into Flutter, tickets, or logs. In Google Cloud, enable Firebase Cloud Messaging API and create a service account with permission to send FCM messages for this Firebase project. Rotate the key if it is exposed.

The OAuth assertion is signed with Worker Web Crypto and exchanged at Google's token endpoint. Access tokens are cached in the Worker isolate until shortly before expiry. `NOTIFICATION_LIMITER` limits register/test requests. Do not remove its binding when deploying.

Protected endpoints:

- `POST /api/notifications/register-device` — `{ "token": "…", "platform": "android" }`
- `POST /api/notifications/unregister-device` — `{ "token": "…" }`
- `GET /api/notifications/preferences`
- `PUT /api/notifications/preferences` — all five boolean fields are required
- `POST /api/notifications/test` — sends only to active devices owned by the verified caller, and only while master and general updates are enabled

The unregister endpoint currently validates `token` and `platform`; the server scopes deactivation to the authenticated user. Responses use the normal Worker success/error envelope.

## 4. Scheduled appointment reminders

`wrangler.jsonc` configures `0 8 * * *` UTC. The scheduled handler selects scheduled appointments dated `CURRENT_DATE + 1`, only when both master push and appointment reminders are enabled and an active token exists. A unique appointment/user/day-before delivery key prevents duplicate sends. Failed sends can be retried by another invocation; successful sends are not repeated. This requires the Worker database clock's date to match the intended reminder day. Change cron and SQL date logic together if you choose a local-time reminder schedule.

This only covers appointments persisted through the Worker API. The current appointment UI also stores entries locally, so those entries are not eligible until that screen uses the authenticated API.

## 5. Authentication limitation to resolve for native devices

The repository's Neon Managed Auth bridge currently supports Flutter Web; its native stub reports auth unsupported. The Worker endpoints correctly require a verified bearer token, but Android/iOS users cannot register tokens or save preferences until a native Neon Auth token/session flow is implemented. Do not bypass authentication or accept user IDs from the app to work around this. Settings displays API errors rather than claiming a failed save succeeded. The existing sign-out path attempts to deactivate the current device token before clearing the session.

## 6. Manual device test

1. Configure Firebase files, APNs (iOS), Worker secrets, Neon auth issuer/JWKS, and run the database migration.
2. Build and run on a real device. Sign in with a supported authenticated client, open Settings, enable the master switch, and accept OS permission. The FID is sent to MatCare's protected API when Firebase reports a registration.
3. Confirm a token row exists without copying the token into logs or tickets. Enable general updates and use **Send test notification**.
4. Test foreground display, background tray delivery, terminated-app tap to Settings, and disabled master/category behavior. Repeat on a second device signed into the same account.
5. Sign out, then verify that the device token is inactive and no user IDs are accepted from the client. If the device cannot reach the API to deactivate its registration, the app keeps the session open and asks the user to retry when online.
6. Create a scheduled appointment through the API for the database's next day and verify the scheduled event in `wrangler dev --test-scheduled` or a staging Worker. Ensure repeated invocations do not duplicate a successful delivery.

## Troubleshooting and release checklist

- **Firebase initialization unavailable:** check the Android application ID and `android/app/google-services.json`; on iOS check the Runner target includes the plist and APNs is configured.
- **401/503 from Worker:** configure the existing issuer/JWKS values and use an access token accepted by that verifier. Native Neon auth support is still required for mobile sign-in.
- **No FCM send:** check the service account JSON secret, project ID match, FCM API enablement, and service-account IAM role. Do not print the JSON to debug it.
- **No reminder:** check cron deployment, migration 010, date/time in the database, API-backed appointment status, active device token, and both relevant preferences.
- Apply migrations before deploying the Worker; set secrets separately in each environment; deploy cron; configure Android and iOS Firebase files outside version control; confirm user permission and real-device delivery. Production delivery is not verified until this checklist has been completed on real devices.
