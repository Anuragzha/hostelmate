# HostelMate Architecture

## 1. Repository Topology
```text
Industrial-training/
├── analysis_options.yaml                 # Root strict Dart analyzer & lint baseline
├── firebase.json                         # Firestore rules/indexes & Hosting configuration
├── firestore.rules                       # Hardened RBAC, suspension & Spark inline-image rules
├── firestore.indexes.json                # Composite Firestore query indexes
├── packages/hostelmate_design_system/    # Shared tokens, Inter fonts, 78 custom SVGs, 17 catalog PNGs, HmSmartImage, shells
├── apps/hostelmate_app/                  # Unified Android, Web & iOS-compatible Flutter app
│   ├── lib/config/                       # Typed --dart-define AppConfig & URL strategy
│   ├── lib/core/firebase/                # Credential-free Firebase initialization & auth error mapping
│   ├── lib/core/models/                  # Immutable pure Dart domain models + defensive Timestamp/bool mappers
│   ├── lib/core/repositories/            # Abstract interfaces + live Firebase implementations
│   ├── lib/core/services/                # 3-layer FCM push service, Spark image compressor, PDF receipt generator
│   ├── lib/core/providers/               # Riverpod dependency & state providers
│   ├── lib/routing/                      # Role-guarded GoRouter navigation
│   └── lib/features/                     # Feature-first UI (auth, student, inbox, profile, admin, warden, maintenance, mess)
├── services/meal_forecast/               # Python FastAPI + scikit-learn Ridge demand forecast service (Firestore REST)
└── docs/                                 # Firebase setup, UI map, asset/license catalogs, ER diagram, role matrix, QA
```

## 2. Clean Layer Boundaries
- **Design System (`hostelmate_design_system`)**: Zero business logic or backend imports. Bundles static Inter v4.0 `.ttf` weights, 78 editable 24x24 SVGs, vector line-art illustrations, 17 generated PNG catalog assets (`HmCatalogAssets` for laundry clothing and mess meals/dishes), zero-purple `HmTheme.light()`, `HmSmartImage` / `HmCatalogImage` (renders `data:image/...;base64,...`, `catalog:<key>`, bundled assets, and network URLs), runtime QR (`qr`) and Code-128 barcode (`barcode`) painters, and adaptive mobile/sidebar/top-nav shells.
- **Domain & Repositories**: Pure Dart immutable models with defensive mappers (`Timestamp`/`DateTime`/`int`/`String` dates, `bool`/`num`/`"true"` booleans) and `abstract interface class` contracts. Production `lib/` contains zero mock/demo/fallback datasets. Test doubles reside exclusively under `apps/hostelmate_app/test/fakes/`.
- **Firebase Spark ($0/month) Backend Security**:
  - **Authentication & RBAC**: Firebase Auth (Email/Password with verification + password recovery callbacks) combined with Firestore `users/{uid}` suspension checks (`isSuspended` / `accountStatus`), Custom Claims, and `memberships/{uid}` role verification (`student`, `warden`, `maintenance`, `mess_manager`, `super_admin`).
  - **Hardened `firestore.rules`**: Uses `.get('isSuspended', false)` defensive reads, enforces append-only `audit_events` and `repair_requests/*/history`, protects `bootstrap_tokens` and `hostel_invite_codes` against list enumeration, and validates Spark-plan inline image byte budgets (`size() <= 240000`).
  - **Spark-Plan Media Compression**: `ImageCompressionService` resizes uploaded photos to <= 760px and iteratively encodes JPEG (`[68, 54, 42, 30]`) to <= 120 KB `data:image/jpeg;base64,...` URIs stored directly in Firestore without requiring paid Blaze Storage or Cloud Functions.
- **3-Layer Push Notifications**:
  1. **Firestore Real-Time Inbox (`notifications`)** + user-scoped encrypted offline cache (`FlutterSecureStorage`) cleared on sign-out, with 15-minute cold-start popup suppression.
  2. **FCM (`firebase_messaging`)** token registration per user/device under `users/{uid}/fcm_tokens/{tokenHash}` + foreground/background message handlers.
  3. **Native Platform Delivery**: Web Service Worker (`web/firebase-messaging-sw.js`) using `ServiceWorkerRegistration.showNotification` (compatible with Android Chrome PWA) and Android 13+ `POST_NOTIFICATIONS` + high-importance `hostelmate_alerts` notification channel via `flutter_local_notifications`.
- **ML Forecast Isolation**: Meal demand prediction runs server-side in FastAPI (`services/meal_forecast/`), queries Firestore REST API using the caller's Firebase ID token, enforces a 14-day minimum check-in history gate and rolling-mean baseline MAE check, and never substitutes confirmed booking counts or arbitrary estimates.
