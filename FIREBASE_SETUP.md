# Firebase setup for LifeVault

LifeVault supports local vaults without Firebase. Cloud sign-in and synchronization require a Firebase project and valid client configuration in `lib/firebase_options.dart`. The checked-in file contains FlutterFire client configuration; it is not an administrator credential. Never add service-account keys or other administrator credentials to the app or repository.

## 1. Create the Firebase project

1. Create a project in the [Firebase console](https://console.firebase.google.com/).
2. In **Authentication → Sign-in method**, enable **Email/Password**.
3. Create a **Cloud Firestore** database in production mode.
4. Create a **Cloud Storage** bucket. Check Firebase's current billing requirements before enabling Storage.

## 2. Configure the app

From PowerShell in the project root:

```powershell
npm install -g firebase-tools
firebase login
dart pub global activate flutterfire_cli
flutterfire configure --platforms=android,ios,web
flutter pub get
```

Select your Firebase project when prompted. The CLI replaces `lib/firebase_options.dart` and registers the selected apps. iOS builds require macOS and Xcode. Re-run `flutterfire configure` when adding Firebase products or platforms.

If `flutterfire` is not found, add `%LOCALAPPDATA%\Pub\Cache\bin` to your Windows PATH and reopen PowerShell.

## 3. Deploy owner-only rules

Review `firestore.rules` and `storage.rules`, then run:

```powershell
firebase use --add
firebase deploy --only firestore:rules,storage
```

Select the project you created. Never use public test rules for personal data. Test account A and account B with the Firebase Rules Simulator or Emulator Suite to confirm each account can access only its own records and files.

## 4. Run and verify

```powershell
flutter doctor -v
flutter analyze
flutter test
flutter run -d chrome --web-port 53518
```

For the complete native features, install Android Studio and its SDK, connect an Android device or start an emulator, then run `flutter run -d <device-id>`. Test account creation, sign-in, the independent 12-character vault passphrase, sync, encrypted attachments, offline edits, restore, and account isolation. Keep the vault passphrase: a Firebase password reset does not decrypt the vault.

## Release gate

Before public distribution, replace the Android debug signing configuration with a private release keystore, test on physical devices, check accessibility and permissions, run the full test suite, and complete an independent security review. The current browser build is a presentation preview; it does not exercise native camera, OCR, biometrics, or file backup flows.

Official references: [FlutterFire setup](https://firebase.google.com/docs/flutter/setup), [Firestore security rules](https://firebase.google.com/docs/firestore/security/get-started), [Storage security rules](https://firebase.google.com/docs/storage/security).
