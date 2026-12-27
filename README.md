# LifeVault

### Your personal life, organized and protected.

LifeVault is a cross-platform Flutter application for organizing personal notes, documents, tasks, reminders, finances, and memories in one place. Choose a private, on-device vault or configure Firebase to sync encrypted vault data across devices.

| Project detail | Information |
| --- | --- |
| **Project** | LifeVault |
| **Developer** | Soha Muzammil |
| **Version** | 1.3.0 |
| **Technology** | Flutter · Dart |
| **Academic context** | Mobile Development project |

> **Mobile Development coursework:** Under my instructor's guidance, I applied course assignments directly to LifeVault rather than completing them as separate exercises. The project brings these practical exercises together in a complete mobile application.

## Contents

- [Features](#features)
- [Coursework in practice](#coursework-in-practice)
- [Privacy and security](#privacy-and-security)
- [Getting started](#getting-started)
- [Optional Firebase setup](#optional-firebase-setup)
- [Backups and restore](#backups-and-restore)
- [Project structure](#project-structure)
- [Known limitations](#known-limitations)
- [Development and testing](#development-and-testing)
- [References](#references)

## Features

### Capture and organize

- Create pages and organize notes, tasks, checklists, tables, links, and related entries.
- Attach photos, documents, videos, and audio; record voice notes and scan image text using on-device Latin-script OCR.
- Search entry content and tags, mark favorites, and browse pages, calendars, timelines, and memories.
- Add due dates to tasks, reminders, expiration dates, and subscriptions.

### Personal finance and wallet

- Record income, expenses, payments, subscriptions, budgets, and money lent or owed.
- Review finance summaries by currency.
- Save limited card details and membership identifiers, scan codes, and display QR codes.

### Privacy and personalization

- Protect private entries with an app PIN and, where supported, biometric authentication.
- Use an encrypted local vault or configure Firebase cloud sync.
- Create encrypted backups and password-protected portable archives.
- Choose light or dark mode in a responsive Material 3 interface.

## Coursework in practice

LifeVault is my practical application of Mobile Development coursework. Instead of keeping assignments as isolated examples, I applied the concepts from class to a single, useful project. The resulting features include:

- Flutter screen design, navigation, reusable interface elements, forms, and input validation.
- Local persistence and structured data models.
- Firebase authentication and optional cloud synchronization.
- Mobile device integrations for file selection, camera capture, OCR, biometrics, and notifications.
- Encryption, backup and restore workflows, and automated testing.

This coursework demonstrates how mobile development concepts can work together in a real application. Platform-specific behavior should still be verified on the intended device or emulator.

## Privacy and security

LifeVault encrypts entry data and attachment contents with **AES-256-GCM**. For cloud vaults, encryption keys are derived from a separate vault passphrase using **PBKDF2-HMAC-SHA256** with 600,000 iterations and a per-vault random salt.

Firebase stores encrypted entry payloads and encrypted attachment bytes. It still processes operational metadata, including account identifiers, record IDs, sizes, and timestamps.

Important considerations:

- The cloud vault passphrase is separate from the Firebase account password. Resetting the Firebase password does not recover a forgotten vault passphrase.
- Local and cloud vaults are separate. Local entries are not automatically transferred when signing in.
- The PIN and biometric lock provide an app-level access barrier; they do not protect against a compromised operating system, rooted device, or memory inspection.
- Browser storage does not provide the same protection as native secure storage.
- Opening an attachment creates a decrypted temporary copy for the external app used to view it.
- LifeVault has not undergone an independent security audit. Do not treat it as a certified password manager or secure messaging product.

## Getting started

### Requirements

- Flutter SDK with a Dart version compatible with the constraint in [`pubspec.yaml`](pubspec.yaml): `>=3.6.0 <4.0.0`.
- Android Studio and the Android SDK for Android development.
- macOS, Xcode, and CocoaPods for iOS development.
- A device or emulator for testing camera, microphone, biometric, and notification features.

### Install and run

From the project directory:

```bash
flutter doctor -v
flutter pub get
flutter analyze
flutter test
flutter devices
flutter run -d <device-id>
```

To run on the connected or default device, use `flutter run` without `-d <device-id>`. Format Dart code with:

```bash
dart format lib test
```

The Android and iOS platform folders are included. If the platform runners are missing and need to be regenerated, run `python tools/bootstrap.py`. The script refuses to overwrite existing platform folders; run `flutter pub get` afterward.

The web target is best treated as a UI preview. Camera capture, OCR, biometrics, and local file operations depend on native platform support and require device-specific testing.

## Optional Firebase setup

Local mode works without Firebase. Configure Firebase to enable account sign-in and cloud sync:

1. Create a Firebase project.
2. In **Authentication → Sign-in method**, enable **Email/Password**.
3. Create a **Cloud Firestore** database and a **Cloud Storage** bucket. Review Firebase's current billing requirements for Storage.
4. Install and authenticate the Firebase CLI, then activate FlutterFire:

   ```bash
   npm install -g firebase-tools
   firebase login
   dart pub global activate flutterfire_cli
   ```

5. From the project root, configure the Firebase apps supported by your development environment:

   ```bash
   flutterfire configure --platforms=android,ios
   flutter pub get
   ```

   FlutterFire generates `lib/firebase_options.dart`. iOS configuration requires macOS and Xcode.

6. Select the Firebase project and deploy the supplied owner-only security rules:

   ```bash
   firebase use --add
   firebase deploy --only firestore:rules,storage
   ```

   Review [`firestore.rules`](firestore.rules) and [`storage.rules`](storage.rules) before deployment. Do not use public test rules for personal data. Verify that separate accounts cannot access one another's records or files.

7. Run LifeVault, create an account, and choose a strong vault passphrase of at least 12 characters. Use the same passphrase on each device that accesses this vault.

The current Firebase client configuration is in [`lib/firebase_options.dart`](lib/firebase_options.dart). Replace it with your own FlutterFire configuration before connecting the app to a different Firebase project. Client configuration is not an administrator credential; never add service-account keys or administrator credentials to the app.

Cloud sync starts when the vault opens, can be triggered manually, and checks for updates every 60 seconds while the app is open when automatic sync is enabled. Offline edits can be queued for later sync. This is foreground polling, not background real-time synchronization.

For additional setup and release guidance, see [`FIREBASE_SETUP.md`](FIREBASE_SETUP.md).

## Backups and restore

LifeVault supports two encrypted export formats:

| Format | Protection and restore behavior |
| --- | --- |
| **Encrypted backup (`.lvault`)** | Encrypted with the current vault key; import it into the same vault. |
| **Portable archive (`.lvportable`)** | Protected by a separate password of at least 12 characters; import it into a local or cloud vault as new entries, with linked IDs remapped. |

Portable archives are limited to 200 MiB and processed in memory. Store the archive password separately and verify that a backup can be restored before relying on it. An exported backup is not a substitute for a tested recovery plan.

## Project structure

```text
lib/
  main.dart          Application entry point, sign-in, navigation, settings, and profile
  workspace.dart     Home, pages, search, calendar, timeline, and finance views
  models.dart        Entry model and shared entry categories
  vault.dart         Encrypted local storage, backups, and Firebase sync
  editor.dart        Entry editing, attachments, capture, OCR, and scanning
  notifications.dart Reminder notification setup
  brand.dart         Shared branding and welcome-screen visuals
  firebase_options.dart Firebase client configuration
test/
  model_test.dart    Entry serialization/search and encryption tests
firestore.rules     Owner-only Firestore access rules
storage.rules       Owner-only Firebase Storage rules
tools/bootstrap.py  Optional Android/iOS runner generator
```

## Known limitations

- Cloud sync reads account entries during synchronization. Frequent polling may increase Firebase reads, and conflicting edits from different devices are not merged.
- Notifications depend on operating-system permissions, scheduling behavior, and battery settings; delivery time is not guaranteed.
- OCR currently recognizes Latin-script text and requires review. It does not automatically extract structured dates or amounts.
- Finance entries are manual records; the app does not connect to banks, process payments, or provide live account balances.
- Each entry supports one attachment, with a maximum attachment size of 25 MiB. Opening an attachment can leave a decrypted temporary copy for the external viewer.
- Portable archives are limited to 200 MiB. Local and cloud vault data do not migrate automatically.

## Development and testing

Run these checks before submitting changes:

```bash
dart format lib test
flutter analyze
flutter test
```

The automated tests cover entry serialization and search, as well as AES-GCM encryption and tamper detection. Test platform-specific flows on the physical device or emulator you intend to support.

## References

- [Flutter documentation](https://docs.flutter.dev/)
- [Firebase setup for Flutter](https://firebase.google.com/docs/flutter/setup)
- [Firestore security rules](https://firebase.google.com/docs/firestore/security/get-started)
- [Firebase Storage security rules](https://firebase.google.com/docs/storage/security)

---

**Developed by Soha Muzammil**
