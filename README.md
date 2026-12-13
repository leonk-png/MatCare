<p align="center">
  <img src="logo.png" alt="MatCare Logo" width="120" />
</p>

<h1 align="center">MatCare</h1>

<p align="center">
  <strong>Privacy-first pregnancy companion for every trimester — and beyond.</strong><br/>
  Built with Flutter · Local-first tracking · Optional account and cloud features
</p>

<p align="center">
  <img src="https://img.shields.io/badge/Flutter-3.x-02569B?logo=flutter" alt="Flutter"/>
  <img src="https://img.shields.io/badge/Dart-3.x-0175C2?logo=dart" alt="Dart"/>
  <img src="https://img.shields.io/badge/Android-APK-3DDC84?logo=android" alt="Android"/>
  <img src="https://img.shields.io/badge/Platform-Web%20%7C%20Android%20%7C%20iOS-lightgrey" alt="Platforms"/>
  <img src="https://img.shields.io/badge/License-Proprietary-red" alt="License"/>
</p>

---

## What is MatCare?

MatCare is a maternal health app designed to accompany a mother through every stage of her pregnancy journey — from the first trimester through postpartum recovery. All personal health data lives exclusively on the device, encrypted by the hardware security module. No sign-up. No cloud backup. No surveillance.

> **Medical disclaimer:** MatCare is not a medical device and does not diagnose, treat, or replace professional medical advice. Always consult a qualified obstetrician, midwife, or doctor for clinical care. In any emergency, call your local emergency services immediately.

---

## ✨ Features

### 🤰 Pregnancy Journey
- **Week-by-week timeline** — Visual pregnancy progress from conception to birth, showing baby size, developmental milestones, and trimester stages based on your due date.
- **Clinical trimester checklist** — ACOG-aligned screening reminders (blood tests, anatomy scans, GDM screen, Group B Strep, etc.) with PDF export for your provider visit.
- **Companion view** — Share a read-only snapshot of your journey with your partner or support person.

### 🥗 Maternal Nutrition Scanner
- **Snap a meal, get a nourishment breakdown** — Uses the camera to identify food and return pregnancy-tailored nutrition data with an offline fallback.
- **Dynamic trimester calorie goals** — +0 kcal (T1), +340 kcal (T2), +450 kcal (T3) above your pre-pregnancy baseline — framed as nourishment, not restriction.
- **Critical micronutrient tracking** — Folate/Folic Acid, Iron, Calcium, Choline, and DHA/Omega-3 with daily targets and progress indicators.
- **Food safety lookup** — Searchable database of foods to avoid or limit during pregnancy.

### 💓 Health Tracking
- **Contraction timer with 5-1-1 Rule** — Tracks frequency, duration, and interval. Displays a prominent alert when contractions meet the ACOG 5-1-1 guideline (5 min apart, 1 min long, for 1 hour) with direct call-to-triage shortcut.
- **Kick counter (ACOG Count-to-10)** — Logs fetal movements toward the 10-movement target within 2 hours. Prompts with cold-water / left-side advice if movement is low, and advises contacting a provider.
- **Blood pressure, weight & symptoms log** — Timestamped entries with trend history.
- **Appointment organizer** — Save, view, and prepare for upcoming prenatal visits.
- **Medication log** — Track medications and supplements throughout pregnancy.

### 🧠 AI Care Assistant
- **Gemini-powered maternal education** — Non-prescriptive guidance on common pregnancy questions, powered by Google Gemini (runs through a secure Cloudflare Worker; your Gemini key never reaches the device).
- **Optional profile context** — Profile details are excluded by default. You can review and explicitly share selected pregnancy context with Gemini.
- **Emergency triage escalation** — When an urgent keyword is detected (vaginal bleeding, severe epigastric pain, visual disturbances, leaking amniotic fluid, severe cramping), the assistant presents dual 1-tap buttons: **Call 911** and **Open SOS Screen**.

### 📋 Birth Plan Builder
- **Modular questionnaire** — Toggle preferences across Labor, Pain Management (epidural, nitrous oxide, natural, water birth), Delivery (delayed cord clamping, skin-to-skin), and Newborn Care (vitamin K, eye ointment, breastfeeding).
- **Printable PDF export** — Clean, shareable birth plan sheet ready for the hospital bag.

### 🌸 Postpartum ("Fourth Trimester") Mode
- **EPDS check-ins** — Edinburgh Postnatal Depression Scale screening with supportive follow-up prompts.
- **Recovery log** — Track lochia, incision healing, and pelvic floor recovery.
- **Newborn tracker** — Breast/bottle/pump feeding sessions and diaper log.

### 🏥 Find Care (initial supported market: Kenya)
- **Map-based care directory** — Search OpenStreetMap-based listings where available. Kenya has a limited offline curated directory; coverage varies and facility details should be confirmed directly.
- **Emergency hotlines** — Kenya-specific numbers (999, 112, 911, 922 ambulance dispatch) are labeled for Kenya; outside Kenya, use local emergency services. App language options are English and Kiswahili.

See [country and language coverage](docs/GLOBAL_COVERAGE.md) for supported-market limits and expansion requirements.

### 🔐 Privacy & Security
- **Local-first tracking** — Core pregnancy and health tracking works on-device without an account. Account sync and selected sharing features require sign-in and network access.
- **Protected local storage** — Sensitive local preferences use platform secure storage; other app preferences use the platform preferences store.
- **Explicit external AI context** — Chat messages and recent conversation history are sent to Gemini through the Worker after consent. Profile context is excluded unless enabled in the chat controls.
- **Patient-controlled summary sharing** — Health summary links contain a revocable bearer token and only include the data categories selected by the patient.
- **Full data export** — Export a complete JSON backup to your device storage at any time from Settings.
- **Anonymous network calls** — Care Locator, AI Care, and Calorie Scanner requests pass through a stateless proxy; no identity or health history is attached.

---

## 🏗️ Architecture

```
┌─────────────────────────────────────────────────────┐
│                    Flutter App                       │
│  ┌──────────┐  ┌──────────┐  ┌────────────────────┐ │
│  │ Screens  │  │ Services │  │  Local Encrypted   │ │
│  │ (UI)     │→ │ (Logic)  │→ │  Storage           │ │
│  └──────────┘  └──────────┘  │  (SharedPrefs +    │ │
│                               │   SecureStorage)   │ │
│                               └────────────────────┘ │
└───────────────────┬─────────────────────────────────┘
                    │ HTTPS (route-specific public or authenticated access)
         ┌──────────▼──────────┐
         │  Cloudflare Worker  │
         │  - Auth middleware  │
         │  - Rate limiting    │
         │  - Gemini API proxy │
         │  - R2 file storage  │
         └──────────┬──────────┘
                    │
         ┌──────────▼──────────┐
         │   Neon PostgreSQL   │
         │   (health records   │
         │    metadata)        │
         └─────────────────────┘
```

**Key packages:** `flutter_map`, `geolocator`, `pdf`, `printing`, `firebase_messaging`, `flutter_secure_storage`, `cryptography`, `image_picker`, `url_launcher`

---

## 🚀 Getting Started

### Prerequisites

| Tool | Version |
|---|---|
| Flutter SDK | ≥ 3.13.5 |
| Dart SDK | ≥ 3.x |
| JDK (Android builds) | 21 (Temurin recommended) |
| Node.js (backend) | ≥ 18 |

### 1. Clone & install

```powershell
git clone https://github.com/leonk-png/MatCare.git
cd MatCare
flutter pub get
```

### 2. Run (Web — with auth)

Copy `.env.local.example` to `.env.local` and fill in your Clerk publishable key and provider flags, then:

```powershell
.\scripts\run_flutter.ps1 -Device chrome
```

Or select **MatCare (Chrome, Clerk)** from the VS Code Run & Debug panel.

### 3. Run (Android / iOS — no auth required)

```powershell
flutter run                    # connected device
flutter run -d <device-id>    # specific device
```

Local health tracking works without account configuration. AI Care uses an anonymous, rate-limited Worker endpoint after consent; profile details are excluded by default. Account sync, partner sharing, and cloud health records require a configured identity provider and signed-in session.

### 4. Build a signed Android release

```powershell
# 1. Use the publisher's existing Play upload key for updates. Generate a new
#    key only for a new app and under the publisher's credential process.
keytool -genkeypair -v -keystore android/matcare-release.jks `
  -alias matcare-release-key -keyalg RSA -keysize 2048 -validity 10000

# 2. Copy android/key.properties.example to android/key.properties, then set
#    its keyAlias, passwords, and storeFile to match the keystore.
#    Keep both files backed up securely and outside source control.

# 3. Build the Play upload bundle and verify its signature.
flutter build appbundle --release
jarsigner -verify -verbose build/app/outputs/bundle/release/app-release.aab
```

`android/key.properties` and `android/*.jks` are gitignored. Never commit or
paste their contents into chat or issue trackers. For GitHub Actions, configure
`ANDROID_KEYSTORE_BASE64`, `ANDROID_KEY_ALIAS`, `ANDROID_KEY_PASSWORD`, and
`ANDROID_STORE_PASSWORD` as protected repository or environment secrets. The
release workflow also requires a live `CLERK_PUBLISHABLE_KEY`. Keep an encrypted
backup of the publisher's upload key; losing it complicates future updates.

---

## 🔧 Backend Setup

The `backend/` package is a Cloudflare Worker that provides:
- Authenticated Gemini AI proxy (`POST /api/ai/chat`)
- Private health record storage via Cloudflare R2
- Public care-locator routes (no auth required)
- Neon PostgreSQL for user/record metadata

```powershell
npm --prefix backend ci          # install Worker dependencies
npm run dev                      # local Worker on 127.0.0.1:8787
npm run dev:neon                 # Neon dev CLI (run root npm ci first)
```

See [`backend/README.md`](backend/README.md), [`docs/PHASE_5_PROGRESS.md`](docs/PHASE_5_PROGRESS.md), and [`docs/PHASE_6_PROGRESS.md`](docs/PHASE_6_PROGRESS.md) for full setup instructions.

---

## 🧪 Testing

```powershell
flutter test                                   # full test suite (163 tests)
flutter test test/clinical_improvements_test.dart   # clinical feature tests
flutter test test/health_screen_test.dart           # contraction/kick counter
flutter test test/calorie_scanner_test.dart         # nutrition scanner
flutter analyze                                # static analysis (zero issues)
```

---

## 📁 Project Structure

```
MatCare/
├── lib/
│   ├── screens/            # UI screens
│   │   ├── home_screen.dart
│   │   ├── health_screen.dart          # Contraction timer, kick counter
│   │   ├── calorie_scanner_screen.dart # Maternal nutrition scanner
│   │   ├── ai_care_screen.dart         # Gemini AI assistant
│   │   ├── birth_plan_screen.dart      # Birth plan builder
│   │   ├── postpartum_dashboard_screen.dart
│   │   ├── journey_screen.dart         # Week-by-week timeline
│   │   ├── find_care_screen.dart       # Map care directory
│   │   └── sos_emergency_screen.dart   # Emergency contacts
│   ├── services/           # Business logic & data services
│   ├── models/             # Data models
│   └── config/             # Build & feature flags
├── backend/                # Cloudflare Worker API
├── database/               # Neon PostgreSQL schema
├── docs/                   # Architecture & progress docs
├── test/                   # Flutter unit & widget tests
└── android/ / ios/         # Platform configs
```

---

## 📚 Documentation

| Doc | Description |
|---|---|
| [`docs/CLERK_AUTH.md`](docs/CLERK_AUTH.md) | Clerk JWT template & Worker auth setup |
| [`docs/CARE_LOCATOR.md`](docs/CARE_LOCATOR.md) | Care map data sources & coverage |
| [`docs/PHASE_5_PROGRESS.md`](docs/PHASE_5_PROGRESS.md) | AI Care assistant architecture |
| [`docs/PHASE_6_PROGRESS.md`](docs/PHASE_6_PROGRESS.md) | Health records & R2 storage |
| [`docs/PRIVACY_POLICY.md`](docs/PRIVACY_POLICY.md) | Full privacy policy |
| [`docs/TERMS_OF_SERVICE.md`](docs/TERMS_OF_SERVICE.md) | Terms of service |
| [`docs/GOOGLE_PLAY_RELEASE_CHECKLIST.md`](docs/GOOGLE_PLAY_RELEASE_CHECKLIST.md) | Play Store release checklist |

---

## 🤝 Contributing

This is a private repository. If you have been granted access, please:
1. Create a feature branch from `main`.
2. Run `flutter analyze` and `flutter test` before opening a PR — zero issues required.
3. Never commit secrets, keystores, or `.env.local` files.
4. Clinical claims must reference ACOG, NHS, or WHO guidelines.

---

## ⚖️ License

Proprietary — All rights reserved. © MatCare.
