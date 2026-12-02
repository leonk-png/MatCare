# MatCare production-readiness audit

Audit date: 2026-11-13  
Scope: repository code and configuration review. No production infrastructure was changed. This is an engineering audit, not a clinical, legal, privacy, or store-policy certification.

> This audit predates the Clerk migration. Its Neon Auth findings describe the repository at the audit date; current Clerk setup is documented in [CLERK_AUTH.md](CLERK_AUTH.md).

## Architecture and current product

- **Mobile client:** Flutter/Dart app in `lib/`, with Android and iOS native runners. Navigation is a named-route Flutter app with a tab scaffold. Local profile, pregnancy, emergency-contact, checklist, companion-share, and maternal tracking data use `flutter_secure_storage` backed by Android Keystore/EncryptedSharedPreferences or Apple Keychain. Language preference remains in `shared_preferences`.
- **Web authentication:** Neon Managed Better Auth through `@neon/auth` JavaScript bridge. The native bridge is a stub; Android and iOS do not currently support sign-in.
- **API:** Cloudflare Worker/Hono in `backend/`, with PostgreSQL on Neon and private health document objects in R2. Personal routes require a verified bearer JWT; the care locator is public and uses OpenStreetMap/Overpass and OSRM.
- **AI:** MatCare AI has a local demo path and an authenticated Worker path. Live prompts are sent to Google Gemini through the Worker, with user-facing consent and documented data handling.
- **Build/configuration:** Flutter pubspec, Gradle Kotlin DSL, Xcode project, root Neon CLI package, and a separate Worker npm package. Root `npm run dev` now points to the Worker; install `backend/` dependencies first.
- **Tests/CI:** Flutter widget tests exist under `test/`; Worker Vitest tests exist under `backend/tests/`. Local Flutter analysis, all 51 Flutter tests, root/backend npm audits, root build and auth-bridge build, and Worker typecheck/lint/tests pass. CI includes a full-history TruffleHog scan with a digest-pinned OSS image; candidate verification is disabled and scanner output is suppressed from logs. GitHub Actions references are pinned to full commit SHAs and Dependabot checks weekly for updates. Hosted CI and unsigned platform builds remain pending.

## Findings by severity

### Critical — release must be blocked

1. **No publisher release signing has been configured or verified.** The initial project assigned the debug signing config to release. This pass removed that fallback and makes explicit release tasks and aggregate `build`/`assemble` requests fail unless ignored, owner-supplied `android/key.properties` and its keystore file exist; the resolved task graph checks release artifact tasks too. Both explicit and aggregate dry runs now fail closed without signing data. No keystore is present and no signed bundle has been built; release remains blocked until the publisher configures and verifies its key.
2. **Store package identifiers are template values.** Android uses `com.example.flutter_application_2`; iOS uses `com.example.flutterApplication2`. These must be replaced with the publisher's reserved identifiers before production builds or store records are created.
3. **Clinical education content has not been reviewed.** The Journey screen hides unreviewed week-by-week facts, generic care guides, and symptom warnings; the Health screen no longer classifies blood-pressure readings or displays threshold-based urgency prompts, fetal-movement thresholds, or contraction timing advice. Clinical content must remain unavailable until a qualified maternal-health reviewer approves content, sources, and update ownership.

### High — resolve before public release

- **iOS privacy manifest required-reason API declaration** — the app uses `UserDefaults` through local preferences. Added `ios/Runner/PrivacyInfo.xcprivacy` with the Apple-approved app-only reason `CA92.1`; an Xcode archive and aggregated SDK privacy report still need validation on macOS.
- **Android JDK compatibility** — the project had a machine-specific `org.gradle.java.home` pointing at an invalid Android Studio JBR; removed it. Current inspection confirms that JBR cannot start because `lib/jvm.cfg` is missing, while the only usable installed JDK is 27. Added the Gradle 9.3.1 wrapper with the official distribution SHA-256 and pinned the Android CI job to JDK 21. The local debug build still fails during Android's JDK image transform on JDK 27. Gradle's [JVM compatibility matrix](https://docs.gradle.org/current/userguide/compatibility.html) lists JDK 27 support starting with Gradle 9.8; use JDK 21 locally or upgrade the wrapper after compatibility review, then verify the CI build.

1. **Secure-storage migration and device recovery need release verification.** Existing `matcare_*` values move to secure storage when read and are deleted from ordinary preferences only after successful secure writes; interrupted migrations clean up any leftover plaintext copy on the next read. Export and deletion now act as exclusive maintenance operations, and deletion snapshots secure keys before removing them. Android backup is disabled; iOS Keychain items use `unlocked_this_device` and do not migrate to another device. Tests cover interrupted migration and a queued write racing with deletion. Still test migration failure, locked-device behavior, upgrades, restore/reinstall, and export/delete on physical devices; establish retention and recovery policy with the owner.
2. **Native authentication needs release verification.** Android and iOS now have a Clerk Frontend API bridge with encrypted session storage and email/password flows, but these flows have not been verified on physical devices against the production Clerk instance. Email verification, recovery, session refresh, OAuth callbacks, and protected API access need release acceptance testing. Production Flutter configuration must use a live Clerk publishable key.
3. **Account deletion is implemented but is not release-enabled or live-verified.** The authenticated Worker removes R2 files and MatCare database rows, and blocks deletion while active, trialing, or past-due subscriptions need review. Settings then clears local data and asks Clerk to delete the identity. Retry behavior is covered by Worker tests, but identity deletion, recent-auth behavior, subscription reconciliation, and full cleanup have not been verified against a production-like account. `MATCARE_ACCOUNT_DELETION_ENABLED` defaults to false in release builds. Keep it disabled until this end-to-end flow is verified. See [CLERK_AUTH.md](CLERK_AUTH.md).
4. **No public privacy policy, support, or contact URLs are configured.** Store submission and meaningful user support require real owner-provided URLs and contacts. Settings currently explains that support is unconfigured.
5. **Emergency numbers are fixed to Kenya without a maintained update process.** The SOS screen shows a 2 December 2026 source-page review and links to National Police Service numbers (999/112/911) and the Ministry of Health 922 dispatch source. This records a source-page review, not a connectivity/dispatch test. MatCare has no live update feed or accountable review cadence. The first supported market is documented as Kenya; an owner still needs to assign ongoing review responsibility. See [GLOBAL_COVERAGE.md](GLOBAL_COVERAGE.md).
6. **Facility correction reports need an operational owner.** OpenStreetMap listings open the upstream note editor. MatCare-curated listings now submit validated, rate-limited reports to a Neon review queue, but there is no review console/notification or automated retention. Assign an accountable reviewer and response target, set retention, and apply migration 012 before enabling production reports.
6. **Operational availability and recovery are not production-proven.** The directory depends on community Overpass, OpenFreeMap, and OSRM services without MatCare SLAs. There is no documented production failover or tested service-level objective.
7. **Cloud document deletion uses a retryable multi-step cleanup.** The record is first tombstoned, then its R2 object is removed, then metadata is hard-deleted. A failed object or metadata operation leaves the tombstone so the authenticated user can retry. Tests inject both failures and verify eventual cleanup. The Health screen now confirms before permanent deletion and keeps the item visible with a retry message on failure; the widget test covers cancel, failure, and successful retry. Production monitoring or a background reconciliation process is still absent, so abandoned failed deletions require the user to retry.
8. **Product identity and provider configuration is incomplete.** Android and iOS display labels now read MatCare, but application/bundle identifiers remain template values. Firebase, APNs, OAuth provider setup, and privacy disclosures are not configured for a store-owned application. Release builds now require a live Clerk publishable key, and production Worker auth issuer/audience/JWKS values are blank and fail closed until configured. Production secrets and alert policies have not been configured.
9. **Payment subscriptions are not integrated.** Removed the mock checkout that granted active status and disabled subscription reads, cancellation, and unsigned public webhooks until a provider and webhook-signature verification are configured. Reconcile any existing subscription rows before enabling these routes.

### Medium — fix before release candidate

1. **CI validation was misconfigured; corrected, pending a hosted run.** The old `.github/workflows/dart.yml` used a Dart-only setup and `dart test`; it is replaced by a full-history TruffleHog scan, Flutter format/analyze/tests, unsigned platform builds, root Neon/auth-bridge builds, npm audits for both lockfiles, and Worker typecheck/lint/tests. Worker typecheck generates Wrangler binding/runtime types first. Local Windows Flutter verification passed (51 tests, analysis, 73-file format check); root and backend npm audits reported zero vulnerabilities, the root build passed, and auth-bridge build completed. Current local Worker verification passed typecheck/lint and all 53 tests. Pinned actions and weekly Dependabot updates are configured. Hosted CI, the TruffleHog run, and unsigned platform builds remain unverified.
2. **Release version is still `0.1.0+1`.** Establish a release version/build-number policy and automate monotonically increasing store build numbers.
3. **Some capabilities are intentionally conditional or demo-only.** Push delivery requires Firebase/APNs, credentials and permission; live AI requires a supported signed-in session and Worker secrets. Release UI and store copy must distinguish these conditions and must not imply delivery or medical assessment.
4. **Accessibility and small-screen coverage is incomplete.** Flutter tests now check Android tap-target and accessible-label guidelines on SOS, Find Care, Home, Health, Profile, and privacy settings, and the full 51-test suite passes. Screen-reader navigation, text scaling, keyboard use, contrast, responsive layouts, and physical-device acceptance still need manual verification.
5. **No crash reporting or production alerting is configured.** Worker observability is enabled, but there is no client crash reporting or owner-reviewed alert/incident process.
7. **Dependency lifecycle checks are partial.** Dependabot now proposes weekly Flutter, npm, and GitHub Actions updates, and CI uses lockfile-enforced Flutter resolution plus `npm ci`. Current root `npm audit` and backend production-dependency audit report zero npm vulnerabilities. Dart/Flutter advisory scanning and an owner-reviewed dependency-update policy remain outstanding.

### Low — follow-up quality work

1. Package/bundle identifiers and sample project identifiers remain in native scaffolding and should be replaced after the publisher supplies final identity values. Display labels are set to MatCare.
2. On-device user data export now uses the file picker save dialog for versioned JSON with a UTC timestamp and structured JSON-shaped profile/health records; ordinary and malformed values remain intact. The UI warns users to save it privately. Verify the save and cancel flows on physical Android and iOS devices before release.
3. Cloud medical-document load failures now have a retry state instead of appearing as an empty account; verify that state and retry behavior on physical devices while signed in and offline.
4. Care-facility service/contact fields are often absent in the upstream OpenStreetMap data. The UI must continue labeling source and unknown fields rather than infer availability.
5. Care-locator requests now validate coordinates and radius, cap search terms at 80 characters, and show generic transport/route failure messages. The current 51-test Flutter suite, including locator behavior and its tap-target/name guidelines, passes locally.

## Security and privacy controls observed

- Worker authentication verifies JWT issuer, audience, JWKS signature, subject, and expiry; user IDs are resolved server-side and SQL uses parameterized queries.
- Health document routes scope metadata and object keys to the authenticated identity. Upload size, content signature, category, title, and pregnancy-profile ownership are checked.
- The AI key is server-side; prompt consent and urgent-symptom safeguards are documented.
- Android app data backup is disabled, shared preferences are excluded from both legacy backup and Android 12+ device transfer, and the main Network Security Configuration denies cleartext. A debug-only resource permits cleartext for local development; confirm the release-merged config and real-device behavior before submission. iOS has no ATS exception entry and local sensitive values use device-only Keychain accessibility.
- CI now runs a source-set check to prevent main/release cleartext policy from being weakened or overridden by a release-specific resource. This does not replace inspection of the merged release manifest or runtime validation.
- Care-locator requests send a rounded map center, not profile or symptom data. Location is requested only after an explicit action.
- These controls do not address native auth gaps, account deletion, clinical review, or production operations described above. Existing `matcare_*` records migrate from ordinary preferences on first read or export; language preference remains in ordinary preferences during normal use and is included in export and local deletion. Exported JSON is readable and unencrypted, and must be handled as sensitive data. Physical-device migration, locked-device, backup, and recovery behavior still require validation.

## Recommended implementation order

1. Run the replacement CI workflow successfully and keep an audit trail of actual results.
2. Configure and verify publisher-owned release signing. Obtain the store-owned application and bundle identifiers.
3. Decide native authentication and encrypted local-data architecture before enabling protected health workflows in store builds.
4. Complete account deletion/export and publish owner-approved privacy/support materials.
5. Obtain clinical review for pregnancy education and region-specific emergency information.
6. Configure production Firebase/APNs/OAuth/API secrets, monitoring, backup, incident response, and service-provider terms.
7. Run physical-device accessibility, network failure, auth/session, upload/delete, and store-build validation on macOS/Xcode and Android release tooling.

## Evidence and limitations

This review inspected application sources, tests, backend routes, database migrations, package manifests, GitHub workflow, Android Gradle/manifest files, and iOS project/plist files. It did not connect to production, execute migrations, verify provider console settings, run a device farm, receive clinical/legal review, or submit a store build. Findings should be updated as each item is resolved.
