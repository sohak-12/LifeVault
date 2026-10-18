# LifeVault

> **Subject:** Mobile Application Development
> **Framework:** Flutter (Dart)
> **Status:** 🚧 In Progress

---

## Overview

LifeVault is a personal life management mobile application built with Flutter. It allows users to organize their documents, notes, expenses, and reminders in one place. The app features a modern Material 3 UI with a dark theme for a clean and focused user experience.

---

## Completed Screens ✅

### 1. Login Screen — `login.dart`
- Email and password input fields
- Login button
- "Continue with Google" option
- Link to the Signup screen

### 2. Signup Screen — `signup.dart`
- Email, password, and confirm password fields
- Sign Up button
- "Continue with Google" option
- Link to the Login screen

### 3. Home Screen — `home.dart`
- App header with logo and notification icon
- Welcome banner with gradient card
- Overview stats grid — Documents, Notes, Expenses, Reminders
- Quick Access cards — My Notes, Documents, My Expenses, Reminders
- Recent Activity list
- Upcoming Reminders section
- Bottom Navigation Bar (Home, Search, Saved, Settings)

### 4. Profile Screen — `profile.dart` & `main.dart`
- Profile header with avatar, name, email, and member badge
- Edit Profile button
- Overview stats — Documents, Notes, Saved
- Personal Information section (Name, Email, Phone, Member Since)
- Settings & Preferences — Notifications, Privacy, Appearance, Help
- Log Out button
- Bottom Navigation Bar

---

## Tech Stack

| Technology | Details |
|---|---|
| Framework | Flutter 3.x |
| Language | Dart |
| UI Style | Material 3, Dark Theme |
| Flutter SDK | ^3.13.4 |

---

## Project Structure

```
LifeVault_A2/
└── LifeVault_A2/
    ├── lib/
    │   ├── main.dart       # App entry point + Profile screen
    │   ├── home.dart       # Home screen
    │   ├── login.dart      # Login screen
    │   ├── signup.dart     # Signup screen
    │   └── profile.dart    # Profile screen
    ├── pubspec.yaml
    └── pubspec.lock
```

---

## Pending Work 🔄

The following features are planned and will be implemented progressively alongside the current development.

| # | Feature | Description |
|---|---|---|
| 1 | Navigation Integration | Connect all screens with proper routing (Login → Home → Profile) |
| 2 | Firebase Authentication | Implement Email/Password and Google Sign-In |
| 3 | Notes Feature | Create, edit, and delete personal notes |
| 4 | Documents Feature | File upload and secure storage |
| 5 | Expenses Tracker | Add and view financial transactions |
| 6 | Reminders Feature | Set reminders with local notifications |
| 7 | Search Screen | Global search across all content |
| 8 | Saved / Bookmarks Screen | View and manage saved items |
| 9 | Settings Screen | Manage notifications, privacy, and appearance |
| 10 | Form Validation | Input validation on Login and Signup forms |
| 11 | State Management | Integrate Provider or Riverpod |
| 12 | Responsive UI | Adapt layout for different screen sizes |

---

## How to Run

```bash
cd LifeVault_A2
flutter pub get
flutter run
```

---

*LifeVault — Version 1.0.0*
