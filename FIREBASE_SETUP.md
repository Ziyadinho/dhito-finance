# Firebase Setup

This app now supports optional Firebase Authentication + Cloud Firestore sync.
If Firebase is not configured, the app continues to run local-only.

## 1. Create the Firebase project

1. Open the Firebase console.
2. Create a new project on the Spark free plan.
3. Add an Android app with your package name:
   `com.example.finance`

## 2. Enable products

Enable:

- Firebase Authentication
- Cloud Firestore

In Authentication:

- Turn on `Email/Password`

In Firestore:

- Create the database in production mode
- Paste the rules from [firestore.rules](/D:/finance/finance/firestore.rules)

## 3. Pass Firebase config into Flutter

This app reads Firebase config from Dart defines, so you can run it without
committing `google-services.json`.

Required Android defines:

- `FIREBASE_ANDROID_API_KEY`
- `FIREBASE_ANDROID_APP_ID`
- `FIREBASE_ANDROID_MESSAGING_SENDER_ID`
- `FIREBASE_ANDROID_PROJECT_ID`

Optional:

- `FIREBASE_ANDROID_STORAGE_BUCKET`

Example:

```powershell
flutter run `
  --dart-define=FIREBASE_ANDROID_API_KEY=your_api_key `
  --dart-define=FIREBASE_ANDROID_APP_ID=your_app_id `
  --dart-define=FIREBASE_ANDROID_MESSAGING_SENDER_ID=your_sender_id `
  --dart-define=FIREBASE_ANDROID_PROJECT_ID=your_project_id `
  --dart-define=FIREBASE_ANDROID_STORAGE_BUCKET=your_bucket
```

## 4. Expected behavior

- Signed out: app works fully offline with local storage
- Signed in: profile, transactions, accounts, budgets, and categories sync to Firestore
- Offline while signed in: changes are cached locally and uploaded when internet returns
