# Coiffeur 4 you — Salon Owner Mobile App (Flutter)

Dedicated iOS & Android owner mobile app for **Coiffeur 4 you** (**Elsässerstrasse 21, 4056 Basel, Switzerland**).

Connects directly to the same **Firebase Firestore** database and **Firebase Cloud Messaging (FCM)** push pipeline as the Next.js website ([`coiffeur4you`](https://github.com/KelaxaVav/coiffeur4you)).

---

## Features Overview

### 1. Agenda & Real-Time Bookings (`Termine` / `Agenda`)
- **Live Firestore Sync:** New online bookings, reschedules, and cancellations appear automatically in real time without manual refresh.
- **Editorial Day Hero Card:** Shows today's opening status, confirmed bookings count, estimated daily CHF revenue, and the **Next Up** appointment.
- **Week Pill Strip + Expandable Month Calendar:** Compact Monday–Sunday week strip with event dots (confirmed bookings + blocked slots) and 1-tap toggle into a full monthly grid.
- **Chronological Timeline Rail:** Merges confirmed bookings and blocked slots in `Europe/Zurich` Basel time, with inline **1-tap Call & WhatsApp** buttons directly on each booking card.
- **1-Tap Walk-In Quick-Block Bar:** Tap **`+30m`**, **`+45m`**, **`+60m`**, or **`+90m`** when a walk-in customer arrives to immediately block online booking slots from *now* (with an instant **Undo** snackbar).
- **Client Booking Search:** Search icon in the top bar searches all bookings by client name, phone number, service, or date and opens the appointment directly.

### 2. Appointment Management
- **Booking Detail Sheet:** Full service details, Basel time window, CHF price (incl. 8.1% MwSt.), client notes, 1-tap **Call**, 1-tap **WhatsApp** (pre-filled in client's DE/EN language), **Reschedule**, and **Cancel**.
- **Transactional Walk-In Creation:** Add walk-in or phone bookings with atomic overlap protection against existing online bookings and blocked slots.
- **Transactional Rescheduling:** Move any confirmed booking to a new date/time with overlap protection.

### 3. Time Blocks & Holidays (`Sperrzeiten` / `Blocks`)
- **Quick Presets:** 1-tap **Rest of today** and **Tomorrow off** buttons, plus custom time windows or multi-day vacation date ranges.
- **Grouped View & Swipe-to-Unblock:** Separated into **Today** and **Upcoming** with date badges; swipe left or tap `×` to immediately reopen slots online.

### 4. Salon Management (`Verwaltung` / `Manage`)
- **Booking Window & Notice:** Change online **Booking Slot Interval** (`15 / 30 / 45 / 60 min`) and **Minimum Online Notice** (`15 / 30 / 60 / 90 / 120 min`) live from the phone.
- **Opening Hours & Daily Breaks:** Toggle open/closed weekdays, edit open/close times, and manage up to 4 daily breaks per day.
- **Services & CHF Prices:** Add, edit, toggle active/inactive online visibility, or delete services.
- **Language & Push Notifications:** Switch between Swiss German (`de`, using `ss`) and English (`en`) — updates both the app UI and the language of incoming FCM push notifications.

### 5. Push Notifications, Security & Offline Resilience
- **Instant Push Alerts (FCM):** Native alerts with sound on new, rescheduled, or cancelled online bookings; tapping a notification opens that exact appointment.
- **Owner-Only Login:** Firebase Auth (Email/Password) with `owner: true` custom claim check + **Forgot password?** email reset dialog.
- **Release-Safe Demo Mode:** Built-in interactive demo login (`niro@coiffeur4you.ch` / `demo1234`) works automatically in debug/emulator builds and is **disabled in production release builds** (unless built with `--dart-define=ALLOW_DEMO=true`).
- **Offline Indicator:** Automatically displays an offline status banner when Firestore falls back to local cache and syncs changes once reconnected.

---

## Production Deployment Guide

### Step 1: Connect Firebase (`flutterfire configure`)
1. Ensure Firebase Firestore (`europe-west6`) and Firebase Auth (Email/Password) are enabled in the same Firebase project used by the website, and that `firestore.rules` + `scripts/set-owner-claim.mjs` have been run from `C:\Projects\SaloonApp`.
2. Run FlutterFire CLI inside `C:\Projects\SaloonOwnerApp`:
   ```powershell
   dart pub global activate flutterfire_cli
   flutterfire configure --platforms=android,ios
   ```
   This generates real `lib/firebase_options.dart`, `android/app/google-services.json`, and `ios/Runner/GoogleService-Info.plist`.
3. Add `static const bool isConfigured = true;` inside `DefaultFirebaseOptions` in the newly generated `lib/firebase_options.dart`.

### Step 2: Configure iOS Push Notifications (Apple Developer)
1. In the [Apple Developer Portal](https://developer.apple.com/):
   - Create App ID `ch.coiffeur4you.owner` with **Push Notifications** enabled.
   - Under **Keys**, create an **Apple Push Notifications service (APNs)** `.p8` key and note the **Key ID** and **Team ID**.
2. In **Firebase Console → Project Settings → Cloud Messaging → Apple app configuration**, upload the `.p8` file with your Key ID and Team ID.
3. (`ios/Runner/Info.plist` and `ios/Runner/Runner.entitlements` are already pre-configured for `remote-notification`, `aps-environment: production`, and `tel`/`https` URL schemes.)

### Step 3: Build & Deploy Android (Google Play)
1. Generate a release upload keystore once (keep this file safe — never commit it):
   ```powershell
   keytool -genkey -v -keystore C:\Projects\upload-keystore.jks -storetype JKS -keyalg RSA -keysize 2048 -validity 10000 -alias upload
   ```
2. Copy `android/key.properties.example` to `android/key.properties` (gitignored) and fill in your keystore path and passwords.
3. Build the signed Play Store bundle:
   ```powershell
   flutter build appbundle --release
   ```
4. Upload `build\app\outputs\bundle\release\app-release.aab` to **Google Play Console → Testing → Internal testing** (or Closed testing) and invite the salon owner's Google email.

### Step 4: Build & Deploy iOS from Windows (Codemagic → TestFlight → Unlisted App)
Because Xcode requires macOS, this repo includes [`codemagic.yaml`](./codemagic.yaml):
1. Sign in to [Codemagic](https://codemagic.io/) (free tier includes 500 macOS minutes/month) and connect `KelaxaVav/coiffeur4you-mobile`.
2. Connect your **App Store Connect API Key** integration named `Coiffeur4YouASC` and configure automatic code signing for `ch.coiffeur4you.owner`.
3. Run the **`ios-release`** workflow — it runs `flutter analyze`, `flutter test`, builds the signed `.ipa`, and submits automatically to **TestFlight**.
4. **Long-term (avoiding 90-day TestFlight expiry):** Once tested on the owner's iPhone, request **Unlisted App Distribution** in App Store Connect so you get a permanent private App Store install link hidden from public search that never expires.

---

## Local Development & Verification
```powershell
flutter pub get
flutter analyze   # Must report: No issues found!
flutter test      # Runs 10 unit & widget tests
flutter run       # Launches on connected Android emulator/device (with Demo Login enabled in debug mode)
```
