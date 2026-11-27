# MatCare Privacy Policy

**Effective Date:** November 27, 2026  
**Last Updated:** November 27, 2026

Welcome to **MatCare** ("we," "our," or "us"). MatCare is a privacy-first maternal wellness companion designed to help expectant mothers and families organize pregnancy milestones, track vital health records, scan meal nutrition, find verified healthcare facilities, and access helpful educational guidance.

We believe maternal and pregnancy data is among the most sensitive personal data that exists. That is why **MatCare is engineered with a strict on-device privacy architecture:** your sensitive health logs stay encrypted on your device and are never sold, rented, or collected into a central surveillance database.

This Privacy Policy explains how MatCare handles information across our mobile applications (Android and iOS) and web services.

---

## 1. Summary of Core Privacy Principles

* **On-Device First:** Your profile, pregnancy timeline, health logs (blood pressure, weight, kick counter, contractions, symptoms, mood), appointments, medications, and nutrition history are stored locally on your device, protected by hardware-backed encryption (Android Keystore / Apple Keychain).
* **No Mandatory Cloud Account:** In our primary mobile release, no account creation, email sign-up, or password is required. You can use all core tracking features completely offline and anonymously.
* **No Sale of Health Data:** We never sell, monetize, broker, or trade your personal or health data.
* **Stateless, Anonymous Network Features:** When you interact with AI features (educational questions, meal calorie scanning) or care locator maps, requests are routed through a stateless proxy without personal identifiers or health histories attached.
* **Complete User Control:** You can export your data at any time in standard JSON format, or permanently erase all local records with a single tap in Settings.

---

## 2. Information We Collect and Process

### A. Information Stored Exclusively On Your Device
When you use MatCare, you may enter details about your pregnancy and health journey. **This data remains stored locally on your device:**
* **Maternal Profile & Dating:** Due date, gestational age, pregnancy timeline, and blood type.
* **Health Trackers & Metrics:** Blood pressure readings, weight entries, kick counts, contraction records, symptoms, and mood entries.
* **Care Management:** Prenatal appointment dates, reminders, and medication schedules.
* **Nutrition Logs:** Food scans, meal descriptions, and estimated nutrient breakdown.
* **Emergency Contacts:** Name and telephone number of your chosen trusted emergency contact.

*Encryption details:* On Android, sensitive data is protected using Android Keystore with AES-256-GCM encryption. On iOS, data is stored in the secure Apple Keychain configured with non-migrating attributes.

### B. Information Processed via Stateless Proxies (Anonymous Features)
When you choose to use network-enabled features, minimal transient data is processed to deliver the service:
1. **AI Care Educational Companion:**
   * When you ask pregnancy education questions, your prompt is sent through MatCare’s secure Cloudflare Worker proxy to Google Gemini API.
   * *Protection:* Your request is anonymized. No user profile, medical history, or identifying information is transmitted. Responses are strictly educational and non-prescriptive.
2. **Calorie & Meal Vision Scanner:**
   * When you capture or upload a meal photo, the image is transmitted through the secure proxy to Google Gemini Vision to estimate maternal nutrients (calories, iron, folate, protein).
   * Images are processed transiently in memory to generate the estimate and are not stored in a persistent cloud gallery or used to train third-party models. An offline estimation mode is also supported.
3. **Care Locator & Mapping:**
   * *Map Tiles:* Vector map tiles are loaded directly from OpenFreeMap, which receives the bounding box of your visible map area and your IP address.
   * *Facility Searches:* Facility queries send a rounded map coordinate to MatCare's API, which queries OpenStreetMap/Overpass data.
   * *Route Previews:* Turn-by-turn route previews transmit start and destination coordinates to the public Open Source Routing Machine (OSRM) service.
   * None of these map requests contain your personal profile or health logs.
4. **Community Facility Issue Reports:**
   * If you report incorrect facility listings, the report (facility name, category, and your written description) is submitted to our review queue. Users are instructed never to include personal health data in reports.

### C. Device Permissions
MatCare only requests permissions when necessary for specific user-initiated actions:
* **Location (Precise or Approximate):** Used solely on the Care Locator screen when you tap "Locate Me" to display nearby clinics, hospitals, and pharmacies. Location coordinates are never logged or tracked in the background.
* **Camera & Photo Library:** Used only when you use the Calorie Scanner to photograph a meal.
* **Notifications (Push Notifications):** If you opt-in to appointment or milestone reminders, a Firebase Cloud Messaging (FCM) installation token is generated. On native builds, auto-initialization is disabled by default until you grant explicit consent. Notifications never display sensitive health diagnostics.

---

## 3. How We Use Information

We use processed information solely to:
* Provide core maternal tracking and wellness calculation tools.
* Deliver localized educational answers and nutrition estimates upon user request.
* Display nearby healthcare providers, maternal centers, and emergency hotlines.
* Generate automated reminders for prenatal appointments and hydration when enabled.
* Ensure application stability, crash diagnostics, and security.

---

## 4. Third-Party Service Providers

We strictly vet all third-party services to ensure privacy compliance:
* **Cloudflare:** Acts as a secure, stateless proxy and edge API gateway.
* **Google Gemini API:** Provides AI-assisted educational query responses and visual food nutrition estimation.
* **OpenFreeMap, OpenStreetMap & OSRM:** Provide open-source map rendering, healthcare facility listings, and routing.
* **Google Firebase Cloud Messaging (Optional):** Delivers push notifications if explicitly enabled by the user.
* **Clerk (Web builds only):** Authentication provider utilized only when optional web accounts are activated.

We do not allow any third-party SDKs to scrape device data, build advertising profiles, or track users across unrelated applications.

---

## 5. Medical Disclaimer

**MatCare is an informational wellness companion, NOT a certified medical device.**  
* MatCare does not diagnose, treat, cure, or prevent any disease or pregnancy complication.
* The content provided by the app, including AI Care responses and weekly milestones, is intended for general educational purposes only and cannot substitute for clinical judgment.
* Always consult your obstetrician, gynecologist, midwife, or licensed physician regarding any health condition or treatment plan.
* In case of severe symptoms (e.g., vaginal bleeding, severe abdominal pain, sudden vision changes, decreased fetal movement) or a medical emergency, immediately contact emergency services (in Kenya: 999, 112, 911, or 922 ambulance dispatch) or visit the nearest hospital emergency department.

---

## 6. Data Retention and Deletion

* **On-Device Data:** Because your health records live on your device, they persist until you uninstall the app or tap **"Delete on-device MatCare data"** in Settings. This action permanently deletes all Keystore/Keychain records and preferences.
* **Encrypted Backups:** You can generate an encrypted backup file secured with your own password. We have no access to your password or backup files and cannot recover lost passwords.
* **Cloud Data Deletion:** If you use optional web account features, you can trigger immediate account deletion via Settings > Delete Account, which permanently wipes any cloud-associated records.

---

## 7. Your Rights (GDPR, CCPA/CPRA, Kenya Data Protection Act)

Depending on your jurisdiction, you have the right to:
1. **Access & Portability:** Export a full, human-readable JSON file of all stored data at any time via Settings > Create Encrypted / Clear Backup.
2. **Rectification:** Update or edit any profile or health metric directly within the app.
3. **Erasure ("Right to Be Forgotten"):** Wipe all stored records immediately via Settings.
4. **Restriction of Processing:** Withdraw consent for push notifications, location access, or AI services at any time via device settings.
5. **No Sale / Non-Discrimination:** We do not sell personal information. Exercising your privacy rights will never degrade your access to core features.

---

## 8. Children's Privacy

MatCare is designed for expectant parents and individuals of legal age (18 years or older, or the age of majority in your jurisdiction). We do not knowingly solicit or collect personal information from children under the age of 13 (or under 16 in the European Union).

---

## 9. Changes to This Privacy Policy

We may update this Privacy Policy from time to time to reflect changes in our practices or regulatory standards. If significant changes occur, we will post an in-app notice and update the "Last Updated" date at the top of this document.

---

## 10. Contact Us

If you have questions, privacy concerns, or requests regarding this Privacy Policy, please contact our Data Protection Officer:

* **Email:** privacy@matcare.org (or support@matcare.org)
* **Website:** https://matcare.org
* **Developer/Entity:** MatCare Health
