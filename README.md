# HostelMate

Cross-platform campus residence, mess operations, maintenance, community, and staff administration platform built with **Flutter**, **Firebase Spark (\$0/month)** (Firebase Authentication, Cloud Firestore, Security Rules, 3-Layer FCM Push Notifications, Hosting), **FastAPI + scikit-learn** (validated Ridge Regression meal demand forecasting), and **Cloudflare Pages**.

## Key Capabilities
- **Five Role-Guarded Portals:** Student, Warden, Maintenance Staff, Mess Manager, and Super Admin with strict `GoRouter` navigation guards and server-side `firestore.rules` enforcement.
- **Multi-Hostel Governance:** Protected SHA-256 single-use Super Admin bootstrap, multi-hostel provisioning (`CBH`, `JBH`), direct student/staff account creation without signing out active admins, password reset links, room occupancy tracking, and immutable audit logs.
- **7-Day Mess & Gated ML Forecasting:** Photo-backed meal schedules & dish thumbnails, booking cutoffs, student feedback, stock & waste logging, and an isolated FastAPI + `Ridge` demand forecaster guarded by a 14-day minimum history gate and rolling-mean baseline check.
- **Laundry, Gate Pass QR, Repairs & Services:** Itemized 8-category clothing laundry picker & timeline, anti-replay QR gate passes, Code-128 Digital Student ID, maintenance work orders with before/after photos, campus marketplace, lost & found, roommate expense splits, Unicode A4 PDF fee receipts, and 3-second hold-to-alert emergency dispatch.
- **\$0/Month Spark-Plan Architecture:** Client-side JPEG compression (`<= 760px`, `<= 120 KB`) validated server-side (`size() <= 240000`) plus 3-layer push delivery (Firestore real-time inbox + FCM tokens + Web Service Worker & Android high-importance channels).

## Repository Structure
- `packages/hostelmate_design_system/` — Design tokens (`HmTheme`), bundled Inter v4.0 SIL OFL fonts, 78 custom SVG icons, 17 procedural food & laundry catalog PNGs (`HmCatalogAssets`), runtime QR/Code-128 painters, `HmSmartImage`, and adaptive mobile/sidebar/top-nav shells.
- `apps/hostelmate_app/` — Unified Flutter application for Android & Web following feature-first Clean Architecture.
- `services/meal_forecast/` — Python FastAPI + scikit-learn meal demand forecasting microservice (`app.py`, `test_forecast.py`).
- `firestore.rules` & `firestore.indexes.json` — Hardened Spark-plan Firestore Security Rules and composite query indexes.
- `firebase.json` & `.firebaserc.example` — Firebase CLI config & template.
- `docs/` — Complete system docs including the full ChatGPT PDF-ready [Industrial Training Report](docs/industrial-training-report.md), [Architecture](docs/architecture.md), [Firebase Setup](docs/firebase-setup.md), [ER Diagram](docs/er-diagram.md), [Role Matrix](docs/role-matrix.md), [UI Map](docs/ui-map.md), [Visual QA Review](docs/visual-qa-review.md), and [Backup & Recovery](docs/backup-recovery.md).
- `screenshots/` — 33 mobile (`390x844`) screen captures rendered from live Firestore data for reporting and visual reference.

## Documentation & Report PDF Generation
To compile a complete Industrial Training / Project Report PDF, refer directly to:
- Full structured report document: [docs/industrial-training-report.md](docs/industrial-training-report.md)
- Screen screenshots gallery: [screenshots/](screenshots/)

## Security & Secret Hygiene
Local credential and environment files are excluded via `.gitignore` and must never be committed:
- `.env` (template: `.env.example`)
- `.firebaserc` (template: `.firebaserc.example`)
- `apps/hostelmate_app/lib/firebase_options.dart` (template: `apps/hostelmate_app/lib/firebase_options.example.dart`)
- `apps/hostelmate_app/web/firebase-messaging-sw.js` (template: `apps/hostelmate_app/web/firebase-messaging-sw.example.js`)
- `apps/hostelmate_app/android/app/google-services.json`, `GoogleService-Info.plist`, Android keystores

## Local Setup & Verification (Windows PowerShell)

### 1. Copy Sanitized Environment Templates
```powershell
Copy-Item .env.example .env
Copy-Item .firebaserc.example .firebaserc
Copy-Item apps\hostelmate_app\lib\firebase_options.example.dart apps\hostelmate_app\lib\firebase_options.dart
Copy-Item apps\hostelmate_app\web\firebase-messaging-sw.example.js apps\hostelmate_app\web\firebase-messaging-sw.js
```
Populate your Firebase project credentials in `.env`, `.firebaserc`, `firebase_options.dart`, and `firebase-messaging-sw.js`.

### 2. Resolve Dependencies, Format & Analyze
```powershell
Push-Location packages\hostelmate_design_system; flutter pub get; flutter analyze --no-pub; Pop-Location
Push-Location apps\hostelmate_app; flutter pub get; flutter analyze --no-pub; Pop-Location
dart format --output=none --set-exit-if-changed packages/hostelmate_design_system/lib apps/hostelmate_app/lib apps/hostelmate_app/test
```

### 3. Run Automated Tests
```powershell
# Flutter widget, security, compression & PDF tests
Push-Location apps\hostelmate_app; flutter test --no-pub; Pop-Location

# Python FastAPI / scikit-learn forecast unit tests
python -m unittest discover -s services\meal_forecast -p "test_*.py" -v
```

### 4. Deploy Firestore Rules & Indexes
```powershell
firebase deploy --only firestore:rules,firestore:indexes --project <YOUR_FIREBASE_PROJECT_ID>
```

### 5. Run Local Meal Forecast Service
```powershell
$env:FIREBASE_PROJECT_ID="<YOUR_FIREBASE_PROJECT_ID>"
uvicorn app:app --app-dir services\meal_forecast --host 127.0.0.1 --port 8000
```

See [docs/firebase-setup.md](docs/firebase-setup.md) for Firebase Console Auth, Web Push VAPID setup, and protected one-time Super Admin bootstrap instructions.
