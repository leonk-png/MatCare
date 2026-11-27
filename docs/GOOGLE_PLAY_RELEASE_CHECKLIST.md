# Google Play release checklist

Status: **Not ready to submit.** Checkboxes are intentionally open until an owner completes and records each item.

## Developer and app identity

- [ ] Create/confirm the publisher's Play Console account and legal entity/contact.
- [x] Replace `com.example.flutter_application_2` with the publisher-owned, reserved application ID (`org.matcare.app`).
- [ ] Set the final app title, icon, screenshots, version name, and a monotonically increasing version code.
- [ ] Review the `MatCare` name and logo for ownership/trademark clearance.

## Android release build

- [ ] Build with JDK 21 (the Android CI job pins Temurin 21); do not rely on an unsupported newer system JDK.
- [ ] Store the release/upload keystore outside source control; supply `android/key.properties` locally or use protected CI secrets.
- [ ] Confirm release tasks fail without publisher signing credentials and never use debug signing; protect and back up the upload key and document rotation/recovery.
- [ ] Keep `compileSdk` and `targetSdk` at API 36 or newer for new apps and updates; API 36 has been required since August 31, 2026 ([Google Play target API requirements](https://support.google.com/googleplay/android-developer/answer/11926878)). Recheck this policy before submission. Test Android 16 edge-to-edge and target-SDK behavior changes on physical devices.
- [ ] Configure production API/Auth/Google/Firebase values; ensure release builds do not use localhost, demo-only claims, or development secrets.
- [ ] Build an Android App Bundle on a supported Linux/macOS/Windows Flutter environment and verify its signature, manifest, package ID, and target SDK in Play Console.
- [ ] Test the release candidate on supported physical devices, including low-memory, denied-permission, offline, and upgrade scenarios.
- [ ] Verify `allowBackup="false"`, backup-rule exclusions, and the cleartext-denying Network Security Configuration in the merged release manifest. Confirm HTTPS-only release networking and backup behavior on supported Android devices, including Android 11, Android 12+ restore, and OEM device-to-device transfer. Tell users local data must be exported manually before moving devices.

## Policy and store metadata

- [ ] Publish and link a public privacy policy in the app and Play Console.
- [ ] Complete the Health apps declaration for the actual health features (including test tracks), Data safety form, target-audience/age answers, content rating, ads declaration, and app access/reviewer instructions.
- [ ] Verify the Play Console developer identity and that the final package name is registered to the publisher for Android developer verification. Google Play may auto-register eligible Play apps; check the Console status.
- [ ] Verify every requested Android permission is needed; provide consent and purpose language for location and notifications.
- [x] Option B confirmed: Mobile v1 operates on-device without user account creation or server-side profiles. Account creation and public deletion URL requirements are N/A for Mobile v1. In-app "Delete on-device data" in Settings provides complete local sanitization.
- [ ] Include the required health-app disclaimer and explicit notice that cloud backup is not present: MatCare is not a medical device and does not diagnose, treat, cure, or prevent any medical condition. Personal notes and health data are stored solely on-device with no cloud backup. Remind users to consult a healthcare professional for medical advice, diagnosis, or treatment.
- [ ] Provide support URL, support email, privacy contact, app description, short description, screenshots, feature graphic, and localized metadata as needed.
- [ ] Do not claim clinical validation, diagnosis, emergency dispatch, continuous monitoring, guaranteed facility availability, or reviewed guidance unless substantiated.

## Operational launch

- [ ] Complete clinical, privacy, security, legal, and incident-response reviews.
- [ ] Verify production migrations, backups/restore, observability, rate limits, secrets, and provider quotas.
- [ ] Run the production release acceptance checklist and record actual test/build results.
- [ ] Submit to an internal/closed test track first; obtain explicit product-owner approval before production rollout.
