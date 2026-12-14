# HostelMate Backup, Recovery & Incident Runbook

## 1. Firestore Backups & Exports
- **Firebase Console / `gcloud` Exports**: Because HostelMate runs on Spark ($0/month), scheduled managed GCS exports require Blaze; for Spark-plan backups, export key collections periodically via a trusted Admin SDK script (`firebase-admin` in a local operator session using `serviceAccountKey.json`, never committed to Git) to encrypted local JSON archives.
- **Restore**: Re-import verified JSON snapshots using an operator Admin SDK script, preserving document IDs (`users/{uid}`, `memberships/{uid}`, `organizations/{orgId}`, `hostels/{hostelId}`, `rooms/{roomId}`).

## 2. Security Rules & Index Rollback
- `firestore.rules` and `firestore.indexes.json` are version-controlled in the repository root.
- To roll back a rules change, check out the previous clean commit and run:
  ```powershell
  firebase deploy --only firestore:rules,firestore:indexes --project <FIREBASE_PROJECT_ID>
  ```

## 3. Inline Image & Notification Hygiene
- Uploaded avatars, repair photos, marketplace photos, and lost-and-found photos are compressed client-side (`<= 120 KB`) and stored inline in Firestore documents (`data:image/jpeg;base64,...`). No external storage bucket synchronization is required.
- FCM device tokens live under `users/{uid}/fcm_tokens/{tokenHash}` and are deactivated (`active: false`) on sign-out.

## 4. Credential & Key Rotation
1. **Web/Android API Key Restriction**: Restrict Google Cloud Browser/Android API keys in Google Cloud Console -> APIs & Services -> Credentials to authorized domains (`*.pages.dev`, `*.web.app`, `localhost`) and Android SHA-1/package name (`com.hostelmate.hostelmate_app`).
2. **Revoking Access**: Set `isSuspended: true` and `accountStatus: 'suspended'` on `users/{uid}` (or `status: 'suspended'` on `memberships/{uid}`) in Firestore to immediately block both API reads/writes and app sign-in.
3. **Revoking Invite & Bootstrap Tokens**: Delete or mark `revoked: true` on `hostel_invite_codes/{code}` and delete unused `bootstrap_tokens/{hash}` documents in Firestore Console.
