# HostelMate — Full Industrial Training Report (ChatGPT PDF-Ready Reference)

> **How to generate your PDF directly using ChatGPT:**
> Upload this file (`docs/industrial-training-report.md`) along with selected images from `screenshots/` to ChatGPT and ask:
> *"Format this complete industrial training report into a polished, print-ready A4 PDF using clean academic typography, numbered headings, tables, page headers/footers, and insert the matching figure captions where indicated. Keep every technical detail, file path, metric, and diagram intact."*

---

# FRONT MATTER

## Title Page Template
- **Project Title:** HostelMate — Cross-Platform Campus Residence, Mess Operations, Maintenance & Staff Administration Platform
- **Submitted In Partial Fulfillment Of:** Industrial Training / B.Tech Major Project
- **Student Name:** `[Enter Student Name]`
- **University Roll Number:** `[Enter University Roll Number]`
- **Program / Branch:** `[e.g., B.Tech Computer Science & Engineering]`
- **Batch / Semester:** `[e.g., 2023–2027 / 7th Semester]`
- **Organization / Institution:** `[Enter University / Training Organization Name]`
- **Project Supervisor / Guide:** `[Enter Faculty / Industry Mentor Name]`
- **Submission Date:** December 2026

---

## Abstract
Campus residential facilities routinely depend on disconnected paper registers, manual spreadsheet fee ledgers, unverified notice boards, and ad-hoc messaging groups to coordinate daily hostel operations. This fragmentation introduces delays in leave and gate-pass approvals, untraceable maintenance work orders, substantial mess food wastage, and inconsistent communication between residents and administrators.

**HostelMate** addresses these operational gaps through a unified, cross-platform digital ecosystem built with **Flutter**, **Firebase Spark (\$0/month)** (Firebase Authentication, Cloud Firestore, Firestore Security Rules, Firebase Cloud Messaging), and a companion **Python FastAPI + scikit-learn** meal demand forecasting microservice. Engineered under strict zero-billing cloud constraints, the platform isolates presentation, domain models, repository contracts, and backend drivers in a monorepo (`packages/hostelmate_design_system` and `apps/hostelmate_app`). Media uploads (profile avatars, laundry bag photos, repair before/after evidence, marketplace listings, lost-and-found items) are compressed client-side into `<= 120 KB` inline base64 JPEG payloads enforced by Firestore Security Rules, avoiding paid external object storage. Push alerts operate through a three-layer architecture combining Firestore real-time inboxes, FCM device token routing, and native Web Service Worker / Android notification channels. Mess demand forecasting runs on an isolated FastAPI service using Ridge Regression guarded by a strict 14-day minimum history gate and rolling-mean baseline validation. All workflows across five distinct user roles (**Student**, **Warden**, **Maintenance Staff**, **Mess Manager**, and **Super Admin**) have been verified via automated Flutter widget/unit tests, Python unit tests, GitHub Actions CI checks, and 33 mobile (`390x844`) screen captures backed by live authenticated Firestore records.

---

## List of Abbreviations

| Abbreviation | Full Form |
|---|---|
| APK | Android Package Kit |
| CI/CD | Continuous Integration / Continuous Deployment |
| CSP | Content Security Policy |
| CRUD | Create, Read, Update, Delete |
| ER | Entity-Relationship |
| FCM | Firebase Cloud Messaging |
| JPEG | Joint Photographic Experts Group |
| JSON | JavaScript Object Notation |
| MAE | Mean Absolute Error |
| ML | Machine Learning |
| PDF | Portable Document Format |
| PWA | Progressive Web App |
| QA | Quality Assurance |
| QR | Quick Response (Code) |
| RBAC | Role-Based Access Control |
| REST | Representational State Transfer |
| SHA-256 | Secure Hash Algorithm 256-bit |
| SVG | Scalable Vector Graphics |
| UI/UX | User Interface / User Experience |
| VAPID | Voluntary Application Server Identification |

---

## List of Figures (Captured Application Screens)

All screenshots below are stored in `screenshots/` at repository root, captured at mobile `390x844` viewport (`2x` pixel ratio) using bundled Inter fonts, custom SVG/PNG assets, and live authenticated Firestore snapshot records.

| Figure No. | Caption | Repository File Path |
|---|---|---|
| Fig. 1.1 | Welcome & Campus Onboarding Screen | `screenshots/01_welcome.png` |
| Fig. 1.2 | Institutional Sign-In Screen | `screenshots/02_sign_in.png` |
| Fig. 2.1 | Student Home Dashboard (`Hi, Anurag`, Room `B-115`, Today's Meal, Latest Notice) | `screenshots/03_student_home.png` |
| Fig. 2.2 | Student Services 3x3 Hub | `screenshots/04_student_services.png` |
| Fig. 3.1 | Weekly Mess Menu, Dish Thumbnails & Booking Controls | `screenshots/05_mess_menu.png` |
| Fig. 3.2 | Meal Feedback & Rating Screen | `screenshots/06_meal_feedback.png` |
| Fig. 3.3 | Approved QR Gate Pass Screen | `screenshots/07_gate_pass.png` |
| Fig. 3.4 | Digital Student ID with Runtime Code-128 Barcode | `screenshots/08_digital_id.png` |
| Fig. 3.5 | Laundry Order Tracking Timeline & Clothing Breakdown | `screenshots/09_laundry_tracking.png` |
| Fig. 3.6 | New Laundry Pickup Sheet with Clothing Item Steppers & Photos | `screenshots/10_laundry_clothing_options.png` |
| Fig. 3.7 | Real-Time Inbox (Notices & Approval Updates) | `screenshots/11_inbox.png` |
| Fig. 3.8 | Visitor Registration & Approval Status | `screenshots/12_visitor_registration.png` |
| Fig. 3.9 | Maintenance Repairs List | `screenshots/13_repairs_list.png` |
| Fig. 3.10 | New Repair Work Order Form with Photo Attachment | `screenshots/14_new_repair.png` |
| Fig. 3.11 | Apply for Leave Form & History | `screenshots/15_apply_leave.png` |
| Fig. 3.12 | Student Profile & Settings | `screenshots/16_student_profile.png` |
| Fig. 4.1 | Campus Community Feed (`Posts / Groups / Events / Polls`) | `screenshots/17_community.png` |
| Fig. 4.2 | Campus Marketplace Listings with Item Photos | `screenshots/18_marketplace.png` |
| Fig. 4.3 | Lost & Found Tracker (Found Item View) | `screenshots/19_lost_and_found.png` |
| Fig. 4.4 | Roommate Shared Expenses & Settlement Tracker | `screenshots/20_shared_expenses.png` |
| Fig. 4.5 | Emergency Contacts & Hold-to-Alert Dispatch | `screenshots/21_emergency_help.png` |
| Fig. 4.6 | Hostel Fee Ledger & PDF Receipt Download | `screenshots/22_hostel_fees.png` |
| Fig. 5.1 | Mess Manager Kitchen Overview | `screenshots/23_mess_overview.png` |
| Fig. 5.2 | Mess Manager Menu Editor with Live Preview & Preset/Upload Photos | `screenshots/24_mess_edit_menu.png` |
| Fig. 5.3 | Mess Stock Inventory Tracker | `screenshots/25_mess_stock.png` |
| Fig. 5.4 | Mess Manager Staff Profile | `screenshots/26_mess_profile.png` |
| Fig. 5.5 | Warden Overview Dashboard | `screenshots/27_warden_overview.png` |
| Fig. 5.6 | Warden Requests Queue (Leave, Repairs, Visitors, Laundry) | `screenshots/28_warden_requests.png` |
| Fig. 5.7 | Maintenance Staff Home & Priority KPIs | `screenshots/29_maintenance_home.png` |
| Fig. 5.8 | Maintenance Assigned Work Orders | `screenshots/30_maintenance_jobs.png` |
| Fig. 5.9 | Super Admin Campus Dashboard (CBH & JBH Hostels) | `screenshots/31_super_admin_overview.png` |
| Fig. 5.10 | Super Admin Hostels Management & Creation | `screenshots/32_super_admin_hostels.png` |
| Fig. 5.11 | Super Admin People Directory, Account Provisioning & Password Reset | `screenshots/33_super_admin_people.png` |

---

# CHAPTER 1 — INTRODUCTION & PROBLEM STATEMENT

## 1.1 Background & Motivation
University residential campuses manage thousands of daily micro-interactions across students, wardens, mess kitchens, maintenance technicians, and campus administrators. Historically, these workflows operate across isolated manual channels:
- **Leave & Gate Passes:** Paper slips or ad-hoc phone confirmations that lack tamper-evident security gate verification.
- **Maintenance & Repairs:** Verbal complaints at hostel desks without room-level tracking, priority queues, assignment accountability, or before/after photo proof.
- **Mess Dining & Wastage:** Fixed cooking quantities prepared without advance student meal bookings, dietary feedback loops, or validated historical demand models.
- **Laundry & Campus Services:** Handwritten register entries without clothing breakdowns, washing stage timelines, or digital tracking.
- **Fees, Notices & Emergency Response:** Unconfirmed notice delivery, non-standardized receipts, and slow emergency escalation.

## 1.2 Problem Statement
Design and engineer a single unified software platform (**HostelMate**) that digitizes end-to-end campus hostel life and staff administration across five authenticated roles while satisfying strict engineering invariants:
1. **Zero-Cost Cloud Operation (`\$0/month`):** Operate entirely within the **Firebase Spark** free plan without requiring paid object storage or cloud server functions.
2. **Zero Seed / Zero Fake Data Purity:** Production source code (`apps/hostelmate_app/lib/`) must never contain sample datasets, prefilled credentials, or fabricated metrics; dashboards must render real Firestore data or honest empty states.
3. **Strict Access & Security Enforcement:** Role boundaries must be enforced simultaneously by client routing guards (`GoRouter`) and server-side `firestore.rules`.
4. **Cross-Platform Delivery:** Compile from a unified codebase targeting Android mobile devices and responsive Web browsers (`360px` to `1440px`).
5. **Accessible, High-Contrast Visual Identity:** Consistent light-mode palette (`#00665B` deep teal primary, `#FAFAFA` surface background, `#E6F5F1` mint accents, `#171B20` dark ink, `#F59E0B` amber badges) with zero emojis and bundled `Inter` typography.

## 1.3 Project Objectives & Scope
- Deliver five role-tailored interfaces: **Student**, **Warden**, **Maintenance Staff**, **Mess Manager**, and **Super Admin**.
- Implement protected first-run **Super Admin** organization bootstrap using SHA-256 hashed one-time tokens and multi-hostel onboarding (for example, `Chandrabagha Boys Hostel (CBH)` and `Junior Boys Hostel (JBH)`).
- Provide Super Admin provisioning for creating hostel buildings, room capacities, student accounts, and staff accounts directly (without signing out the active administrator session) alongside password reset emails.
- Implement inline client-side JPEG image compression (`<= 120 KB`) for avatars, repair photos, laundry photos, marketplace items, and lost-and-found reports.
- Build a three-layer push notification system covering real-time Firestore inbox feeds, FCM device tokens, and platform notification UI on Web and Android.
- Deploy an independent **FastAPI + scikit-learn** forecasting endpoint that estimates meal demand using Ridge Regression only when statistically validated against historical check-ins.

---

# CHAPTER 2 — TECHNOLOGY STACK & ENGINEERING JUSTIFICATION

## 2.1 Frontend & Design System Stack
Verified from `apps/hostelmate_app/pubspec.yaml` and `packages/hostelmate_design_system/pubspec.yaml`:

| Package / Dependency | Version Constraint | Role in HostelMate |
|---|---|---|
| Dart SDK | `^3.12.1` | Sound null-safe language runtime & AOT/JS compiler |
| Flutter | Stable (`3.44.1` in CI) | Cross-platform UI rendering (Android & Web) |
| `flutter_riverpod` | `^2.6.1` | Reactive dependency injection, auth state, and stream caching |
| `go_router` | `^14.8.1` | Declarative URL-synced routing & synchronous role/auth guards |
| `flutter_svg` | `^2.2.4` | Renders 78 custom monochrome & active vector icons |
| `qr` | `^3.0.2` | Pure-Dart QR matrix generator for non-PII Gate Pass tokens |
| `barcode` | `^2.2.9` | Pure-Dart Code-128 barcode generator for Student Digital IDs |
| `pdf` & `printing` | `^3.11.3` / `^5.14.3` | A4 Fee Receipt PDF generation with bundled Unicode `Inter` fonts (`₹` support) |
| `image` | `>=4.5.0 <4.8.0` | Cross-platform client-side JPEG resize & iterative byte compression |
| `image_picker` | `^1.1.2` | Gallery/camera selection across Android and Web |
| `flutter_secure_storage` | `^9.2.4` | Encrypted user-scoped local cache for offline notification resilience |
| `intl` | `^0.20.2` | Localized date, time, and currency (`₹`) formatting |
| `crypto` | `^3.0.8` | SHA-256 hashing of bootstrap tokens and FCM token keys |
| `http` & `url_launcher` | `^1.3.0` / `^6.3.1` | ML forecast HTTP POST integration and `tel:` emergency dialing |

## 2.2 Backend, Cloud & Security Stack
- **Firebase Core (`^5.2.0`), Firebase Auth (`^7.1.0`):** Email/Password sign-in, verification emails, password reset workflows, and secondary isolated `FirebaseApp` instance in `FirebaseHostelmateRepository` so Super Admin can create student/staff auth accounts without signing out of their own admin session.
- **Cloud Firestore (`^7.2.0`):** Real-time NoSQL document database storing 31 normalized collections with atomic multi-document transactions (`runTransaction`), composite query indexes (`firestore.indexes.json`), and strict security rules (`firestore.rules`).
- **Firebase Cloud Messaging (`^17.1.0`) & Local Notifications (`^21.0.0`):** Cross-platform push delivery across Android 13+ (`POST_NOTIFICATIONS`, high-importance `hostelmate_alerts` channel) and Web Service Workers (`firebase-messaging-sw.js` via `package:web`).

## 2.3 Machine Learning Microservice Stack
Verified from `services/meal_forecast/requirements.txt`:

| Library | Version | Purpose |
|---|---|---|
| `fastapi` | `>=0.115.0` | Asynchronous REST service exposing `/health` and `/forecast` |
| `uvicorn` | `>=0.30.0` | ASGI HTTP server |
| `scikit-learn` | `>=1.5.0` | `Ridge(alpha=1.0)` linear regression and `mean_absolute_error` evaluation |
| `numpy` | `>=1.26.0` | Numerical feature matrix and rolling-window array computation |
| `httpx` | `>=0.27.0` | Authenticated Firestore REST API calls using the caller's Firebase ID token |
| `pytest` | `>=8.0.0` | Automated verification suite support |

---

# CHAPTER 3 — SYSTEM ARCHITECTURE & DESIGN SYSTEM

## 3.1 Clean Monorepo Topology
HostelMate uses a clean workspace separation so UI components remain completely decoupled from Firebase and network state:

```text
Industrial-training/
├── analysis_options.yaml                      # Root strict Dart analyzer & lint baseline
├── firebase.json                              # Firestore rules, indexes & Hosting setup
├── firestore.rules                            # RBAC, suspension & inline media security rules
├── firestore.indexes.json                     # Composite Firestore query indexes
├── packages/hostelmate_design_system/         # Reusable design tokens, fonts, SVGs, PNGs & shells
│   ├── assets/fonts/                          # Bundled static Inter v4.0 (.ttf) weights + LICENSE.txt
│   ├── assets/icons/                          # 78 custom 24x24 editable SVGs (zero emojis)
│   ├── assets/catalog/                        # 17 procedural food & laundry catalog PNGs
│   └── lib/src/
│       ├── tokens/                            # app_colors.dart, app_spacing.dart, app_typography.dart
│       ├── themes/                            # HmTheme.light()
│       ├── icons/                             # app_icon_registry.dart (HmIcon)
│       ├── catalog/                           # catalog_assets.dart (HmCatalogAssets)
│       └── components/                        # HmSmartImage, HmRuntimeCodes, HmResponsiveShells, cards, buttons
├── apps/hostelmate_app/                       # Unified Android & Web application
│   ├── lib/config/                            # Typed AppConfig (--dart-define) & URL strategy
│   ├── lib/core/firebase/                     # FirebaseBootstrap & auth error normalization
│   ├── lib/core/models/                       # Immutable pure Dart models & defensive JSON mappers
│   ├── lib/core/repositories/                 # Repository interfaces & FirebaseHostelmateRepository
│   ├── lib/core/services/                     # ImageCompressionService, PushNotificationService, ReceiptPdfService
│   ├── lib/core/providers/                    # Riverpod dependency providers & stream states
│   ├── lib/routing/                           # Role-guarded GoRouter configuration
│   ├── lib/features/                          # Feature modules: auth, student, inbox, profile, warden, maintenance, mess, admin
│   └── test/                                  # widget_test.dart, visual_qa_test.dart, report_screenshots_test.dart, fakes/
├── services/meal_forecast/                    # Python FastAPI + scikit-learn forecast microservice
├── docs/                                      # Architecture, setup, schemas, QA & report docs
└── screenshots/                               # 33 mobile (390x844) live-data report PNGs
```

## 3.2 Shared Design System & Custom Assets (`hostelmate_design_system`)
- **Typography:** Four static font weights of **Inter v4.0** (`Regular 400`, `Medium 500`, `SemiBold 600`, `Bold 700`) bundled locally under SIL Open Font License 1.1.
- **Custom Iconography & Artwork:** Zero system emojis are permitted anywhere in UI or code. All 78 UI icons (`AppIconRegistry`) and 17 procedural raster catalog assets (`HmCatalogAssets`: 8 laundry clothing categories, 4 meal presets, and 5 dish thumbnails) are project-owned assets generated via `tool/generate_assets.py` and `tool/generate_food_laundry_assets.py`.
- **`HmSmartImage` Renderer (`hm_smart_image.dart`):** Safely resolves four image formats from Firestore strings without throwing on corrupt payloads:
  1. `catalog:<key>` -> renders bundled PNG from `HmCatalogAssets`
  2. `data:image/<mime>;base64,...` -> decodes inline Spark-plan JPEG bytes via `Image.memory`
  3. `asset:...` -> resolves local design-system bundle assets
  4. `http://` or `https://` -> renders network URLs with graceful placeholder fallback
- **Adaptive Responsive Shells (`hm_responsive_shells.dart`):**
  - **Mobile Viewports (`< 768px`, tested at `360x800`, `390x844`, `430x932`):** Student app uses a 4-tab bottom navigation bar (`Home`, `Services`, `Inbox`, `Profile`); staff roles use compact top bars with drawer/tab navigation.
  - **Tablet & Desktop Viewports (`>= 768px` and `1440x900`):** Super Admin uses a persistent `224px` left sidebar (`>= 1100px`) that collapses cleanly into a Drawer below `1100px`. Students gain desktop 2x2 Bento hubs at `/student/services-hub` and `/student/community-hub`.

## 3.3 System Architecture Flow

```mermaid
flowchart LR
    U["Mobile / Web Client\n(Flutter + Riverpod + GoRouter)"] -->|Firebase Auth| FA["Firebase Authentication\n(Email/Password + Claims)"]
    U -->|Real-time Streams & Transactions| FS["Cloud Firestore\n(31 Collections + firestore.rules)"]
    U -->|Compress <= 120 KB JPEG| FS
    U -->|Token Registration| FCM["Firebase Cloud Messaging\n(FCM + Web SW + Local Alerts)"]
    FCM --> U
    U -->|Bearer Firebase ID Token| ML["FastAPI Meal Forecast\n(Ridge Regression + 14-Day Gate)"]
    ML -->|Firestore REST API| FS
```

## 3.4 Declarative Role-Guarded Routing (`app_router.dart`)
`GoRouter` evaluates `authState`, `userProfile`, `currentMembership`, and `appBootStatus` on every state transition:
1. Unauthenticated callers can only visit `/welcome`, `/sign-in`, `/forgot-password`, and `/auth/reset-callback`.
2. Unverified public sign-ups are directed to `/auth/verify-email` (admin-provisioned accounts bypass self-verification prompts when marked active by Super Admin).
3. Verified users with no active membership enter `/onboarding/hostel-code` (for students entering invite codes), `/onboarding/pending` (awaiting Warden/Admin approval), or `/onboarding/setup-organization` (one-time Super Admin bootstrap).
4. Active members are restricted strictly to routes belonging to their role (`/student/*`, `/warden/*`, `/maintenance/*`, `/mess/*`, `/admin/*`), preventing horizontal privilege escalation in UI navigation.

---

# CHAPTER 4 — DATABASE MODELING & HARDENED SECURITY DESIGN

## 4.1 Cloud Firestore Data Model
HostelMate organizes campus data across **31 collections & subcollections** indexed via `firestore.indexes.json`:

| Domain | Firestore Collections | Key Purpose |
|---|---|---|
| **Identity & Access** | `users`, `users/{uid}/fcm_tokens`, `bootstrap_tokens`, `memberships`, `hostel_invite_codes`, `staff_invites` | User profiles, suspension flags, SHA-256 bootstrap tokens, role & bed assignments, FCM device registration |
| **Campus Hierarchy** | `organizations`, `hostels`, `hostel_blocks`, `rooms` | Institution config (currency/timezone), multi-hostel structure (`CBH`, `JBH`), floors, rooms & live `occupied_count` |
| **Student Operations** | `leave_requests`, `gate_passes`, `visitor_records`, `attendance_records`, `repair_requests`, `repair_requests/{id}/history`, `laundry_orders` | Outing passes with QR tokens, visitor gate logs, hostel attendance, itemized clothing laundry queue, tracked maintenance orders |
| **Mess & Dining** | `meal_schedules`, `meal_feedback`, `stock_items`, `waste_logs` | Daily/weekly routines with per-dish photos, bookings, cutoff timestamps, check-ins, ratings, kitchen inventory & waste |
| **Community & Finance** | `community_posts`, `marketplace_listings`, `users/{uid}/marketplace_bookmarks`, `lost_found_items`, `shared_expenses`, `expense_settlements`, `fee_records`, `fee_receipts` | Social polls/events, student marketplace, persistent bookmarks, lost-and-found tracker, room split bills, fee ledger & receipts |
| **Governance & Alerts** | `notices`, `notifications`, `emergency_contacts`, `emergency_alerts`, `audit_events` | Broadcast announcements, user inbox items, 24/7 helplines, hold-to-alert incidents, immutable audit ledger |

## 4.2 Entity-Relationship Diagram

```mermaid
erDiagram
    organizations ||--o{ hostels : owns
    organizations ||--o{ memberships : governs
    organizations ||--o{ fee_records : bills
    organizations ||--o{ audit_events : logs

    hostels ||--o{ rooms : contains
    hostels ||--o{ meal_schedules : schedules
    hostels ||--o{ laundry_orders : processes
    hostels ||--o{ repair_requests : tracks
    hostels ||--o{ leave_requests : manages
    hostels ||--o{ notices : publishes
    hostels ||--o{ stock_items : stores
    hostels ||--o{ waste_logs : records

    users ||--o{ memberships : holds
    users ||--o{ fcm_tokens : registers
    users ||--o{ notifications : receives

    leave_requests ||--o| gate_passes : issues
    repair_requests ||--o{ history : tracks
    fee_records ||--o{ fee_receipts : generates
    rooms ||--o{ shared_expenses : splits
```

## 4.3 Role-Based Access Control (RBAC) Matrix

| Module / Capability | Student | Warden | Maintenance | Mess Manager | Super Admin |
|---|---|---|---|---|---|
| Join via Hostel Invite Code | Yes (`pending`) | No | No | No | No |
| Organization Bootstrap & Hostel Creation | No | No | No | No | Yes |
| Provision Accounts & Reset Passwords | No | No | No | No | Yes |
| Approve Residency / Assign Beds | No | Hostel-scoped | No | No | Org-wide |
| Apply Leave & Present Gate Pass QR | Own | Read Hostel | No | No | Read Org |
| Approve Leave & Scan Gate Pass QR | No | Hostel-scoped | No | No | Yes |
| Submit Repairs & Rate Work Orders | Own Room | Assign Staff | Resolve Jobs | No | Read Org |
| Book Meals & Submit Meal Feedback | Own Hostel | Read Hostel | No | Read Hostel | Read Org |
| Publish 7-Day Menus, Stock & Waste | No | No | No | Hostel-scoped | Yes |
| Laundry Pickup & Queue Progression | Own Create | Advance Stage | No | No | Read Org |
| Fee Ledger & Receipt Issuance | Own Read | No | No | No | Issue/Update |
| Notices & Emergency Alerts | Read / Trigger | Issue / Ack | Read | Read | Issue / Ack |

## 4.4 Security Rules & Defensive Serialization Invariants
- **Server-Side Rule Functions (`firestore.rules`):**
  - `isActiveAccount()` uses `.get('isSuspended', false) == false` and checks `accountStatus != 'suspended'`, blocking suspended accounts immediately on every read and write.
  - `validCatalogOrInlineImage(value)` guarantees inline media is either a `catalog:<key>`, empty, `https://`, or `data:image/jpeg;base64,...` within `240,000` bytes.
  - `bootstrap_tokens/{tokenHash}` enforces single-use atomic consumption via SHA-256 hash matching without allowing public collection listing (`allow list: if false`).
  - `audit_events` and `repair_requests/{id}/history` are strictly append-only (`allow update, delete: if false`).
  - `leave_requests` and `gate_passes` preserve anti-replay integrity when Wardens approve or verify passes at security gates.
- **Defensive Dart Model Parsing (`organization_models.dart`, `operations_models.dart`, `mess_models.dart`, `services_community_models.dart`):** Shared `parseDateTime` and `parseBool` helpers tolerate Firestore `Timestamp`, `DateTime`, epoch milliseconds, ISO-8601 strings, and string booleans (`"true"` / `"false"`) without runtime type crashes.

---

# CHAPTER 5 — CORE ENGINEERING MODULES & IMPLEMENTATION

## 5.1 Spark-Plan Inline Media Compression Pipeline (`image_compression_service.dart`)
To eliminate cloud storage billing while supporting rich visual evidence across profiles, laundry bags, repair before/after photos, marketplace items, and lost-and-found reports:
1. Images selected via `image_picker` are decoded using `package:image`.
2. EXIF orientation is baked cleanly and dimensions are scaled down to maximum `760px` on the longest edge.
3. `ImageCompressionService` iteratively encodes JPEG bytes across decreasing quality steps `[68, 54, 42, 30]` (and shrinks width proportionally to `560px` / `420px` if needed) until output payload size falls under `<= 120 KB` (`<= 230,000` characters as a `data:image/jpeg;base64,...` URI).
4. Validated by automated tests in `widget_test.dart` ensuring oversized multi-megabyte inputs shrink cleanly below the Firestore document ceiling.

## 5.2 Three-Layer Push Notification Engine (`push_notification_service.dart`)
1. **Layer 1 — Real-Time Firestore Inbox & Offline Cache:** Subscribes to `notifications` where `user_id == uid`, caches non-sensitive inbox alerts in `FlutterSecureStorage` (strictly keyed by `uid` and wiped on sign-out), and enforces a 15-minute cold-start popup suppression window so returning users are not flooded with historical alerts.
2. **Layer 2 — FCM Device Lifecycle:** Requests runtime authorization (`FirebaseMessaging.requestPermission`), fetches the platform token (with Web VAPID key support), computes a deterministic SHA-256 key (`users/{uid}/fcm_tokens/{tokenHash}`), and marks tokens `active: false` on sign-out.
3. **Layer 3 — Platform Native Delivery:**
   - **Android 13+:** Declares `POST_NOTIFICATIONS` and configures a high-importance `hostelmate_alerts` channel via `flutter_local_notifications`.
   - **Web / PWA:** Uses `web/firebase-messaging-sw.js` (`ServiceWorkerRegistration.showNotification`) compatible with both desktop Chrome and Android Chrome PWA, alongside CSP rules in `web/_headers`.

## 5.3 Runtime QR, Code-128 Barcode & Unicode PDF Receipts
- **`HmRuntimeCodes` (`hm_runtime_codes.dart`):** Renders live non-PII `qr_token` strings for approved Gate Passes via CustomPainter (`qr` library) and Student Roll Number / ID strings as crisp Code-128 barcodes (`barcode` library) on Digital ID cards.
- **`ReceiptPdfService` (`receipt_pdf_service.dart`):** Embeds static `Inter-Regular.ttf` and `Inter-Bold.ttf` fonts directly into PDF output so rupee amounts (`₹`) and institutional receipt tables export cleanly on both Web print dialogs and Android share intents.

## 5.4 Feature Workflows Mapped to Source Files

| Feature Domain | Implemented Source Files (`apps/hostelmate_app/lib/features/`) |
|---|---|
| Authentication & Onboarding | `auth/welcome_screen.dart`, `auth/sign_in_screen.dart`, `auth/forgot_password_screen.dart`, `auth/onboarding_screens.dart` |
| Student Home & Services | `student/student_home_screen.dart`, `student/student_services_screen.dart`, `student/desktop_student_hubs.dart` |
| Mess Menu, Booking & Feedback | `student/mess_student_screens.dart` |
| Leave, QR Gate Pass & Digital ID | `student/leave_gate_id_screens.dart` |
| Repairs & Status Timeline | `student/repair_screens.dart` |
| Laundry, Visitors & Fees | `student/laundry_fees_visitors_screens.dart` |
| Community, Marketplace, Lost & Found, Expenses & Emergency | `student/community_hub_screens.dart` |
| Inbox & User Profile | `inbox/inbox_screen.dart`, `profile/profile_screen.dart` |
| Warden Portal | `warden/warden_dashboard_screen.dart` |
| Maintenance Staff Portal | `maintenance/maintenance_dashboard_screen.dart` |
| Mess Manager Portal | `mess/mess_dashboard_screen.dart` |
| Super Admin Portal | `admin/admin_dashboard_screen.dart` |

## 5.5 Server-Side ML Meal Demand Forecasting (`services/meal_forecast/app.py`)
The Mess Manager dashboard separates confirmed student bookings from predicted plate counts through a standalone FastAPI microservice (`POST /forecast`):
1. **Authentication:** Validates the incoming `Authorization: Bearer <Firebase ID Token>` header (`401` on missing/invalid bearer) and forwards the token to Cloud Firestore REST API to query `meal_schedules` for the requested `hostel_id` and `meal_type`.
2. **Feature Engineering:** For each recorded historical service day ordered chronologically, constructs a 9-dimensional feature vector:
   $$\mathbf{x}_i = [\text{one\_hot}(\text{weekday}_i)_{0..6},\; \bar{y}_{\text{rolling}, 7}(i),\; \text{confirmed\_bookings}_i]$$
3. **Integrity & Baseline Validation Gates:**
   - Enforces `MIN_HISTORY_DAYS = 14`; returns `status = "insufficient_history"` if fewer than 14 recorded days exist.
   - Splits chronologically (75% train / remaining validation, minimum 3 validation days), fits `Ridge(alpha=1.0)`, computes `model_mae`, and compares against the 7-day rolling-mean `baseline_mae`.
   - Withholds predictions whenever `model_mae > baseline_mae * 1.15`, guaranteeing confirmed booking numbers or arbitrary constants are never disguised as ML predictions.

---

# CHAPTER 6 — TESTING, VISUAL QA & CI/CD VERIFICATION

## 6.1 Automated Test Coverage
1. **Flutter Widget, Security, Compression & PDF Suite (`apps/hostelmate_app/test/widget_test.dart`):**
   - Verifies high-contrast zero-purple light theme invariants (`HmTheme`).
   - Verifies empty-state purity on unauthenticated and fresh authenticated flows.
   - Tests responsive layouts at `360x800`, `390x844`, `768x1024`, and `1440x900` with zero `RenderFlex` overflow exceptions across all 5 user roles.
   - Verifies `ReceiptPdfService` Unicode `₹` PDF byte generation and `ImageCompressionService` `< 120 KB` compression.
   - Verifies defensive Firestore mappers (`Timestamp`, `"true"`/`"false"`, ISO strings), Maintenance scoping, `EmergencyHelpScreen` mine-only alert refresh, and Super Admin multi-hostel creation (`CBH` + `JBH`), direct student/staff account creation, room transfer occupancy updates, and password reset triggers.
2. **Live Snapshot Mobile Screenshot Suite (`apps/hostelmate_app/test/report_screenshots_test.dart`):**
   - Skips cleanly when `HM_SNAPSHOT_PATH` is unset in normal CI runs.
   - When supplied an authenticated snapshot exported from live Firestore, captures 33 full-resolution mobile (`390x844`) PNGs in `screenshots/` with pre-cached catalog assets and decoded base64 photos.
3. **Python Forecast Unit Suite (`services/meal_forecast/test_forecast.py`):**
   - Tests the 14-day `insufficient_history` gate, 21-day Ridge vs. rolling-mean MAE readiness, `401` bearer requirement, `/health` & CORS preflight, and Firestore REST JSON value decoding.

## 6.2 Observed Verification Results
- **Flutter Test Run (`flutter test --no-pub --suppress-analytics test/widget_test.dart test/report_screenshots_test.dart`):** `15/15` test cases passed (`Duration: 15s`, exit code `0`).
- **Visual Inspection Summary:** Inspected student home, 7-day mess menu with dish thumbnails, approved QR gate pass, laundry tracking & clothing stepper sheet, inbox notices, repairs, marketplace photos, lost & found found-tab photo, mess editor, and super admin multi-hostel overview in `screenshots/`.

## 6.3 CI/CD & Secret Hygiene Automation
- **Continuous Integration (`.github/workflows/ci.yml`):** Triggers on pushes and pull requests to `main`. Checks that no credentialed files (`firebase_options.dart`, `google-services.json`, `GoogleService-Info.plist`, `.firebaserc`, `firebase-messaging-sw.js`, `.env`) or raw Google API keys (`AIza...`) are tracked in Git, substitutes `.example.*` templates for compilation, verifies `dart format --output=none --set-exit-if-changed`, executes `flutter analyze --no-pub`, runs `flutter test --no-pub`, builds release Web output, and executes Python `unittest` checks.
- **Controlled Production Deployment (`.github/workflows/deploy-pages.yml`):** Strictly gated behind manual `workflow_dispatch` with explicit `confirm_deploy == 'DEPLOY'` approval and protected `production` environment secrets before deploying to Cloudflare Pages.

---

# CHAPTER 7 — CONCLUSION & FUTURE SCOPE

## 7.1 Conclusion
HostelMate demonstrates that a full-featured institutional hostel management system serving five operational roles can run reliably on zero-cost serverless infrastructure (**Firebase Spark \$0/month**) without sacrificing security, offline resilience, real-time notifications, media evidence, or statistical rigor. By unifying a custom vector/catalog design system (`hostelmate_design_system`), defensive repository mappers, hardened Firestore Security Rules, client-side JPEG compression, three-layer push notifications, and baseline-validated Ridge Regression forecasting, HostelMate delivers an auditable, production-ready replacement for fragmented paper and spreadsheet campus workflows.

## 7.2 Future Enhancements
- Automated scheduled Firestore backups via Google Cloud Storage when scaling institutions transition to Firebase Blaze.
- Biometric / NFC turnstile integration scanning the single-use `gate_passes` QR token natively at main campus gates.
- Razorpay / UPI payment webhook integration paired directly with the existing `fee_records` and transactional `fee_receipts` ledger.
- Expanded deep time-series demand models incorporating academic exam calendars and university holiday schedules once multi-semester check-in logs accumulate.
