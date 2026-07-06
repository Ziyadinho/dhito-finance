# Dhito Financial Application

<!-- <p align="center">
  <img src="assets/images/logo.png" width="92" alt="Dhito Finance logo" />
</p> -->

<p align="center">
  Offline-first personal finance tracking built with Flutter.
</p>

<p align="center">
  <img src="docs/readme/hero.svg" alt="Dhito Finance dashboard preview" />
</p>

## Latest

Current app version: `1.1.2+4`

Recent updates include:

- Redesigned bottom app dock with a large centered add transaction action.
- Clear dashboard profile entry with underlined `Profile` label.
- Improved light theme colors, contrast, cards, and text readability.
- Redesigned Accounts page with compact overview card.
- Accounts period filter: `Daily`, `Weekly`, and `Monthly`, with `Monthly` selected by default.
- Cleaner toast alerts and dock button polish.
- Android release APK build verified.

## Preview

<p align="center">
  <img src="docs/readme/accounts-periods.svg" alt="Accounts period UI preview" />
</p>

<p align="center">
  <img src="docs/readme/architecture.svg" alt="Dhito Finance app architecture" />
</p>

## Features

- Offline-first income and expense tracking.
- Accounts for cash, mobile money, banks, savings, credit cards, and other wallets.
- Daily, weekly, and monthly account activity summaries.
- Transaction categories, descriptions, dates, and swipe-to-delete lists.
- Monthly budgets with progress status and budget alerts.
- Reports with period filters and category breakdowns.
- Light and dark theme support.
- Biometric lock with device fingerprint or face authentication.
- Daily reminder notifications.
- Optional Firebase Auth and Firestore cloud sync.
- Local persistence with `SharedPreferences`.

## Tech Stack

| Area | Technology |
| --- | --- |
| App | Flutter, Dart |
| Routing | `go_router` |
| State | `provider` |
| Local storage | `shared_preferences` |
| Charts | `fl_chart` |
| Auth lock | `local_auth` |
| Notifications | `flutter_local_notifications`, `timezone` |
| Cloud sync | `firebase_auth`, `cloud_firestore` |

## Requirements

| Tool | Version |
| --- | --- |
| Flutter | 3.22 or newer |
| Dart | 3.2 or newer |
| Android Studio | Latest stable |
| Java JDK | 17 recommended |

Check your environment:

```bash
flutter doctor
```

## Setup

Install dependencies:

```bash
flutter pub get
```

Run the app:

```bash
flutter run
```

Run static analysis:

```bash
flutter analyze
```

## Build

Build a release APK:

```bash
flutter build apk --release
```

Output:

```text
build/app/outputs/flutter-apk/app-release.apk
```

Build an Android App Bundle for Play Store distribution:

```bash
flutter build appbundle --release
```

Output:

```text
build/app/outputs/bundle/release/app-release.aab
```

Note: the current Android release config signs with the debug key. Configure a real release keystore before Play Store publishing.

## Firebase

Firebase is optional for local-only use, but the project includes Firebase Auth and Firestore integration for cloud sync.

Files and setup references:

- `google-services.json`
- `firestore.rules`
- `FIREBASE_SETUP.md`

If Firebase is unavailable, the app still runs with local offline storage.

## Project Structure

```text
lib/
  app.dart                         App router, shell, bottom dock
  main.dart                        Provider and Firebase bootstrap
  models/                          Accounts, transactions, budgets, categories
  providers/                       App state and persistence logic
  screens/                         Home, accounts, transactions, reports, budget, profile
  services/                        Firebase and notification services
  theme/app_theme.dart             Light and dark theme tokens
  utils/formatters.dart            Currency and date formatting
  widgets/                         Shared UI widgets and toast alerts

assets/
  images/logo.png                  App logo

docs/readme/
  hero.svg                         README dashboard vector
  accounts-periods.svg             README accounts vector
  architecture.svg                 README architecture vector
```

## Local Data Keys

| Key | Purpose |
| --- | --- |
| `finance_transactions_v2` | Stored transactions |
| `finance_accounts_v2` | Stored accounts |
| `finance_user_v1` | User profile and preferences |
| `finance_budgets_v1` | Monthly budget limits |

## Useful Commands

```bash
flutter clean
flutter pub get
flutter analyze
flutter build apk --release
```

## Troubleshooting

If Gradle fails, run:

```bash
flutter clean
flutter pub get
```

If no Android device appears:

```bash
flutter devices
```

If biometrics do not work in an emulator, add an enrolled fingerprint in the emulator security settings first.

## License

Private project. Add a license file before publishing publicly.
