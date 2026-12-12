# Parwarish.ai — Master System Context & Engineering Guardrails

## 1. Project Identity & Mission
* **Application Name:** Parwarish.ai
* **Domain:** Sensory-friendly, bilingual (`en-US` / `ur-PK`) pediatric growth, developmental skill-building, and daily routine platform.
* **Core Philosophy:** Connects children, parents, and clinical therapists across dedicated mobile and web portals.
* **CRITICAL DOMAIN RULE (STRICT COMPLIANCE):**
  * **Zero clinical or diagnostic labels** (e.g., never use the word "autism", "autistic", "disorder", or clinical diagnoses) anywhere in the **Child** or **Parent** UI, copy, prompts, or user-facing strings.
  * Frame all Child and Parent experiences around positive growth, daily life skills, routines, sensory regulation, and playful milestones.

---

## 2. Platform & Role Separation Architecture
The system enforces strict platform boundaries by user role:

| Role | Platform | Access & Responsibilities |
| :--- | :--- | :--- |
| **Child** | **Mobile App Only** (Android / iOS) | Interactive lessons, 2.5D sensory/life-skills mini-games, virtual pet companion, daily timeline, streaks, and badges. |
| **Parent** | **Mobile App Only** (Android / iOS) | Multi-child profile switcher, daily/historical engagement telemetry, activity completion logs, and viewing therapist-published daily reviews. |
| **Therapist** | **Web Portal Only** | Child profile registration/management, 22-domain developmental goal assignment, session log inspection, and publishing daily parent reports. |
| **Admin** | **Web Portal Only** | System-wide user/therapist management, child account governance, and clinical domain configuration. |

---

## 3. Technology Stack & Core Dependencies
* **Frontend Framework:** Flutter & Dart (Cross-platform mobile + responsive web).
* **Backend & Database:** Firebase Authentication, Cloud Firestore (real-time sync + offline persistence).
* **Animations & UI:** `lottie` (virtual pet & micro-interactions), `flutter_animate`.
* **Hardware & Multimodal APIs:**
  * `flutter_tts` (Bilingual text-to-speech prompts in English & Urdu).
  * `speech_to_text` (Voice-guided interactive lessons).
  * `camera` (Interactive physical-world tasks and visual prompts).
* **Localization:** Full RTL/LTR bilingual support (`en-US` and `ur-PK`).

---

## 4. Detailed Module Breakdown

### Module A: Authentication & Role-Based Routing (`auth`)
* **Functionality:** Firebase Auth login with role resolution from Firestore (`users/{uid}`).
* **Routing Guardrails:**
  * `child` & `parent` roles route exclusively to mobile interfaces; block access to Therapist/Admin web views.
  * `therapist` & `admin` roles route exclusively to the Web Portal.
  * **Account Governance Rule:** Parents **cannot** self-register or delete child profiles. Only `therapist` and `admin` roles can create, classify, link, or delete child records.

### Module B: Child Mobile Portal (`child_portal`)
* **UI/UX Requirements:** Sensory-friendly palette, large touch targets, high contrast, minimal visual clutter, immediate positive audio/visual reinforcement, zero punitive failure states.
* **Sub-Modules:**
  1. **Virtual Pet Companion & Mood Engine:**
     * Lottie-animated companion whose visual state and mood progress bar dynamically scale based on completed daily tasks (`daily_sessions`).
  2. **Therapist-Driven Daily Timeline:**
     * Segmented into **Morning**, **Afternoon**, and **Evening** routines.
     * Dynamically populated from active goals assigned by the child's therapist.
  3. **Multimodal Interactive Lessons:**
     * Step-by-step guided lessons utilizing TTS (`flutter_tts`), voice responses (`speech_to_text`), guided breathing timers, and camera interactions.
  4. **2.5D Daily Life & Sensory Mini-Games:**
     * **Hygiene:** *Squeaky Clean Hands*, *Toothbrush Hero*
     * **Routine & Organization:** *Pack the School Bag*, *Toy Chest Cleanup*
     * **Cognitive & Motor Sorting:** *Shape Tower*, *Fruit Merge*
     * **Emotional & Sensory Regulation:** *Pop Bubbles*, *The Breathing Flower*
  5. **Achievements & Streak System:**
     * Tracks consecutive active days and unlocks milestone badges stored in Firestore.

### Module C: Parent Mobile Portal (`parent_portal`)
* **UI/UX Requirements:** Clean, reassuring, jargon-free dashboard designed for quick daily check-ins.
* **Sub-Modules:**
  1. **Multi-Child Profile Switcher:** Allows parents with multiple enrolled children to toggle active dashboard context seamlessly.
  2. **Activity & Engagement Telemetry:** Displays completed lessons/games, time spent per activity, interaction modes used (voice, touch, camera), and completion streaks.
  3. **Therapist Daily Review Feed:** Displays end-of-day highlights, progress summaries, and actionable home-reinforcement tips published by the therapist.

### Module D: Therapist & Admin Web Portal (`therapist_web` / `admin_web`)
* **UI/UX Requirements:** Data-dense, responsive desktop web layout with tabular inspection, filtering, and reporting workflows.
* **Sub-Modules:**
  1. **Child Profile Registry:** Create, edit, link parent accounts, and archive/delete child profiles.
  2. **22-Domain Goal Assignment Studio:**
     * Allows therapists to map individualized clinical goals across **22 pediatric developmental domains** (e.g., fine motor, gross motor, receptive/expressive communication, self-care/hygiene, emotional regulation, cognitive sorting, social routines).
     * Automatically translates assigned goals into scheduled mobile lessons and mini-games for the child.
  3. **End-of-Day Session Inspector:**
     * Queries granular `activity_logs` and `daily_sessions` (accuracy, retries, duration, modality) to evaluate daily progress.
  4. **Parent Report Publisher:**
     * Generates and publishes structured daily summaries and home-practice recommendations directly to the Parent Mobile Portal.

---

## 5. Cloud Firestore Data Schema
* `users/{uid}`: `{ role: 'child' | 'parent' | 'therapist' | 'admin', name, languagePref: 'en' | 'ur', linkedChildIds: [] }`
* `children/{childId}`: `{ name, age, parentId, therapistId, petState: { moodScore, level }, currentStreak, activeDomains: [] }`
* `children/{childId}/assigned_goals/{goalId}`: `{ domainId (1..22), title, scheduleSlot: 'morning' | 'afternoon' | 'evening', activityType: 'lesson' | 'game', targetGameOrLessonId, isActive }`
* `children/{childId}/daily_sessions/{YYYY-MM-DD}`: `{ completedTaskIds: [], totalTasks, petMoodDelta, totalDurationSec, therapistReport: { published: bool, summary, homeTips, publishedAt } }`
* `children/{childId}/activity_logs/{logId}`: `{ taskId, domainId, modality, durationSec, attempts, completedAt }`

---

## 6. Agent Instructions for Ongoing Development
When generating or modifying code in this repository:
1. **Architecture:** Follow modular, feature-first Flutter architecture separating UI widgets, state management, and Firebase repository/service layers.
2. **Bilingual Parity:** Every new user-facing string must include both English (`en`) and Urdu (`ur`) localization keys, respecting RTL layout mirroring when Urdu is active.
3. **Safety & Tone Audit:** Before finalizing any Child or Parent UI component, verify that zero clinical/diagnostic terminology is present.
4. **Verification:** Run `flutter analyze` and verify widget/unit tests after making structural changes.
