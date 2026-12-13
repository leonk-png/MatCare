# MatCare Cleanup Report

Date: 2026-12-12  
Branch: `cleanup-audit-2026-12-12`  
Starting commit: `14673b524a156f5043df75eec631847ca025120a`

## Results

- Non-ignored source inventory before adding these reports: **311 files**, **9,690,201 bytes**. Final inventory including both reports: **313 files**, **9,700,603 bytes**. Both measurements exclude ignored build/dependency output such as `build/`, `.dart_tool/`, and `node_modules/`. The regenerated Flutter test outputs currently occupy 100,578,583 bytes under `build/`; installed `node_modules/` is also excluded.
- Source files removed: **0**. `flutter clean` removed **3,282 generated files / 2,766,456,914 bytes** from `build/`; the later full test run regenerated 17 files / 100,578,583 bytes there. Net reduction: **3,265 generated files / 2,665,878,331 bytes**.
- Deleted path set: all **3,282 files formerly under `build/**`**, generated Flutter/Android/web outputs and test caches. An individual file manifest was not captured before the clean; `CLEANUP_AUDIT.md` documents this limit. No paths outside that generated directory were removed.
- Images removed: **0**.
- Duplicate asset files removed: **0**. Exact-content duplicates were found, but every copy is referenced by a platform catalog or manifest; details are in `CLEANUP_AUDIT.md`.
- Dependencies removed or upgraded: **0**.
- Dead code sections removed: **0**. No dead code was established with enough certainty to safely edit during this cleanup.
- Existing user changes preserved: **all**. The starting worktree was already modified; the tracked diff snapshot is at `%TEMP%\\matcare-before-cleanup.patch`.
- Database/patient records changed: **none**.

No source removals or performance-related code changes were supported by evidence in this audit, so no runtime performance gain is claimed. The 1.56 MB generated Clerk bridge bundle is loaded by the web app and built from its source; assess it with a web performance trace before attempting lazy loading or replacement.

## Validation

- `npm run build` (root TypeScript): **passed**.
- `npm --prefix backend test`: **passed**, 60 tests across 10 files.
- `npm --prefix backend run lint`: **passed**.
- `npm --prefix backend run typecheck`: **passed**, including Wrangler type generation.
- `flutter analyze`: **passed**, no issues found.
- `flutter test`: **passed**, 185 tests.
- `flutter clean`: **removed `build/` outputs**. Flutter reported that locked `.dart_tool/` files could not be fully removed; `flutter pub get` regenerated package metadata successfully.
- `git diff --check`: **passed** before this report was added.
- Android/web builds and end-to-end device workflows were not run in this cleanup. The pre-existing `docs/AUDIT_2026-12-12.md` records prior build results and release risks; it does not substitute for physical-device or live-service verification.

The sandbox initially blocked Node child processes (`spawn EPERM`), and the first Flutter attempts stalled without output. The Worker checks and Flutter analysis/tests were rerun with elevated execution and passed.

## Security and release findings

No credentials or private key material were intentionally inspected or changed. Environment templates, signing templates, auth configuration, security rules, and all database migrations were retained. The existing audit document records unresolved production configuration and release readiness concerns, including a public API host identifying as development, blank production auth settings, missing publisher signing inputs, unconfigured push credentials, and lack of live integration/device validation. This cleanup did not deploy or alter external services.

## Preserved candidates and recommendations

- `auth-screen-ref.png` has no repository references but its purpose is uncertain; keep it until its owner confirms it is disposable.
- Identical icon and launch image bytes remain at every catalog/manifest path that requires them.
- Measure the Clerk bridge's contribution to web startup before changing its load strategy.
- Consider compressing the large onboarding background and root logo only after checking their pixel dimensions and visual quality on target devices.
- No cleanup is claimed for the pre-existing, user-modified source files. Their changes remain the user's work and were not staged or reverted.
