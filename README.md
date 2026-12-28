<div align="center">

<img src="assets/images/app_logo.png" alt="Parwarish.ai logo" width="120">

# Parwarish.ai

***Everyday skills, practised together.***

A bilingual (**English** and **اردو**) app that helps children with autism practise daily life skills,<br>
and keeps their parents and therapists on the same page.

![Flutter](https://img.shields.io/badge/Flutter-3.50-02569B?logo=flutter&logoColor=white)
![Firebase](https://img.shields.io/badge/Firebase-Auth%20%2B%20Firestore-FFCA28?logo=firebase&logoColor=black)
![Platforms](https://img.shields.io/badge/Platforms-Android%20%7C%20Web-0F7C7C)
![Status](https://img.shields.io/badge/Final%20Year%20Project-2026-6558C4)

**[Open the therapist portal](https://parwarish-ai.web.app)**

[Why it matters](#why-it-matters) · [How it works](#how-it-works) · [Screens](#screens) · [Features](#features) · [Security](#privacy-and-security) · [Run it](#run-it-yourself) · [Team](#team)

</div>

---

## Why it matters

Skills like *washing hands*, *getting dressed* or *packing a bag* take a lot of repetition. A child may see a therapist only a few hours a week, so much of that practice happens **at home**, where parents often don't know what was covered or how it went. Paper notes and messages get lost, and the therapist has little to go on before the next session.

> **Parwarish puts the plan and the results in one place**, so home and centre work from the same page.

> [!IMPORTANT]
> Parwarish **supports** therapy. It *does not* diagnose anything and *does not* replace a therapist. Parent and child screens carry **no diagnostic labels**.

## How it works

```mermaid
flowchart LR
    T([Therapist]) -- "sets today's tasks" --> C([Child])
    C -- "plays and practises" --> P([Parent])
    P -- "follows progress" --> T
    T -- "sends a PDF report" --> P
```

1. The **therapist** sets the day's tasks.
2. The **child** does them on the parent's phone.
3. The **parent** sees what was done and reads the therapist's remarks.
4. The **therapist** sees how the child took part and adjusts what comes next.

## Screens

| Parent | Progress | Child space | A game |
|:--:|:--:|:--:|:--:|
| <img src="docs/screenshots/parent-home.png" width="200" alt="Parent dashboard"> | <img src="docs/screenshots/analytics.png" width="200" alt="Weekly progress"> | <img src="docs/screenshots/child-space.png" width="200" alt="Child space"> | <img src="docs/screenshots/game.png" width="200" alt="Pack Backpack game"> |

**Therapist portal**

<img src="docs/screenshots/portal.png" alt="Therapist portal" width="840">

<sub>Names in these pictures are made up.</sub>

## Features

### Parents <sub>(phone app)</sub>

- A short **animated welcome** on first launch
- Join a verified centre by *sending a request* that the therapist approves
- Today's progress, **games completed and tasks done** by week or month, and *where more help was needed*
- Every report from the therapist kept as a **PDF** to open, save, print or share, in English or Urdu
- A **PIN-locked child space**, so the child can't wander into parent screens
- Language, colour, dark mode and text size, set per phone

### Children

- **My Day:** a *First, Then* card and a star for each finished task
- **20 games** across daily living, sorting, language, social and behaviour skills, early academics and calming down
- Answers change place every time, so the child learns the answer and *not where it sits*
- A wrong try gives a hint, never a "wrong" sound
- A *secret friend* to pick, **badges** they keep, and a **streak** for each day they come back

### Therapists <sub>(web and phone)</sub>

- Approve parent requests or add a family directly
- A page for each child: **analytics**, **activities**, **games** and **daily reports**
- Goals open the game that practises them, and your own activities sit alongside
- A weekly schedule with *no double booking*
- Staff invitations, with each staff member limited to **their own children**

### Admin

- Check therapist registration (**AHPC** or **PMDC**), and approve, reject or suspend centres
- Disable accounts
- An **activity log** of approvals, removals and access changes that nobody can edit

## Who can do what

| | Parent | Therapist | Staff | Admin |
|:--|:--:|:--:|:--:|:--:|
| Follow a child's progress | own child | centre | assigned | |
| Assign tasks | | **yes** | assigned | |
| Send reports | | **yes** | *drafts only* | |
| Manage staff | | **yes** | | |
| Approve centres | | | | **yes** |

## Privacy and security

- **Email verification** before anything else opens, plus Google sign-in
- Therapists **cannot use the portal** until an admin approves them, and staff join **by invitation only**
- **Firestore security rules** repeat every check on the server: who may write, which fields, and how long. A changed app gets refused. *186 checks*, most of them attacks, run against them in `tool/rules_test.mjs`
- Steps that belong together are saved **together or not at all**
- A child set up by a therapist opens only for the parent who **confirmed that email address**
- Common passwords are refused, and a wrong PIN locks for longer each time
- The portal **signs out by itself** after 30 minutes without use
- Camera pictures of the child are *never recorded or uploaded*
- The app ships with **no sample data**

## Built with

| Layer | Technology |
|:--|:--|
| App and web portal | **Flutter** |
| Sign-in | **Firebase Authentication** |
| Database | **Cloud Firestore** |
| Optional service | **FastAPI** (`parwarish_backend`), *not called by the app yet* |

## Run it yourself

```bash
flutter pub get
flutter run                                   # parent and child app on a phone
flutter run -d chrome -t lib/main_web.dart    # therapist web portal
```

<details>
<summary><b>Set up Firebase</b> (once)</summary>
<br>

1. Enable **Email/Password** in Authentication, and **Google** if you want Google sign-in. Android needs your SHA-1 in the project settings.
2. For Google sign-in on the web, add `https://<your-site>/__/auth/handler` to the redirect URIs of the Google web client, and list your sites in `lib/main.dart`.
3. Publish `firestore.rules` (see *Build and publish*).
4. Create the admin: add a user, verify the email, then create `users/<uid>` with `role: "admin"`, `status: "active"`, `name` and `email`.

</details>

<details>
<summary><b>Build and publish</b></summary>
<br>

```bash
flutter build apk --release
python3 tool/deploy_web.py path/to/key.json all      # database rules, portal and iPhone link
python3 tool/deploy_web.py path/to/key.json rules    # or one at a time: rules,
python3 tool/deploy_web.py path/to/key.json          # therapist portal,
python3 tool/deploy_web.py path/to/key.json iphone   # parent app preview for iPhone
```

> [!CAUTION]
> Keep the service account key **outside the repository**.

Vercel also builds the portal on every push to `main`.

To present the app with something in it, `python3 tool/demo_data.py path/to/key.json` adds one demo parent with two children to the live database, and `remove` at the end takes them out again.

</details>

<details>
<summary><b>Test</b></summary>
<br>

```bash
flutter test
firebase emulators:exec --only firestore --project demo-parwarish "node tool/rules_test.mjs"
firebase emulators:exec --only firestore --project demo-parwarish "flutter test test/rules_flow_test.dart"
cd parwarish_backend && pip install fastapi httpx pytest && pytest
```

</details>

## Not included yet

- [ ] AI features
- [ ] Push notifications (*alerts show inside the app only*)
- [ ] A native iOS release

Architecture and data model: **[docs/DESIGN.md](docs/DESIGN.md)**

## Team

<div align="center">

**Muhammad Arslan Jaffer** · **Laiba Hameed** · **Aleena Mehmood**

*Final Year Project, Air University, Islamabad*

</div>
