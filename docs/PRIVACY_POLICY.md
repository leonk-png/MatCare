# MatCare Privacy Policy — Draft for Owner Review

**Do not publish until the publisher fills in the contact details, confirms the enabled release features and retention practices, and hosts this policy at a public URL.**
Last reviewed: 11 December 2026

MatCare helps users organize pregnancy and maternal health information. This policy describes the behavior visible in the repository. Some services are conditional on sign-in, build configuration, permissions, and provider configuration; the production release must be checked against this draft before publication.

## Information stored on your device

MatCare stores profile, pregnancy, health-tracker, emergency-contact, appointment, checklist, diary, and related local records in secure device storage: Android Keystore-backed storage or Apple Keychain. Local records remain available when the network is unavailable. Android app backup is disabled; Apple Keychain entries use device-only accessibility. Removing the app or changing devices may remove access to local data.

Settings can create a password-encrypted backup of local records. The backup password is required to restore it and cannot be recovered by MatCare. The backup is saved where the user chooses and is not an account cloud backup. Account-linked cloud documents are not included in the local backup.

## Optional account and cloud services

MatCare supports Clerk sign-in in configured builds. Account creation, social sign-in, and account deletion are controlled by release configuration. They are disabled by default in the release workflow unless the publisher explicitly enables them.

When a user signs in and the API is configured, MatCare can store the pregnancy profile and weight with the user's MatCare account. Local health trackers are not all automatically synchronized. Medical documents a user uploads are stored in private account-linked Cloudflare R2 storage, with metadata in the MatCare database. Partner links and sharing permissions are stored with the account. A partner dashboard is authorized by the account owner's approved sharing settings; the owner can revoke a link.

Account deletion is available in Settings only when enabled and configured for that build. The flow requests deletion of MatCare account data and uploaded documents, local MatCare data, and the Clerk identity. It can fail partway and provides a retry path. Production deletion, provider cleanup, subscription handling, retention exceptions, and an external deletion-request URL have not been verified for this release. The publisher must resolve these before enabling account creation or submitting a build that allows account-linked data.

## Network features and providers

- **Authentication:** Clerk processes sign-in and session information in configured builds.
- **Profile sync and account data:** MatCare's Cloudflare Worker API and Neon PostgreSQL process account-linked profile, weight, partner-link, and sharing-permission data when those features are enabled.
- **Medical documents:** Uploaded documents are sent to the MatCare API and stored in private Cloudflare R2 storage. Users can delete individual documents in Health when signed in.
- **AI Care and meal scanning:** After the in-app disclosure and user action, prompts or submitted meal images are sent through MatCare's Cloudflare Worker to Google Gemini to generate a response or estimate. Do not submit information you do not want processed by these services. Do not rely on AI responses as medical advice.
- **Care locator:** Map tiles are loaded from OpenFreeMap, which receives the visible map area and ordinary network connection metadata. Facility searches send a rounded map center to MatCare's API, which queries OpenStreetMap data. Route previews send start and destination coordinates to the public OSRM service. GPS is requested only after the user asks to use their current location.
- **Facility reports:** A report about a MatCare-curated listing sends the listing, issue category, and the description the user enters to MatCare's review queue. Do not include personal or health information in the description.
- **Push notifications:** If the user enables notifications and the service is configured, a device token and notification preferences are sent to MatCare and Firebase Cloud Messaging. Notifications should not contain sensitive health details.

Network providers may process standard connection information such as IP address, request timing, and device/service metadata. The app does not intentionally attach a full health history to care-locator requests. Provider retention and processing are governed by their applicable terms and configuration; the publisher must verify those terms and settings before release.

## Use and sharing

MatCare uses information to provide local tracking, authentication, account sync, document storage, partner sharing authorized by the account owner, AI responses requested by the user, facility search, and user-selected notifications. MatCare does not sell personal or health data. It shares information with the service providers listed above only as needed to deliver configured features and as described in this policy.

## Security and retention

Sensitive local records use secure platform storage. Worker routes verify authentication and scope private database operations to the authenticated user. Uploaded documents use private object storage and account-scoped access. These code controls do not guarantee that a device, provider, or account is free from compromise.

Local records remain until the user deletes them, removes the app, or restores another backup. Cloud account data is retained until deleted through the configured account flow or otherwise handled under a publisher-defined retention requirement. The publisher must specify any legal or operational retention exceptions before publication. Failed cloud deletion may require retrying the deletion flow.

## Your controls

- Use Settings to create or restore a password-encrypted local backup or delete on-device MatCare data.
- Manage location and notification permissions through the device settings.
- Review the AI disclosure before sending a prompt or meal image.
- Use Health to delete individual uploaded medical documents when signed in.
- Use account deletion in Settings only if the option is enabled for the current build. The publisher must provide a public web deletion-request URL where required by Google Play.

## Health notice

MatCare is not a medical device and does not diagnose, treat, cure, or prevent any medical condition. Consult a healthcare professional for medical advice, diagnosis, or treatment. MatCare does not replace professional care or emergency services.

## Contact

- **Legal developer/publisher:** [Publisher must provide the legal entity name]
- **Privacy contact:** [Publisher must provide a monitored contact address]
- **Public privacy-policy URL:** [Publisher must provide and verify an active, publicly accessible URL]
- **Data deletion request URL:** [Publisher must provide where required]
