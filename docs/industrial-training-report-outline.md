# HostelMate Industrial Training Report Outline

Based strictly on implemented codebase modules, Firebase Spark ($0/month) backend, hardened Cloud Firestore Security Rules, 3-layer push notification architecture, server-side ML forecast microservice, and automated verification artifacts.

## Chapter 1 — Introduction & Problem Statement
- **Motivation & Scope**: Unify fragmented campus hostel workflows across five operational roles (`Student`, `Warden`, `Maintenance Staff`, `Mess Manager`, `Super Admin`) on Android, Responsive Web, and iOS-compatible Flutter targets.
- **Engineering Constraints**:
  - Zero-seed live database purity: no sample users, demo records, hardcoded credentials, or fabricated charts in production code (`apps/hostelmate_app/lib/`). Test doubles reside solely under `apps/hostelmate_app/test/fakes/`.
  - Strict `$0/month` Firebase Spark-plan operation (zero Blaze-only Cloud Storage or Cloud Functions dependencies).
  - High-contrast accessible light theme (`#00665B` deep teal, `#FAFAFA` background, `#E6F5F1` mint, `#171B20` charcoal, `#F59E0B` amber) with zero emojis and zero purple/violet hues.

## Chapter 2 — System Architecture & Shared Design System
- **Monorepo Topology**:
  - `packages/hostelmate_design_system/`: Shared theme tokens (`HmTheme.light()`), bundled static Inter v4.0 fonts (`400`, `500`, `600`, `700`), 78 custom editable 24x24 SVGs, brand marks, vector line-art illustrations, 17 procedural PNG catalog assets (`HmCatalogAssets` covering 8 laundry clothing items, 4 meal presets, and 5 individual dishes), `HmSmartImage` / `HmCatalogImage`, runtime QR (`qr`) & Code-128 (`barcode`) painters, and adaptive shells.
  - `apps/hostelmate_app/`: Feature-first Clean Architecture (`config/`, `core/firebase/`, `core/models/`, `core/repositories/`, `core/services/`, `core/providers/`, `routing/`, `features/`).
- **Responsive Navigation & Shell Design**:
  - Mobile 4-tab root navigation (`Home`, `Services`, `Inbox`, `Profile`) anchored to Board 01/04/07.
  - Desktop `Super Admin` persistent 224px sidebar (`>= 1100px`) collapsing to a Drawer on tablets/phones (`768x1024`, `390x844`), and role-scoped top-nav bars for `Warden`, `Maintenance Staff`, `Mess Manager`, and Student Bento hubs (`/student/services-hub`, `/student/community-hub`).
- **Declarative Role-Guarded Routing**: `GoRouter` guards enforcing email verification, pending residency approval (`/onboarding/hostel-code`, `/onboarding/pending`), protected Super Admin bootstrap (`/onboarding/setup-organization`), and strict role-path isolation.
- **Domain & End-to-End Operational Workflows**:
  - **Laundry Management**: Itemized clothing breakdown (`itemsBreakdown`) across 8 `HmCatalogAssets` clothing categories with `- / qty / +` steppers, automatic total clothes count, pickup window selection, optional compressed bag photo (`photo_url`), order timeline, `Order Details` modal, and Warden queue advancement (`advanceLaundryOrder`).
  - **Mess & Dining Operations**: Student date strip, meal-type filter, `HmCatalogImage` meal & per-dish thumbnails (`image_url`, `item_photos`), booking cutoff enforcement, `MealFeedbackScreen`, Mess Manager mobile/desktop Kitchen Overview, photo-backed Menu Editor with live preview, categorized Stock List adjustment, Waste Log history, and Diner Check-In.
  - **Community, Fees & Hostel Governance**: Persisted Marketplace bookmarks (`users/{uid}/marketplace_bookmarks`), Lost & Found resolution, Shared Expense settlements, Unicode PDF receipts, leave/gate-pass QR verification, repair work orders with before/after photos, attendance, and 3-second Hold-to-Alert emergency dispatch.

## Chapter 3 — Firebase Spark-Plan Engineering, Security & 3-Layer Push
- **Cloud Firestore Data Model & Defensive Mappers**:
  - 25+ collections (`users`, `bootstrap_tokens`, `organizations`, `hostels`, `hostel_blocks`, `rooms`, `memberships`, `hostel_invite_codes`, `staff_invites`, `repair_requests` + `history`, `leave_requests`, `gate_passes`, `visitor_records`, `attendance_records`, `meal_schedules`, `meal_feedback`, `stock_items`, `waste_logs`, `laundry_orders`, `fee_records`, `fee_receipts`, `notices`, `notifications`, `community_posts`, `marketplace_listings`, `lost_found_items`, `shared_expenses`, `expense_settlements`, `emergency_contacts`, `emergency_alerts`, `audit_events`) indexed via `firestore.indexes.json`.
  - Defensive model deserialization tolerating `Timestamp`/`DateTime`/`int`/ISO-`String` dates and `bool`/`num`/`"true"`/`"false"` booleans.
- **Hardened Firestore Security Rules (`firestore.rules`)**:
  - Account suspension gates (`isActiveAccount` checking `users/{uid}.get('isSuspended', false)` and `accountStatus != 'suspended'`), Custom Claims, and organization/hostel membership checks (`isActiveHostelMember`, `isHostelStaff`, `isOrgStaff`, `isSuperAdmin`).
  - Append-only immutability on `audit_events` and `repair_requests/*/history`; atomic single-use `bootstrap_tokens/{tokenHash}` (SHA-256) and `gate_passes` QR verification preventing replay scans.
- **Spark-Plan ($0/mo) Inline Media Compression**:
  - `ImageCompressionService` resizes uploaded photos to `<= 760px` and iterates JPEG quality `[68, 54, 42, 30]` to stay within `<= 120 KB` (`data:image/jpeg;base64,...`, hard cap `230,000` chars), validated server-side in `firestore.rules` (`size() <= 240000`).
- **3-Layer Push Notification Architecture (`PushNotificationService`)**:
  - Layer 1: Real-time Cloud Firestore `notifications` inbox + user-scoped encrypted offline cache (`FlutterSecureStorage`) cleared on sign-out, with 15-minute cold-start popup suppression.
  - Layer 2: Firebase Cloud Messaging (`firebase_messaging`) token lifecycle stored per device under `users/{uid}/fcm_tokens/{tokenHash}` (deactivated on sign-out).
  - Layer 3: Native Web Service Worker (`web/firebase-messaging-sw.js` using `ServiceWorkerRegistration.showNotification` for desktop/Android Chrome PWA) and Android 13+ `POST_NOTIFICATIONS` + high-importance `hostelmate_alerts` channel (`flutter_local_notifications`).
- **Unicode PDF Fee Receipts**: `ReceiptPdfService` bundles Inter Regular/Bold fonts to generate downloadable/printable A4 payment receipts (`printing` / `pdf`).

## Chapter 4 — Server-Side ML Meal Demand Forecasting
- **FastAPI + scikit-learn Microservice (`services/meal_forecast/app.py`)**:
  - Queries Cloud Firestore REST API using the caller's Firebase ID token (`POST /forecast`).
  - Feature engineering: 7 one-hot day-of-week features, 7-day rolling mean actual diners, and confirmed booking count fed into `Ridge(alpha=1.0)` regression.
  - **Integrity Gates**: Requires `MIN_HISTORY_DAYS = 14` actual historical service days (`insufficient_history` state otherwise) and evaluates validation `model_mae` against a chronological rolling-mean `baseline_mae` (`1.15x` threshold), never substituting confirmed bookings or arbitrary estimates for ML output.

## Chapter 5 — Implementation, Visual QA & Automated Verification
- **Multi-Viewport Visual QA**: Rendered inspections across `360x800`, `390x844`, `430x932`, `768x1024`, and `1440x900` documented in `docs/visual-qa-review.md` and `docs/ui-map.md`.
- **Automated Test Suites**:
  - Flutter tests (`apps/hostelmate_app/test/widget_test.dart`, `visual_qa_test.dart`) using isolated `InMemory` fakes covering onboarding, RBAC, Spark image compression, defensive mappers, PDF generation, and responsive layouts.
  - Python `unittest` suite (`services/meal_forecast/test_forecast.py`) validating the 14-day history gate and Ridge vs. baseline evaluation.
- **CI/CD & Secret Hygiene (`.github/workflows/ci.yml`, `deploy-pages.yml`)**:
  - Automated checks verify zero leaked API keys or tracked Firebase config files (`firebase_options.dart`, `google-services.json`, `.firebaserc`, `firebase-messaging-sw.js`, `.env`), run `dart format`, `flutter analyze`, `flutter test`, `flutter build web --release`, and `unittest`, with Cloudflare Pages / Firebase Hosting deployment gated behind manual `workflow_dispatch` confirmation (`DEPLOY`).

## Chapter 6 — Conclusion & Future Work
- **Delivered Outcomes**: End-to-end Firebase Spark-plan hostel operations platform with custom design system, hardened security rules, 3-layer push notifications, runtime QR/Code-128 credentials, PDF receipts, and gated ML meal forecasting.
- **Remaining Operational / External Steps**: Optional Firebase Console Web Push VAPID key configuration, Android release keystore signing (`key.properties`), and authorized production Hosting/Cloudflare Pages publish.
