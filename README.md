<div align="center">

# 🌱 Parwarish.ai

**A gentle, bilingual (English / اردو) growth and daily-routine companion for children, their parents, and their therapists.**

Built with Flutter · Firebase · FastAPI

![Flutter](https://img.shields.io/badge/Flutter-3.x-02569B?logo=flutter&logoColor=white)
![Dart](https://img.shields.io/badge/Dart-%3E%3D3.0-0175C2?logo=dart&logoColor=white)
![Firebase](https://img.shields.io/badge/Firebase-Auth%20%7C%20Firestore-FFCA28?logo=firebase&logoColor=black)
![Platforms](https://img.shields.io/badge/Platforms-Android%20%7C%20iOS%20%7C%20Web-4FB6AC)
![Status](https://img.shields.io/badge/Status-Final%20Year%20Project-8E7CC3)

</div>

---

## 📖 About

**Parwarish** (پرورش) means *nurturing* or *upbringing* in Urdu.

Parwarish.ai helps children build everyday life skills through short, calm, playful activities. A child's therapist sets the goals, the child plays guided lessons and mini-games on a phone or tablet, and the parent sees simple daily progress and tips for practice at home.

The child experience is **sensory-friendly**: soft colours, large touch targets, little visual clutter, instant positive feedback, and no "fail" screens. All child and parent screens use positive, growth-focused language.

---

## ✨ Features

### 👧 Child app (mobile)
- **Virtual pet companion** – an animated (Lottie) friend whose mood grows as the child completes daily tasks.
- **Daily timeline** – Morning, Afternoon and Evening routines, filled from the goals the therapist assigns.
- **Guided interactive lessons** – step-by-step, with bilingual text-to-speech, voice answers, breathing timers and camera tasks.
- **Life-skill and sensory mini-games**
  | Area | Games |
  | --- | --- |
  | Hygiene | Squeaky Clean Hands, Toothbrush Hero |
  | Routine & organisation | Pack the School Bag, Toy Chest Cleanup |
  | Thinking & motor skills | Shape Tower, Fruit Merge |
  | Calm & self-regulation | Pop Bubbles, The Breathing Flower |
- **Streaks and badges** – rewards for coming back day after day.

### 👨‍👩‍👧 Parent app (mobile)
- **Switch between children** if more than one child is enrolled.
- **Daily activity view** – lessons and games done, time spent, how the child interacted (voice, touch, camera) and streaks.
- **Therapist daily review** – end-of-day highlights, progress summary and home-practice tips.

### 🩺 Therapist and Admin portal (web)
- **Child profile registry** – create, edit and link child profiles to parents.
- **Goal studio** – assign goals across **22 developmental areas** (fine motor, gross motor, communication, self-care, emotional regulation, and more). Goals turn into scheduled lessons and games automatically.
- **Session inspector** – review accuracy, retries, duration and interaction mode for each day.
- **Parent report publisher** – send a daily summary and home tips straight to the parent app.
- **Admin tools** – manage users and therapists, child accounts and domain settings.

### 🌐 Across the app
- Full **English and Urdu** support, with right-to-left layout for Urdu.
- Light and dark mode, colour themes (default: Calm Lagoon teal) and adjustable text size.
- Works offline with Firestore offline sync.

---

## 🔐 Roles and platforms

| Role | Platform | What they can do |
| --- | --- | --- |
| Child | Mobile app | Lessons, mini-games, pet companion, timeline, streaks, badges |
| Parent | Mobile app | Child switcher, activity history, therapist reviews |
| Therapist | Web portal | Child profiles, goal assignment, session review, daily reports |
| Admin | Web portal | User and therapist management, account and domain settings |

> Parents cannot create or delete child profiles. Only therapists and admins can.

---

## 🛠️ Tech stack

| Layer | Technology |
| --- | --- |
| App | Flutter & Dart (Android, iOS, Web) |
| Auth | Firebase Authentication, Google Sign-In, Sign in with Apple |
| Database | Cloud Firestore (real-time + offline) |
| Backend API | Python FastAPI + Firebase Admin SDK (`parwarish_backend/`) |
| Animation | `lottie`, `flutter_animate` |
| Voice & media | `flutter_tts`, `speech_to_text`, `camera`, `video_player` |
| Local storage | `shared_preferences` |

---

## 📁 Project structure

```
Parwarish-ai/
├── lib/
│   ├── main.dart              # App entry, theme and role-based routing
│   ├── core/constants/        # Developmental domains and curriculum guide
│   ├── models/                # Data models
│   ├── services/              # Firebase, auth, TTS, localisation, theme services
│   ├── theme/                 # App colours and ThemeData
│   ├── widgets/               # Shared widgets (pet, celebrations, game widgets)
│   └── screens/
│       ├── auth/              # Login screens
│       ├── child/             # Child dashboard, profile selection, lessons
│       ├── games/             # Game shell, registry and mini-games
│       ├── parent/            # Parent dashboard and analytics
│       ├── settings/          # Child and parent settings
│       └── therapist/         # Therapist and admin web portal
├── assets/                    # animations/, icons/, images/
├── parwarish_backend/         # FastAPI service (main.py)
├── android/ ios/ web/         # Platform folders
├── test/                      # Widget and unit tests
└── pubspec.yaml
```

---

## 🗄️ Firestore data model

```
users/{uid}
  role: child | parent | therapist | admin
  name, languagePref: en | ur, linkedChildIds: []

children/{childId}
  name, age, parentId, therapistId,
  petState: { moodScore, level }, currentStreak, activeDomains: []

children/{childId}/assigned_goals/{goalId}
  domainId (1–22), title, scheduleSlot: morning | afternoon | evening,
  activityType: lesson | game, targetGameOrLessonId, isActive

children/{childId}/daily_sessions/{YYYY-MM-DD}
  completedTaskIds: [], totalTasks, petMoodDelta, totalDurationSec,
  therapistReport: { published, summary, homeTips, publishedAt }

children/{childId}/activity_logs/{logId}
  taskId, domainId, modality, durationSec, attempts, completedAt
```

---

## 🚀 Getting started

### Prerequisites
- [Flutter SDK](https://docs.flutter.dev/get-started/install) (Dart 3.0 or newer)
- Android Studio or VS Code with the Flutter extension
- A Firebase project with **Authentication** and **Cloud Firestore** turned on
- Python 3.10+ (only for the backend API)

### 1. Clone and install
```bash
git clone https://github.com/<your-username>/Parwarish-ai.git
cd Parwarish-ai
flutter pub get
```

### 2. Connect Firebase
```bash
dart pub global activate flutterfire_cli
flutterfire configure
```
This creates `lib/firebase_options.dart` and adds `android/app/google-services.json` (and `ios/Runner/GoogleService-Info.plist` for iOS).

### 3. Run the app
```bash
flutter run                 # on a connected phone or emulator
flutter run -d chrome       # therapist / admin web portal
```

### 4. Build an Android APK
```bash
flutter build apk --release
```
The APK is created at `build/app/outputs/flutter-apk/app-release.apk`.

### 5. Run the backend (optional)
```bash
cd parwarish_backend
pip install fastapi uvicorn firebase-admin pydantic
# put your Firebase service-account key here as firebase_credentials.json
uvicorn main:app --reload
```
API docs open at `http://127.0.0.1:8000/docs`.

---

## 🧪 Quality checks
```bash
flutter analyze
flutter test
```

---

## 🔒 Keep secrets out of Git
Never commit these files:
- `parwarish_backend/firebase_credentials.json`
- `android/app/google-services.json`, `ios/Runner/GoogleService-Info.plist` (if the repo is public)
- `android/key.properties` and any `.jks` keystore

---

## 🎨 Design principles
- **Calm first** – soft, low-glare colours and a single consistent theme, so children stay focused, not overstimulated.
- **Big and simple** – large buttons, clear icons, one task per screen.
- **Always positive** – encouraging sounds and visuals, never a punishing failure screen.
- **Bilingual by default** – every string ships in English and Urdu.

---

## 👩‍💻 Team
Final Year Project, built by **Muhammad Arslan Jaffer, Laiba Hameed & Aleena Mehmood**.

## 📄 License
This project is for academic use. Contact the authors before reusing it.
