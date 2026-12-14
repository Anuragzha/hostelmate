# HostelMate Firebase Spark-Plan Setup, Push Notifications & Admin Bootstrap Guide

## 1. Architecture Overview ($0/month Spark Plan)
HostelMate is engineered to run 100% on the **Firebase Spark ($0/month)** tier with zero Blaze-only Cloud Functions or paid Storage requirements:
- **Firebase Project**: `<FIREBASE_PROJECT_ID>` (Project Number `<FIREBASE_PROJECT_NUMBER>`)
- **Registered Apps**:
  - Android (`com.hostelmate.hostelmate_app`): `<ANDROID_APP_ID>`
  - Web (`hostelmate`): `<WEB_APP_ID>`
- **Firestore Database**: `(default)` with hardened `firestore.rules` and `firestore.indexes.json` deployed.
- **Inline Image Storage (No Blaze Storage)**: Client-side compression (`ImageCompressionService`) scales images to <= 760px and <= 120 KB `data:image/jpeg;base64,...` URIs enforced by `firestore.rules` (`size() <= 240000`).

## 2. Secret & Git Hygiene (Required Before Committing)
Real Firebase config/key files are gitignored and **MUST NEVER** be committed:
- `apps/hostelmate_app/lib/firebase_options.dart` (tracked template: `lib/firebase_options.example.dart`)
- `apps/hostelmate_app/android/app/google-services.json`
- `apps/hostelmate_app/web/firebase-messaging-sw.js` (tracked template: `web/firebase-messaging-sw.example.js`)
- `.firebaserc` (tracked template: `.firebaserc.example`)
- `.env` (tracked template: `.env.example`)

## 3. Initial Local Setup (Windows PowerShell)
```powershell
# 1. Authenticate Firebase CLI
firebase login

# 2. Copy sanitized templates to untracked local files
Copy-Item .env.example .env
Copy-Item .firebaserc.example .firebaserc
Copy-Item apps\hostelmate_app\lib\firebase_options.example.dart apps\hostelmate_app\lib\firebase_options.dart
Copy-Item apps\hostelmate_app\web\firebase-messaging-sw.example.js apps\hostelmate_app\web\firebase-messaging-sw.js

# 3. Download Android google-services.json (gitignored)
firebase apps:sdkconfig ANDROID <ANDROID_APP_ID> --project <FIREBASE_PROJECT_ID> -o apps\hostelmate_app\android\app\google-services.json

# 4. Deploy Firestore Security Rules and Composite Indexes
firebase deploy --only firestore:rules,firestore:indexes --project <FIREBASE_PROJECT_ID>
```

## 4. Firebase Console Auth & Push Configuration
1. **Authentication -> Sign-in method**: Enable **Email/Password** (and **Email link** if desired).
2. **Authentication -> Settings -> Authorized domains**: Ensure `localhost`, `<project-id>.web.app`, `<project-id>.firebaseapp.com`, and your Cloudflare Pages domain (`*.pages.dev`) are authorized.
3. **Cloud Messaging (Web Push)**:
   - Open Firebase Console -> Project Settings -> **Cloud Messaging** -> **Web configuration** -> **Generate key pair** (Web Push certificates / VAPID key).
   - Add that public VAPID key to `.env` as `FIREBASE_WEB_VAPID_KEY=...` (and GitHub Actions `vars.FIREBASE_WEB_VAPID_KEY`) for Web background push subscriptions.
   - Ensure `apps/hostelmate_app/web/firebase-messaging-sw.js` is populated with your project's public Web SDK config.
4. **Android Push (`POST_NOTIFICATIONS`)**:
   - `AndroidManifest.xml` includes `POST_NOTIFICATIONS`, `VIBRATE`, and `com.google.firebase.messaging.default_notification_channel_id = hostelmate_alerts`.
   - `PushNotificationService` automatically requests runtime notification permission on Android 13+, registers the FCM token in `users/{uid}/fcm_tokens/{tokenHash}`, and listens to both FCM (`onMessage`, `onMessageOpenedApp`, `onBackgroundMessage`) and real-time Firestore `notifications` events (with 15-minute cold-start popup suppression).
5. **Web Hosting CSP (`web/_headers`)**:
   - `apps/hostelmate_app/web/_headers` allows `https://www.gstatic.com`, `https://*.googleapis.com`, `https://*.firebaseio.com`, `wss://*.firebaseio.com`, and `https://*.firebaseapp.com` so Firebase Auth, Cloud Firestore, and FCM Service Worker requests succeed cleanly on Cloudflare Pages and static hosts.

## 5. Protected One-Time Super Admin Bootstrap
First public sign-up **never** grants administrator privileges. To authorize the initial Super Admin:
1. Have the institutional owner sign up with Email/Password and verify their email via `/auth/verify-email`.
2. Generate a strong >= 32-character secret (`<RAW_ONE_TIME_TOKEN>`) and compute its lowercase SHA-256 hex digest (`<TOKEN_SHA256_HEX>`):
   ```powershell
   [System.BitConverter]::ToString(
     [System.Security.Cryptography.SHA256]::Create().ComputeHash(
       [System.Text.Encoding]::UTF8.GetBytes("<RAW_ONE_TIME_TOKEN>")
     )
   ).Replace("-", "").ToLower()
   ```
3. In Firebase Console -> Firestore -> create document `bootstrap_tokens/<TOKEN_SHA256_HEX>` with fields:
   - `token_hash` (string): `<TOKEN_SHA256_HEX>`
   - `authorized_email` (string): `owner@institution.edu` (lowercase)
   - `expires_at` (timestamp): 2 hours from now
   - `used_at` (null): `null`
4. Sign in as `owner@institution.edu`, open `/onboarding/setup-organization`, enter `<RAW_ONE_TIME_TOKEN>` in Step 1 (`Authorize Super Admin`), and submit the organization & first hostel form. The token is atomically marked `used_at` inside a Firestore transaction and cannot be reused.

## 6. Client Environment Configuration (`.env`)
Populate `.env` (never commit `.env`):
```dotenv
FIREBASE_API_KEY=<WEB_API_KEY>
FIREBASE_APP_ID=<WEB_APP_ID>
FIREBASE_MESSAGING_SENDER_ID=<MESSAGING_SENDER_ID>
FIREBASE_PROJECT_ID=<FIREBASE_PROJECT_ID>
FIREBASE_AUTH_DOMAIN=<FIREBASE_PROJECT_ID>.firebaseapp.com
FIREBASE_STORAGE_BUCKET=<FIREBASE_PROJECT_ID>.firebasestorage.app
FIREBASE_MEASUREMENT_ID=<MEASUREMENT_ID>
FIREBASE_WEB_VAPID_KEY=<OPTIONAL_WEB_VAPID_KEY>
MEAL_FORECAST_URL=
APP_ENV=production
```
Never commit `firebase_options.dart`, `google-services.json`, `firebase-messaging-sw.js`, `.firebaserc`, `.env`, or keystore credentials to Git.
