# MatCare Cookie & Tracking Technologies Policy

**Effective Date:** November 27, 2026  
**Last Updated:** November 27, 2026

This Cookie & Tracking Technologies Policy ("Cookie Policy") explains how MatCare Health ("we," "us," or "our") uses cookies, local device storage, software development kits (SDKs), and similar technologies when you visit our website, use our web application, or interact with the MatCare mobile app.

We strictly respect your privacy. **We do not deploy cross-site tracking cookies, behavioral ad-targeting pixels, or third-party data broker scripts.**

---

## 1. What Are Cookies and Tracking Technologies?

* **Cookies:** Small text files placed on your browser or device by a website or web app to store preferences, maintain session state, and deliver essential site functionality.
* **Local Storage / Session Storage:** Web browser storage mechanisms (HTML5 `localStorage` and `sessionStorage`) that permit data to be saved locally within your browser without transmitting it back and forth in server request headers.
* **Device Storage & Identifiers:** In native mobile applications, local key-value stores (such as Android Keystore, iOS Keychain, and `SharedPreferences`) store encrypted health records and user settings locally on your physical device.

---

## 2. How and Why We Use These Technologies

We categorize tracking and storage technologies into three distinct tiers:

### Tier 1: Strictly Necessary (Always Active)
These technologies are technically essential to provide you with access to MatCare and cannot be switched off in our systems.
* **Security & Authentication:** Protecting against cross-site request forgery (CSRF), rate-limiting malicious traffic, and securing web login sessions (when using optional Clerk Web Auth).
* **On-Device Encrypted Storage:** Storing your pregnancy timeline, health logs, blood pressure records, and appointments locally on your device.
* **Language & Consent Preferences:** Storing your chosen language (`matcare_language_code`) and your cookie consent decision (`matcare_cookie_consent`).

### Tier 2: Functional & User Preferences (Configurable)
These technologies remember choices you make to provide an enhanced, personalized experience.
* **Onboarding State:** Remembering whether you have completed the initial introductory tutorial.
* **Map Display Cache:** Caching vector map style files to speed up subsequent care facility searches without re-fetching unnecessary data.

### Tier 3: Analytics & Diagnostics (Consent-Required)
These technologies collect anonymous, aggregated metrics about how visitors interact with our website and application.
* **Crash & Performance Diagnostics:** Detecting errors, slow network responses, or unhandled exceptions to improve stability.
* **Aggregated Usage Metrics:** Counting anonymous screen views or feature adoption (e.g., whether users find the emergency SOS button easily).
* **NO Cross-App Tracking:** We never link usage analytics to external advertising identifiers (IDFA/AAID) or sell tracking data.

---

## 3. Detailed Inventory of Cookies and Storage Keys

| Key / Cookie Name | Provider | Tier | Purpose | Duration |
| :--- | :--- | :--- | :--- | :--- |
| `matcare_cookie_consent` | MatCare (Web) | Strictly Necessary | Remembers your Cookie Banner consent preferences (accepted/rejected categories). | 12 months |
| `matcare_language_code` | MatCare | Strictly Necessary | Stores your selected language (e.g., English 'en' or Kiswahili 'sw'). | Persistent |
| `matcare_local_v1_*` | MatCare (Native) | Strictly Necessary | Hardware-encrypted local storage keys for maternal health records in Android Keystore / iOS Keychain. | Persistent (until cleared in Settings) |
| `__clerk_*` / `__client` | Clerk (Web only) | Strictly Necessary (Web Auth) | Manages authentication session tokens if you use the optional web portal. | Session / 30 days |
| `matcare_analytics_consent`| MatCare | Analytics | Records whether you granted explicit opt-in consent for anonymous usage telemetry. | 12 months |
| `matcare_cached_map_tiles` | OpenFreeMap / Browser | Functional | Caches vector map assets to save mobile data bandwidth. | 7 days |

---

## 4. Cookie Banner and Consent Mechanism

Under the General Data Protection Regulation (GDPR), the ePrivacy Directive, the Kenya Data Protection Act, and California Consumer Privacy Act (CCPA/CPRA):
* **Prior Consent for Non-Essential Tracking:** Non-essential functional or analytics cookies/telemetry will NOT load or run on your device until you have given affirmative, explicit opt-in consent via our Cookie Banner.
* **Three Clear Options:** Our Cookie Banner presents users with:
  1. **Accept All:** Grants permission for functional and anonymous analytics technologies.
  2. **Reject Non-Essential:** Immediately blocks all analytics and non-essential tracking, loading only strictly necessary local storage.
  3. **Customize Preferences:** Opens a granular modal where you can individually toggle functional and analytics permissions.
* **Do Not Track & Global Privacy Control (GPC):** Our web platform honors browser-level "Do Not Track" (DNT) and GPC signals automatically by defaulting all non-essential trackers to disabled.

---

## 5. How You Can Manage or Revoke Consent

You are always in control of your preferences:
1. **In-App / On-Site Cookie Preferences:** You can re-open the Cookie Settings banner at any time by clicking "Cookie Settings" in the website footer or navigating to **Settings > Cookie & Tracking Preferences** in the MatCare app.
2. **Browser Cookie Controls:** You can instruct your browser to refuse all cookies or notify you when a cookie is set:
   * [Chrome Cookie Settings](https://support.google.com/chrome/answer/95647)
   * [Firefox Cookie Settings](https://support.mozilla.org/en-US/kb/enhanced-tracking-protection-firefox-desktop)
   * [Safari Cookie Settings](https://support.apple.com/guide/safari/manage-cookies-sfri11471/mac)
3. **Reset On-Device Data:** In the mobile app, tapping **Settings > Delete on-device MatCare data** completely purges all local storage and preference flags from the device.

---

## 6. Updates to This Policy

We may periodically revise this Cookie Policy to reflect new regulatory guidance or updates to our features. Any changes will be posted here with an updated "Effective Date."

---

## 7. Contact Us

If you have questions regarding our use of cookies or tracking technologies, please contact:
* **Email:** privacy@matcare.org
* **Support:** support@matcare.org
* **Entity:** MatCare Health
