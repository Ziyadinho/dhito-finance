# Dhito Financial Application

Personal Finance Tracker built in Flutter/Dart. Tracks income, expenses, budgets, and reports — fully offline, no server needed.

---

## Features

- Accounts (Cash, Mobile Money, Bank, Savings, Credit)
- Transactions with categories, descriptions, and dates
- Monthly Budgets with progress bars and over-budget alerts
- Reports (This Week / Month / 3 Months / Year) with pie charts
- Daily Notifications reminder
- Biometric Lock (Face ID / Fingerprint)
- Animated Onboarding
- Offline-first — SharedPreferences local storage, no internet required

---

## Prerequisites

| Tool | Version | Download |
|------|---------|----------|
| Flutter SDK | 3.22 or higher | https://docs.flutter.dev/get-started/install |
| Dart | 3.2+ (included with Flutter) | — |
| Android Studio | Latest | https://developer.android.com/studio |
| Java JDK | 17 | https://adoptium.net |

---

## Quick Start

### 1. Install Flutter

Follow the official guide for your OS:
https://docs.flutter.dev/get-started/install

After installing, verify everything works:
```bash
flutter doctor
```
Fix any issues it reports before continuing.

### 2. Unzip and open the project

```bash
unzip FinanceMe_Flutter.zip
cd FinanceMe_Flutter
```

### 3. Install dependencies

```bash
flutter pub get
```

### 4. Run on Android Emulator

Start your emulator in Android Studio first, then:

```bash
flutter run
```

### 5. Run on Physical Device

Enable USB Debugging on your phone, connect via USB, then:

```bash
flutter run
```

---

## Build a Release APK

```bash
flutter build apk --release
```

Output: `build/app/outputs/flutter-apk/app-release.apk`

Install it on any Android device directly — no Play Store needed.

## Build for iOS (Mac only, requires Xcode)

```bash
flutter build ios --release
```

---

## Project Structure

```
lib/
├── main.dart                  Entry point, Provider setup
├── app.dart                   Router (go_router) + shell navigation
├── theme/
│   └── app_theme.dart         Dark theme: #0A0E1A bg, #141827 cards
├── models/
│   ├── transaction.dart       Transaction model + JSON serialization
│   ├── account.dart           Account model + types
│   ├── category.dart          All income & expense categories
│   ├── budget.dart            Budget + BudgetStatus models
│   └── user_profile.dart      User profile + supported currencies
├── providers/
│   ├── finance_provider.dart  Transactions & accounts state (SharedPreferences)
│   ├── user_provider.dart     User profile & settings
│   └── budget_provider.dart   Monthly budget limits + alert detection
├── screens/
│   ├── onboarding_screen.dart 3-slide intro + name/email form
│   ├── home_screen.dart       Balance card, quick actions, recent transactions
│   ├── transactions_screen.dart List with swipe-to-delete, filter by type
│   ├── reports_screen.dart    Period selector, pie chart, category breakdown
│   ├── budget_screen.dart     Budget cards, progress bars, set limits modal
│   ├── accounts_screen.dart   Account cards with balances, delete
│   ├── profile_screen.dart    Security, notifications, currency, data
│   ├── add_transaction_screen.dart Add income/expense with budget alert
│   └── add_account_screen.dart    Create new account
└── widgets/
    └── category_icon_widget.dart  Reusable icon + progress bar widgets
```

---

## Local Storage Keys (SharedPreferences)

| Key | Contents |
|-----|----------|
| `finance_transactions_v2` | All transactions (JSON) |
| `finance_accounts_v2` | All accounts (JSON) |
| `finance_user_v1` | User profile & settings (JSON) |
| `finance_budgets_v1` | Monthly budget limits (JSON) |

---

## Dependencies

| Package | Purpose |
|---------|---------|
| `provider` | State management |
| `shared_preferences` | Offline local storage |
| `go_router` | Declarative navigation |
| `local_auth` | Biometric authentication |
| `flutter_local_notifications` | Daily reminder notifications |
| `fl_chart` | Pie chart in Reports |
| `intl` | Date & currency formatting |
| `google_fonts` | Inter font |
| `uuid` | Unique ID generation |

---

## Troubleshooting

**`flutter doctor` shows issues**
Fix each issue it lists — most are missing SDK tools or licenses.

**Build fails — Gradle error**
Make sure Java 17 is installed and `JAVA_HOME` points to it.

**`flutter run` shows no devices**
Either start an emulator in Android Studio, or connect a device with USB Debugging on.

**`flutter pub get` fails**
Check your internet connection. If on a corporate network, you may need to set `PUB_HOSTED_URL`.

**Biometrics not working on emulator**
Set up a fingerprint in the emulator: Settings → Security → Fingerprint. On Android emulator: Extended Controls → Fingerprint.
