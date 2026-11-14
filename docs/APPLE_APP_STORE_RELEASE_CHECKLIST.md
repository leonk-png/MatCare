# Apple App Store release checklist

Status: **Not ready to submit.** An iOS archive cannot be produced or validated in this Windows environment; archive and signing steps require macOS with Xcode and owner credentials.

## Developer and app identity

- [ ] Confirm the publisher's Apple Developer Program membership, legal entity, contact, and App Store Connect access.
- [ ] Replace `com.example.flutterApplication2` with the publisher-owned bundle identifier before creating the App Store Connect record.
- [ ] Set the final MatCare display name, icon, version/build number, screenshots, and localization metadata.
- [ ] Confirm signing team, certificates, provisioning profiles, and capabilities in the publisher's Apple account.

## iOS implementation and archive

- [ ] Configure and verify production Auth/API/provider endpoints and secrets; no development URLs or debug-only paths in the release archive.
- [ ] Review location, notification, photo/file, and any future permission usage descriptions against actual runtime behavior.
- [ ] Confirm privacy copy explains that app health records use this-device Keychain items and are not restored to a replacement iPhone automatically; test migration from existing preferences and the JSON export/cancel/delete paths on a physical iPhone.
- [ ] Review background modes and remove any capability not used by the release feature set.
- [ ] Build/archive and validate on a supported macOS/Xcode runner. Test on physical iPhones/iPads and supported iOS versions.
- [ ] Build uploads with Xcode 26 or later and the iOS 26 SDK or later, required for App Store Connect uploads since April 28, 2026 ([Apple SDK requirements](https://developer.apple.com/news/upcoming-requirements/)). Apple lists Xcode 27 and the iOS 27 SDK as the next minimum starting April 2027 ([submission requirements](https://developer.apple.com/app-store/submitting/)); recheck the required SDK when preparing the upload.
- [ ] Verify universal links, push/APNs, OAuth callback URLs, sign-in/session expiration, uploads/downloads, deletion, and offline recovery if those features are enabled.

## App Review and privacy metadata

- [x] Add an app privacy manifest declaring first-party `UserDefaults` use (`CA92.1`) and no tracking. Recheck the reason against actual shipped code whenever persistence changes.
- [ ] On macOS, archive the app and inspect Xcode's aggregated privacy report, including embedded SDK manifests and data sent to third-party services. Complete App Store Connect privacy disclosures from that verified inventory.
- [ ] Publish and link a privacy policy in-app and in App Store Connect.
- [ ] Complete App Privacy details from the shipped binaries, SDK behavior, and actual server data flows.
- [ ] If accounts can be created, provide an in-app account deletion initiation path and verify deletion of associated personal data.
- [ ] Complete the current age-rating questionnaire, export compliance/encryption questions, content rights, health declarations, support/privacy contact, and reviewer notes.
- [ ] Answer the Shared Location and Dating and Relationships content-descriptor questions in App Store Connect. Apple requires all apps to complete these descriptors by January 12, 2027; answer Shared Location based on whether this release shares a person's real-world location with others.
- [ ] Provide a review account only if a protected feature requires it; store test credentials securely and rotate after review.
- [ ] Ensure listing and screenshots make no unsupported medical, clinical, emergency-response, privacy, or facility-availability claims.

## Release operations

- [ ] Complete clinical, privacy, security, and jurisdictional legal review.
- [ ] Run release-candidate acceptance tests with actual device permissions and real production-like services.
- [ ] Record archive/signing and upload results. Do not claim App Store approval until Apple's review is complete.
- [ ] Obtain explicit product-owner approval before submission or phased release.
