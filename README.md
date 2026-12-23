# Coiffeur 4 you — Salon Owner Mobile App (Flutter)

Dedicated iOS & Android owner app for **Coiffeur 4 you** (**Elsässerstrasse 21, 4056 Basel**). Shares the same Firebase Firestore database and Firebase Cloud Messaging (FCM) pipeline as the Next.js website (`C:\Projects\SaloonApp`).

## Features
- **Owner-Only Firebase Auth:** Email/password sign-in verified against the `owner: true` custom claim + `firestore.rules`.
- **Real-Time Agenda:** Live Firestore streams for bookings and time blocks in `Europe/Zurich` time, with daily booking count and CHF revenue totals.
- **Instant Push Notifications (FCM):** Native alerts on new, rescheduled, or cancelled online bookings; tapping opens that booking directly.
- **One-Tap Client Contact:** Call or open WhatsApp (`wa.me`) with a pre-filled German or English message.
- **Walk-In Bookings:** Transactional walk-in creation preventing overlaps with online bookings or blocked times.
- **Time Blocks & Holidays:** Block partial hours, full days, or multi-day vacation ranges (immediately hides slots on `coiffeur4you.ch`).
- **Salon Management:** Edit weekly opening hours, daily break windows, services & CHF prices, and switch DE / EN app & notification language.

## Setup Steps

### 1. Connect Firebase (`flutterfire configure`)
```powershell
dart pub global activate flutterfire_cli
cd C:\Projects\SaloonOwnerApp
flutterfire configure --platforms=android,ios
```
After `flutterfire configure` replaces `lib/firebase_options.dart`, add `static const bool isConfigured = true;` inside `DefaultFirebaseOptions` (or remove the placeholder check in `lib/app/providers.dart` and `lib/main.dart`).

### 2. Enable Owner Access & Rules (from `C:\Projects\SaloonApp`)
1. In Firebase Console:
   - Enable **Cloud Firestore** (region `europe-west6` — Zurich).
   - Enable **Authentication → Email/Password** and create the salon owner's account.
2. Deploy security rules & grant the `owner: true` claim:
   ```powershell
   cd C:\Projects\SaloonApp
   npx firebase-tools deploy --only firestore:rules
   node scripts/set-owner-claim.mjs owner@coiffeur4you.ch
   ```

### 3. Configure iOS Push Notifications (APNs)
1. In Apple Developer Portal:
   - Enable **Push Notifications** capability for App ID `ch.coiffeur4you.owner`.
   - Generate an **APNs Auth Key (`.p8`)** under *Keys*.
2. In Firebase Console → **Project Settings → Cloud Messaging → Apple app configuration**, upload the `.p8` key along with your Key ID and Team ID.

### 4. Build & Distribute (from Windows)
- **Android (Local):**
  ```powershell
  flutter build appbundle --release
  ```
  Upload to **Google Play Internal Testing** (or Closed Testing).
- **iOS (Cloud macOS runner from Windows):**
  Connect this repo to **Codemagic** (500 free macOS minutes/month) or **GitHub Actions (`macos-latest`)** to sign and upload `.ipa` builds directly to **App Store Connect**:
  - Start with **TestFlight** for initial testing (builds expire after 90 days).
  - Switch to **Apple Unlisted App Distribution** for a permanent private App Store link that never expires.

## Verification
```powershell
flutter analyze
flutter test
```
