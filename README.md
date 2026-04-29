# Bamboo — AI Food Journal App

Bamboo is a Flutter-based food journal that turns free‑form meal notes into nutrition insights. Log meals in plain language, let the AI estimate calories and macros, and track daily totals, streaks, and saved meals. The app is offline‑first with optional Firebase sync and Google Sign‑In.

## Table of contents
- [Features](#features)
- [Tech stack](#tech-stack)
- [Project structure](#project-structure)
- [Getting started](#getting-started)
- [Configuration](#configuration)
- [How to use](#how-to-use)
- [Development commands](#development-commands)
- [Notes](#notes)

## Features
- **AI nutrition estimates**: OpenRouter models convert meal text into calories, macros, and a short summary.
- **Daily journal flow**: Quick entry list for the selected date with inline editing.
- **Totals & breakdowns**: Per‑meal detail sheets and daily macro totals (calories, protein, carbs, fat, fiber, sugar, sodium).
- **Streak tracking**: Counts consecutive logged days and shows a heatmap of logged dates.
- **Saved meals**: Favorite meals and add them back to today with one tap.
- **Goal profile**: Stores age, height, weight, goal weight, and macro targets; AI can recommend targets with a fallback formula.
- **Dark mode**: AMOLED‑friendly theme option in Settings.
- **Swipe actions**: Save or delete entries via swipe gestures.
- **Optional cloud sync**: Google Sign‑In + Firestore sync when Firebase is configured.
- **Offline‑first**: Local persistence via SharedPreferences keeps the app usable without cloud setup.
- **Plan screen**: Free vs Pro plan UI with pricing and feature callouts (local toggle only).

## 📸 Screenshots
<table>
<tr>
<td><img src="https://github.com/user-attachments/assets/e1d32280-8b2c-400e-b75c-6a979bddcd61" height="500"/></td>
<td><img src="https://github.com/user-attachments/assets/c70160d9-4536-4c17-8607-bfd1514c39ad" height="500"/></td>
<td><img src="https://github.com/user-attachments/assets/bdf681e0-0d71-4def-ab9f-0dfc3bd282b6" height="500"/></td>
</tr>

<tr>
<td><img src="https://github.com/user-attachments/assets/7a5a4eeb-72d8-4ee5-969e-df99a14e74bc" height="500"/></td>
<td><img src="https://github.com/user-attachments/assets/f36fcec6-f8ca-4231-b956-ee00463ca108" height="500"/></td>
<td><img src="https://github.com/user-attachments/assets/f9e08380-567b-4f8e-b559-ba42e41732f4" height="500"/></td>
</tr>
</table>





## Tech stack
- **Flutter / Dart** for UI and state management.
- **Firebase Auth + Google Sign‑In** for authentication.
- **Cloud Firestore** for syncing journal state.
- **OpenRouter API** for AI nutrition analysis and goal suggestions.
- **SharedPreferences** for local persistence.

## Project structure
```
lib/
  app.dart                  # App bootstrap + dependency wiring
  app_config.dart           # App name, icon, OpenRouter settings
  controllers/              # Journal state and app logic
  models/                   # Data models (entries, nutrition, profile)
  services/                 # Local storage, OpenRouter, Firebase sync
  views/                    # Screens and UI components
```

## Getting started
### Prerequisites
- Flutter SDK (Dart 3.11+)
- A configured Firebase project (optional for sign‑in and sync)
- An OpenRouter API key for AI analysis

### Install
```bash
flutter pub get
```

### Run
```bash
flutter run
```

## Configuration
### OpenRouter (AI analysis)
Edit `lib/app_config.dart`:
- `openRouterApiKey`: Replace with your own key.
- `openRouterModels`: Adjust model fallbacks if desired.

> **Security note:** Do not commit production API keys. Consider loading secrets from build‑time env or secure storage for real deployments.

### Firebase (optional sync + Google Sign‑In)
The app gracefully runs without Firebase, but sign‑in and cloud sync require setup:
1. Create a Firebase project and add Android/iOS/Web apps.
2. Add platform config files:
   - Android: `android/app/google-services.json`
   - iOS: `ios/Runner/GoogleService-Info.plist`
   - Web: Firebase config in your web index (or use FlutterFire CLI)
3. Follow the FlutterFire setup guide and ensure `Firebase.initializeApp()` can run without errors.

## How to use
1. Launch the app and complete the profile setup (age, height, weight, goals).
2. Add meal entries (be descriptive for better AI results).
3. Submit an entry to trigger AI analysis.
4. Tap an analyzed entry or the totals card for details.
5. Swipe right to save a favorite meal; manage favorites in **Settings → Saved Meals**.
6. Optional: Sign in with Google to sync data across devices.

## Development commands
```bash
flutter analyze
flutter test
flutter build apk   # or flutter build ios / flutter build web
```

## Notes
- The app keeps working if Firebase is missing; cloud features simply stay disabled.
- AI analysis depends on OpenRouter availability and network connectivity.
- Data is stored locally and synced to Firestore only when signed in.
