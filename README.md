# Parwarish.ai

A Flutter app that helps parents and therapists teach children everyday life skills, in English and Urdu.

| Who | Where | What they do |
|---|---|---|
| Parent | Android, iOS | Join a centre, follow daily progress, read reviews, hand the phone to the child |
| Child | Inside the parent app, behind a PIN | Today's activities, games, badges |
| Therapist | Web and mobile | Children, staff, activities, schedule, requests, reviews |
| Staff | Web and mobile | Only the children and sessions assigned to them |
| Admin | Web and mobile | Verify therapists, enable or disable accounts |

## Run it

```bash
flutter pub get
flutter run                              # against Firebase
flutter run --dart-define=DEMO=true      # sample data, nothing is saved
flutter run -d chrome -t lib/main_web.dart   # therapist web portal
```

Demo accounts (password `Demo1234`): `therapist@demo.pk`, `staff@demo.pk`, `parent@demo.pk`, `admin@demo.pk`.

## Set up Firebase (once)

1. Authentication: enable Email/Password. For Google or Apple sign-in, enable those providers too. Google on Android needs your SHA-1 in the project settings, and Apple needs an Apple developer account.
2. Deploy the rules: `firebase deploy --only firestore:rules`.
3. Create the admin: add a user in Authentication, then create the document `users/<that uid>` with `role: "admin"`, `status: "active"`, `name`, `email`.

The new data layout differs from the old app, so old test accounts and records will not appear. Use a fresh database or new accounts.

## Build

```bash
flutter build apk --release
flutter build ipa                                    # needs a Mac
flutter build web --release -t lib/main_web.dart
```

## Test

```bash
flutter test
cd parwarish_backend && pip install fastapi httpx pytest && pytest
```

The Firestore rules are not covered by these tests. Check them in the Firebase console's rules playground or with the emulator.

## Optional backend

`parwarish_backend` (FastAPI) disables sign-ins and deletes parent accounts, which the app cannot do by itself. The app does not call it yet. Run it with `uvicorn main:app` and `GOOGLE_APPLICATION_CREDENTIALS` pointing to a service account file that stays out of git.

See `docs/DESIGN.md` for architecture, data model and rules.

## Team

Final Year Project, built by Muhammad Arslan Jaffer, Laiba Hameed and Aleena Mehmood.
