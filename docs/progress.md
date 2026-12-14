# HostelMate | Build Progress & Resumable Checklist

Last updated: 2026-12-14

## Stage 1 — Reproduce the Interface & Generate Assets
- [x] Finalize authoritative project specification and engineering invariants
- [x] Inspect all 13 UI reference boards (`01-student-home.png` .. `13-community-web.png`)
- [x] Bundle verified static Inter v4.0 font weights (`400`, `500`, `600`, `700`) and SIL OFL `LICENSE.txt`
- [x] Generate 78 original custom SVG icons (outline + active filled states, zero emoji)
- [x] Generate H-building logo, wordmark, building line art, campus welcome illustration, empty-state SVGs, app launcher/adaptive icons, splash & web favicons
- [x] Generate 17 original food & laundry catalog PNGs (`packages/hostelmate_design_system/assets/catalog/` via `tool/generate_food_laundry_assets.py`), export `HmCatalogAssets` & `HmCatalogImage`, and update `HmSmartImage` for `catalog:<key>` resolution
- [x] Create `docs/ui-map.md`, `docs/asset-catalog.md`, and `docs/license-inventory.md`
- [x] Scaffold monorepo (`packages/hostelmate_design_system`, `apps/hostelmate_app`) with strict `analysis_options.yaml`
- [x] Implement all screens across Boards 01-13 + supporting onboarding/auth/error/empty screens, including itemized Laundry clothing steppers/bag photos (`HmCatalogAssets`), photo-backed Mess Menu/Feedback/Kitchen/Stock/Waste workflows, Community persistence actions, and Warden Laundry queue
- [x] Stage 1 check: `dart format`, `flutter analyze`, widget tests across `360x800`, `390x844`, `430x932`, `768x1024`, `1440x900`

## Stage 2 — Provision Firebase Spark Backend & Implement Real Workflows
- [x] Connect Firebase Spark ($0/month) project (`<FIREBASE_PROJECT_ID>`) with Android (`com.hostelmate.hostelmate_app`) and Web apps
- [x] Provision Firebase Auth + Cloud Firestore + hardened `firestore.rules` & `firestore.indexes.json` (eliminating all legacy SQL/backend code, migrations, and Edge Functions)
- [x] Implement Spark-plan ($0/month) client-side image compression (`ImageCompressionService`, <= 120 KB inline `data:image/jpeg;base64,...`) and `HmSmartImage` renderer
- [x] Implement full 3-layer push notifications (`firebase_messaging`, Web `firebase-messaging-sw.js` + `ServiceWorkerRegistration.showNotification`, Android `POST_NOTIFICATIONS` + `hostelmate_alerts` channel, Firestore real-time inbox + user-scoped offline cache cleared on logout, 15-min cold-start suppression)
- [x] Author Python + FastAPI + scikit-learn meal demand forecast service (`services/meal_forecast/`) querying Firestore REST API with 14-day insufficient-history & baseline MAE gates
- [x] Wire credential-free `.example.*` templates (`firebase_options.example.dart`, `.env.example`, `.firebaserc.example`, `firebase-messaging-sw.example.js`) and gitignore real key files

## Stage 3 — Visual QA, Release Preparation & Handover
- [x] Run `dart format`, `flutter analyze`, `flutter test`, Python forecast unit tests
- [x] Deploy `firestore.rules` and `firestore.indexes.json` to target Firebase project
- [x] Build Flutter Web release and verify Android APK compilation when release artifacts are requested
- [x] Audit fresh install for zero fake data, zero emojis, zero purple hues, zero leaked secrets in tracked files
- [x] Update documentation (`README.md`, `docs/architecture.md`, `docs/firebase-setup.md`, `docs/er-diagram.md`, `docs/role-matrix.md`, `docs/backup-recovery.md`, `docs/ui-map.md`, `docs/asset-catalog.md`, `docs/license-inventory.md`, `docs/visual-qa-review.md`, `docs/industrial-training-report.md`) and CI/CD workflows
- [x] Capture 33 mobile report screenshots (`screenshots/01_welcome.png` .. `33_super_admin_people.png`) against live authenticated Firebase data
- [ ] Remote Web Hosting publish — gated behind explicit deployment authorization (`workflow_dispatch` / `firebase deploy --only hosting`)
