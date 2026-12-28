# PitStop AI
Flutter vehicle management app with a FastAPI backend. Open `pitstop1` for Flutter and `ai_backend` for Python. See `docs/PitStop-Team-Guide.pdf` for the walkthrough.

## Review the submission
The three uploads form one project. Upload groups describe packaging only. Use `CONTENTS.txt` to check the merged tree. The original Windows packaging utilities are optional and are not part of the setup.

| Upload | Main files |
|---|---|
| 1 | App entry, navigation, sign-in, Firebase client integration, data sync, Android and web |
| 2 | Feature modules, workshop search UI, reports, settings, assets, Flutter tests and iOS |
| 3 | FastAPI, AI client, hosted authentication, backend tests, desktop scaffolding and demo materials |

For a demo use `docs/Demo-Bill.png`. Expected amounts are PKR 3,200 for Engine Oil - 4 Litres, 600 for Oil Filter and 700 for Labour. The line total is PKR 4,500. Only labour exceeds its example limit. OCR may vary. These are classroom examples, not market prices.

To run the app, first obtain the Firebase client configuration privately. The Python unit tests below can run independently of Flutter. Keep the original GitHub deployment separate from this class submission.

## Source snapshot

This is a reconstructed source snapshot for the student team. It combines the available Flutter platform project, feature updates, icon assets, online Android patch, Pakistan workshop backend and authenticated Vercel entry point. It is not a byte-for-byte export of the laptop, deployed Vercel project or live database. The included Firestore rules are the available source version. Compare them with the Firebase console before considering changes. No database dump, signing key, server secrets or Python environment is supplied.

## Android development

1. Extract to a short writable path. Open **pitstop1** as the Flutter project. The original Windows environment used Flutter 3.47.2, Dart 3.13.2 and Android SDK build tools 36. Run `flutter doctor -v` and check the Android toolchain. The Gradle wrapper and reduced-memory settings are included.
2. Check for `pitstop1/lib/firebase_options.dart` and `pitstop1/android/app/google-services.json`. The source ZIP contains redacted .example templates. Obtain both generated files separately from the authorized project owner or use the owner's private developer package. Do not rename unfilled templates. For your own project run `flutterfire configure` in pitstop1, register Android com.example.pitstop1, set up Email/Password authentication and Firestore and review firestore.rules. For Google login register the signing certificate of your own build. An independent Firebase project needs its own matching backend settings and domain in lib/pit_online.dart.
3. From pitstop1 run the commands below, or double-click Build-Android.cmd at the package root for a debug APK. The launcher reuses existing PitStop D/E caches when present. An Internet connection is required. The source-only download regenerates pubspec.lock on first package resolution.

```powershell
flutter pub get
flutter test
flutter devices
flutter build apk --debug
```

Output is `build/app/outputs/flutter-apk/app-debug.apk`. A different developer's signing key may prevent an in-place update. Avoid uninstalling if unsynced data matters. Release signing is not configured for distribution. The included native folders other than Android have not been validated. Build-Android.cmd is for team testing only.

## Backend and web

For local Chrome testing, open PowerShell in ai_backend. Python 3.12 matches the packaged Vercel configuration.

```powershell
py -3.12 -m venv .venv
.\.venv\Scripts\python.exe -m pip install -r requirements.txt
.\.venv\Scripts\python.exe -m unittest discover -v
.\.venv\Scripts\python.exe run.py
```

run.py prompts privately for an optional Gemini key. Keep this server on 127.0.0.1 only. Check http://127.0.0.1:8000/health. Run `flutter run -d chrome` from pitstop1 in a second window with Firebase web configuration available. The Android build uses the online API and does not need this local server. Android sends a Firebase ID token to the HTTPS host in pit_online.dart. Browser and desktop development use the local API. Local headers are not authentication.

## Vercel deployment for the owner

Use ai_backend as the root directory and FastAPI as the preset. The pyproject.toml entry point must be render_app:app. Never publish main:app directly. Set Production secrets in the Vercel dashboard, never in Dart, Git or screenshots.

| Variable | Meaning |
|---|---|
| FIREBASE_PROJECT_ID | Must match the client Firebase project |
| PITSTOP_ALLOWED_UIDS | Comma-separated approved Firebase user IDs |
| GEMINI_API_KEY | Private server key, supplied only by the owner |
| GEMINI_MODEL / GEMINI_FALLBACK | Optional model overrides |

After a new tester signs up, verify the email in Firebase Authentication, append their UID without removing existing entries, save and redeploy. Revoke access by removing the UID and redeploying. Do not give testers admin access. Review production permissions before sharing beyond the class.

- GET https://pit-stop-backend.vercel.app/health checks configuration presence only. It does not prove a token or Gemini call works.
- POST /chat, /warning, /bill, /workshops and /local-repairs require an approved login online. 401 means sign in again. For 403 check the approved list. For 429 wait and review quota. The in-memory 10 per minute guard is per running instance, not a global billing limit.
- Local bill OCR uses Tesseract if available and otherwise may send the image to Gemini. The optional build_index.py requires osmium separately, network and disk space. The large Pakistan index is not supplied. Android uses online workshop search plus the saved list. Map data is from OpenStreetMap contributors.
- Test with USB removed. Ask a fresh general car question, scan a non-sensitive image and check the result, verify Maintenance totals and confirm unauthorized users cannot access AI. Use docs/PitStop-Team-Checklist.csv.

## Code map

| Location | Responsibility |
|---|---|
| lib/main.dart, auth.dart, core.dart | Routes, Firebase sign-in, vehicle state and Firestore sync |
| lib/screens.dart, ai.dart, pit_online.dart | Core screens, scanners, chat, Android token transport |
| lib/nearby.dart, contacts.dart, pk_places.dart, booking*.dart | Pakistan locations, workshop list and booking requests |
| lib/alerts.dart, vault*.dart, resale*.dart | Reminders, documents, estimate calculations |
| lib/report*.dart, premium*.dart, pit_preferences.dart, pit_urdu.dart | PDF reports, demo plan, theme and translations |
| ai_backend/main.py, index_api.py, render_app.py | Local handlers, optional repair index and hosted authentication |

Service record editing, review photos and Premium checkout include demo behavior. A booking is a request until the workshop confirms. No real payment is taken. The online Android app requires project-owner approval for each team member's AI access.
