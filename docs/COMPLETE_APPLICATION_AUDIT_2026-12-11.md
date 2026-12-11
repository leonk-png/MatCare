# MatCare Complete Application Audit

Audit date: 2026-12-11
Status: **Not ready for public Google Play submission.** This is an engineering review of the checked-out repository, not a clinical, legal, privacy, security-certification, or store-acceptance determination. It supersedes the dated status snapshot in `FINAL_PRODUCTION_READINESS_REPORT.md` where repository state has since changed. The full security and architecture findings in `PRODUCTION_READINESS_AUDIT.md` remain useful historical context and need a line-by-line refresh before sign-off.

## Scope and evidence

Inspected the Flutter application and tests, Android configuration, app and backend dependency manifests, Cloudflare Worker route structure, ordered PostgreSQL migrations, privacy/store documents, and CI/release workflows. No production service, production database, Play Console, customer account, or external identity-provider configuration was accessed or changed. Tests and builds are recorded only after they finish below.

This audit deliberately does not claim that every UI action or live integration was device-tested. Widget tests and source review cannot prove provider configuration, account isolation against production data, Android behavior on physical devices, or clinical accuracy.

## Overall assessment

MatCare has a broad Flutter client, a Cloudflare Worker API, Neon PostgreSQL migrations, private R2 document storage, Clerk auth integration, and a substantial automated test suite. The repository contains protective controls including authenticated Worker routes, per-user record scoping, secure local storage, HTTPS-only Android release networking, and fail-closed release signing configuration.

The project is not release-ready. Publisher signing and identifiers, live service configuration, account deletion verification and URL, privacy/support ownership, store declarations, clinical review, hosted CI, physical-device acceptance, and final signed-bundle checks remain outstanding. The checked-in version is `0.1.0+1`, and release auth defaults had a gap for manual release builds; that code gap is fixed in this audit.

## Changes made in this audit

- **HIGH — Release authentication could inherit development defaults.** `clerk_auth_service.dart` previously fell back to a test Clerk key and enabled sign-up, deletion, Google, and Apple defaults for direct release builds. The release workflow overrides these values, but an owner-built release outside that workflow could omit the overrides. Release builds now default to no Clerk key and all four capabilities off, and a release key is accepted only when it starts with `pk_live_`. Debug and test defaults remain unchanged. This does not replace configuring and verifying the production identity provider.
- **MEDIUM — Privacy help text contradicted Settings.** Profile help said account-wide deletion was not provided, while Settings has an account deletion flow gated by build/API availability. The message now explains that local profile/tracker data remains device-local and describes the gated deletion behavior without promising it is available in every build.
- **HIGH — Privacy/store copy overstated on-device-only behavior.** Draft policy and listing claimed mobile account use was unavailable and that no health data reached cloud services, despite profile/weight sync, private document uploads, and partner sharing in the code. Updated the policy draft, store listing draft, and in-app privacy summary to describe conditional account-linked services, network providers, encrypted backups, and gated deletion. Replaced unverified privacy contact details with publisher placeholders. These drafts are not ready to publish until the publisher verifies them against the release build and supplies valid public URLs/contact details.
- **MEDIUM — Runtime font fetches were present despite an older report claiming they had been removed.** The theme and social sign-in button used Google Fonts and attempted network fetches in widget tests. Replaced those calls with platform sans-serif and serif styles; focused tests then passed without the font network errors. The unused `google_fonts` package remains in the manifest pending a safe dependency cleanup.

## Findings by priority

### CRITICAL — block public release

1. **Release signing and artifact verification remain incomplete.** Android intentionally fails release packaging without publisher-owned `android/key.properties` and a matching keystore. No publisher signing key is present in this workspace. Do not create or substitute a production key here. Generate and protect it under the publisher's release process, then verify the signed AAB and recovery procedure.
2. **Live production integration is not configured or evidenced.** The Worker production Clerk issuer/audience/JWKS values are blank; required database and Gemini secrets are deployment-time values. The release workflow expects a publisher-owned live Clerk key and Android signing secrets. No production deployment, migration, or live auth/data journey was attempted.
3. **Clinical review and content ownership are outstanding.** Pregnancy guidance, food safety content, symptom/emergency guidance, and regional emergency contacts can affect health decisions. Automated tests prove code behavior, not clinical correctness. A qualified reviewer and a documented update owner must approve content and sources before distribution.
4. **Public account/data deletion readiness is unproven.** Settings contains a gated deletion sequence covering Worker records/files, local data, and Clerk identity, but the build flag defaults off and the complete flow has not been verified against a production-like account. The current policy position and Play Console deletion URL must match the actual submitted build. Existing users and associated data must be covered before enabling account creation or shipping accounts.

### HIGH — resolve before release candidate

1. **Store identity and version need publisher confirmation.** Android application ID is `org.matcare.app`, while `pubspec.yaml` remains `0.1.0+1`. Confirm that the application ID is reserved by the publisher, choose final version/build numbering, and confirm the displayed name/logo rights.
2. **Privacy/support URLs and disclosures need owner review.** Repository drafts exist, but public accessibility, named developer/contact, retention, data sharing, and the app's enabled account/cloud behavior were not verified. The Play Console privacy-policy field and in-app policy must refer to the same actual practices.
3. **Health app/store declarations are external tasks.** Play Console must declare MatCare's actual reproductive health, weight/mood/symptom, and other applicable health features. Complete Data safety, content rating, target audience, ads, app access, and account deletion entries against the final binary and privacy policy.
4. **Authentication lifecycle needs device verification.** Unit/widget tests do not establish real Clerk registration/login, recovery, verification, session persistence/refresh, sign-out, identity deletion, or per-user isolation. OAuth is disabled by default for release; do not enable it until callbacks are tested on supported devices.
5. **Local data migration and recovery need device verification.** Secure-storage migration, local export/delete, backup exclusions, reinstall/upgrade, locked-device, and interrupted-write behavior require physical Android/iOS checks. Android backup is disabled, so explain device-transfer/export implications accurately.
6. **Production operations lack evidence.** Confirm database migrations and least-privilege Worker role, R2 privacy/lifecycle, rate limits, alert ownership, backup/restore, incident response, quotas, and an owner for curated care-facility correction reports. No production data was touched.
7. **Responsive/accessibility validation is incomplete.** Automated widget checks cover selected semantics and tap targets. Small/medium/large Android screens, large text scaling, screen readers, keyboard, contrast, and release edge-to-edge behavior still need manual/device acceptance.

### MEDIUM — resolve before broad rollout

1. **Hosted CI has not been demonstrated in this audit.** The repository workflow is not evidence of a successful hosted run. Record a green run after all applicable Flutter, Android, iOS, npm, Worker, secret-scan, and policy checks finish.
2. **Clerk SDK dependency lifecycle warning.** The root lockfile includes `crypto-js@4.2.0` through Clerk's JavaScript SDK, which npm reports as deprecated/unmaintained. This is not reported as a vulnerability by `npm audit`; review the upstream dependency path before replacing or overriding it.
3. **Service availability is partly third-party dependent.** Care discovery depends on community map/geocoding/routing endpoints; push delivery requires configured Firebase/APNs and permission. Test degraded/offline behavior and avoid availability guarantees.
4. **Feature readiness varies by configuration.** Live AI, cloud records, partner sharing, notifications, and account deletion depend on deployment flags, identity/API configuration, or permissions. Store copy and UI must represent the shipped configuration precisely.
5. **Worker typecheck exposed an incomplete HTTP status union.** Partner invitation logic returns 403 and 410, but the shared error response types did not allow those statuses. The response types now include both codes; backend tests, lint, and typecheck pass after the fix.
6. **Root developer tooling still has vulnerable transitive dependencies.** Initially, the root package reported 1 critical, 3 high, 4 moderate, and 1 low issue. Safe `npm audit fix` updates removed the critical `cross-spawn` issue, but full root audit still reports 1 high, 4 moderate, and 1 low issue in the Neon CLI dependency tree. Clearing these requires npm's `--force` downgrade to `neon@2.1.2`, a breaking change; no forced downgrade was applied. Root production dependencies audit clean, and the backend audit now reports zero vulnerabilities.

### LOW — follow up

1. Review remaining unused assets/dependencies with platform builds and ownership context before removing them. This audit removed the unused `google_fonts` package and its unused transitive dependencies.
2. Keep audit dates and release checklists synchronized after provider, privacy, and Play Console decisions.

## Phase summary

- **Architecture/database:** Flutter + Cloudflare Worker/Hono + Neon/PostgreSQL migrations + private R2 object storage. Source review only; production schema, migrations, constraints under production load, restore, and live user scoping were not exercised.
- **Authentication/user management:** Clerk integration exists. Native/web lifecycle and partner authorization need live/device testing. Release auth now fails closed by default as described above.
- **Persistence/sync:** Local profile and tracker data use secure storage; Worker-backed account, partner, and document routes exist. Do not infer that each local record is synchronized. Confirm per-feature source-of-truth and retry behavior in an acceptance run.
- **Features/UI:** Many screens have widget coverage, including health, partner data scoping, onboarding, privacy/settings, and safety flows. Full manual interaction coverage and device checks remain incomplete.
- **Performance/stability:** Existing timeout, request reuse, validation, and caching work are documented in the prior audit. No profiler, low-end device, battery, memory, or network-impairment measurements were available in this run.
- **Security/privacy:** Sensitive local storage, JWT verification, parameterized SQL, authorization scoping, private object keys, and Android cleartext/backup restrictions were observed in source/configuration. No penetration test, production config check, or external security review was performed.
- **Google Play:** `compileSdk` and `targetSdk` are 36, which meets the current API 36 target for new apps/updates as of 2026-08-31. This does not constitute policy compliance or Play acceptance. Health declaration, privacy URL, Data safety, deletion URL, reviewer access, store graphics/listing, identity, and release signing remain publisher tasks.
- **Build/release:** A signed release bundle was not built. Signing guard correctly requires publisher credentials; do not bypass it. Android physical-device and merged-manifest release verification remain outstanding.

## Verification log

Results below reflect commands actually run for this audit. A started or unavailable check is not a pass.

| Check | Result |
|---|---|
| `flutter analyze --no-pub` | Passed after audit code changes: no issues found. |
| `flutter test --no-pub` | Passed after final dependency and privacy changes: all 179 tests. |
| Focused Flutter health/responsive tests | Passed after removing runtime font loading: 20 tests. No Google Fonts network errors appeared. |
| Focused Flutter auth/privacy tests | Passed: 14 tests; the final policy viewer suite passed after copy corrections. |
| Backend `npm test` | Passed after fixes: 9 test files, 58 tests. |
| Backend lint | Passed after fixes. |
| Backend typecheck | Passed after adding valid 403/410 statuses. |
| Backend npm audit | Passed: zero vulnerabilities after non-forced lockfile updates. |
| Root npm audit | Full audit remains at 6 vulnerabilities (1 high, 4 moderate, 1 low) in the Neon CLI developer tool tree; `npm audit --omit=dev` reports zero. |
| Root npm build / auth bridge build | Passed. |
| Android release AAB | Attempted and intentionally blocked: publisher-owned signing credentials are absent. No artifact was produced. |
| Android network policy script | Passed: main/release denies cleartext; debug-only local HTTP override is present. |
| Physical device / Play Console / live production | Not run; requires publisher-controlled accounts/devices/services. |

The first Flutter run logged Google Fonts network-load errors despite ending with all tests passed. The theme and social sign-in label now use platform sans-serif and serif styles, and `google_fonts` was removed from the Flutter manifest/lockfile. The final full Flutter run passed all 179 tests without Google Fonts network errors.

## Play policy sources checked

- [Target API level requirements](https://support.google.com/googleplay/android-developer/answer/11926878): new apps and updates must target API 36 or higher starting 2026-08-31.
- [Health and medical apps policy](https://support.google.com/googleplay/android-developer/answer/18265346): health declaration, privacy disclosure, health disclaimer, and professional-care reminder requirements.
- [Account deletion and user data policy](https://support.google.com/googleplay/android-developer/answer/10144311): when account creation is offered, provide in-app and external deletion initiation and delete associated account data.
- [Prepare your app for review](https://support.google.com/googleplay/android-developer/answer/9859455): privacy-policy and App content declarations.

## Release decision

**Not ready for Google Play submission.** Close all Critical and High findings, complete the Play Console declarations from verified behavior, run hosted CI, build and inspect a signed AAB using publisher-controlled credentials, and complete physical-device acceptance before upload.
