# Parwarish.ai

A bilingual (English and Urdu) app that helps children with autism practise everyday life skills, and keeps their parents and therapists on the same page.

Live portal for therapists: https://parwarish-ai.web.app

## Why it matters

Skills like washing hands, getting dressed or packing a bag take a lot of repetition. A child may see a therapist only a few hours a week, so much of that practice happens at home, where parents often don't know what was covered or how it went. Notes on paper and messages get lost, and a therapist has little to go on before the next session.

Parwarish puts the plan and the results in one place:

- The therapist sets the day's tasks.
- The child does them on the parent's phone.
- The parent sees what was done, and reads the therapist's remarks.
- The therapist sees how the child took part and adjusts the next tasks.

Parwarish supports therapy. It does not diagnose anything and does not replace a therapist. Parent and child screens carry no diagnostic labels.

## What's in it

### For parents (phone app)

- A short animated welcome on first launch
- Join a verified centre by sending a request, or with a code from the centre
- Daily progress, the last 7 days, recent activity and the therapist's published reviews
- A PIN-locked child space, so the child can't wander into parent screens

### For children

- "My Day": the tasks set for today
- 20 games covering daily living, sorting, language, social and behaviour skills, early academics and calming down
- A buddy to pick, badges, and a streak for each day they come back

### For therapists (web and phone)

- Approve parent requests or add a family directly
- A page for each child with analytics, activities, games and daily review
- Custom activities alongside the built-in games
- Weekly schedule for staff and children, with no double booking
- Staff invitations, with each staff member limited to their own children

### For the admin

- Check therapist registration details (AHPC or PMDC) and approve or reject centres
- Disable accounts

## Privacy and security

- Email verification on sign-up, and Google sign-in
- Therapists cannot use the portal until an admin approves them
- Staff can only join by invitation
- Firestore security rules enforce who can read and write each record, so the checks don't depend on the app alone
- The app ships with no sample data

## Built with

Flutter, Firebase Authentication and Cloud Firestore. An optional FastAPI service in `parwarish_backend` handles account deletion; the app does not call it yet.

## Run it

```bash
flutter pub get
flutter run                                   # parent and child app on a phone
flutter run -d chrome -t lib/main_web.dart    # therapist web portal
```

## Set up Firebase (once)

1. Enable Email/Password in Authentication, and Google if you want Google sign-in. Android needs your SHA-1 in the project settings.
2. For Google sign-in on the web, add `https://<your-site>/__/auth/handler` to the redirect URIs of the Google web client, and list your sites in `lib/main.dart`.
3. Publish `firestore.rules`.
4. Create the admin: add a user, verify the email, then create `users/<uid>` with `role: "admin"`, `status: "active"`, `name` and `email`.

## Build and publish

```bash
flutter build apk --release
python3 tool/deploy_web.py path/to/key.json          # therapist portal
python3 tool/deploy_web.py path/to/key.json iphone   # parent app preview for iPhone
```

Keep the service account key outside the repository. Vercel also builds the portal on every push to `main`.

## Test

```bash
flutter test
firebase emulators:exec --only firestore --project demo-parwarish "node tool/rules_test.mjs"
cd parwarish_backend && pip install fastapi httpx pytest && pytest
```

## Not included yet

- AI features
- Push notifications (alerts show inside the app only)
- A native iOS release

Architecture and data model are in [docs/DESIGN.md](docs/DESIGN.md).

## Team

Final Year Project at Air University, Islamabad, by Muhammad Arslan Jaffer, Laiba Hameed and Aleena Mehmood.
