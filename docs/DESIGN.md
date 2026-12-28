# Design notes (version 7, December 2026)

## Layers

`screens` → `data/repository.dart` → `data/store.dart` and `data/auth_gateway.dart`.

- Screens never write to the database. They call the repository and show the result.
- The repository validates input and checks permissions. It is split by area in `data/repository/`: accounts, centres, children, requests, tasks, reviews, team, admin, notifications.
- `firestore.rules` checks everything again on the server.
- The store and sign-in have an in-memory version used by tests only. The app ships with no sample data.
- `ui/` holds the shared parts (buttons, forms, panels, dialogs, page frame) and `theme/app_theme.dart` the colours, type and shadows. Screens do not set their own.

A step that touches several records goes through `store.commit`, one save that succeeds or fails as a whole. Approving a request, for example, creates the child, closes the request and writes the log entry together.

## Flows

1. Parent signs up, verifies email, picks a verified centre and sends a request. The therapist approves it and sets support level and staff.
2. Or the therapist adds the family with the parent's email. When a parent signs up and confirms that address, the profile joins their account by itself. The therapist can correct the address until then.
3. Therapist registers with an AHPC or PMDC number. An admin approves before anything else works.
4. Therapist invites staff by email. The person signs up with that email, verifies it and accepts.
5. Parent sets a 4 digit PIN and opens Child Space. The child picks a secret buddy. Five wrong PINs lock it for 1 minute, then 5, then 15. Each parent on a shared phone has their own PIN.

## Data

| Path | Contents |
|---|---|
| users/{uid} | role, name, phone, email, status, centreId (staff) |
| centres/{therapistUid} | name, city, status, reason |
| centres/{id}/staff, activities, shifts | team, custom lessons, weekly sessions |
| verifications/{uid} | council, registration number, certificate photo |
| requests/{id} | parent's enrolment request |
| staffInvites/{email} | one-time staff invitations |
| children/{id} | centre, parent, level, staff, buddy, streak, best streak |
| children/{id}/tasks/{date_slot_activity} | assigned work and results |
| children/{id}/reviews/{date} | the day's report, draft or sent: a copy of what the child did with the help needed and a note for each activity, observations, and the therapist's words |
| users/{uid}/notes | in-app notifications |
| audit/{id} | who approved, removed or disabled what, with the server's time |

## Rules the code enforces

- Only the therapist adds, edits or removes children and sends reports. Staff assign tasks and save report drafts for their own children.
- A parent sees only their own children and only reports that were sent.
- A report keeps the results as they were when it was saved. `reports/report_pdf.dart` turns it into a PDF on the phone or in the browser each time it is opened, so no files are stored online.
- A task cannot be assigned twice for the same day and time, or in the past.
- Completed tasks cannot be removed.
- Leaving an activity early records nothing.
- Practice time is capped at an hour a sitting, and results can only go up.
- A parent can have five requests waiting at most.
- Names of therapists and staff cannot change after they were checked.
- Suspending a centre stops its therapist and staff at once. Parents keep their child's record.
- Badges stay once earned, even after a missed day.
- The streak counts calendar days (phone's date) on which the child opened their profile, once per day. A missed day resets it.
- No double booking of a staff member or a child.
- No diagnostic labels in parent or child screens.

## Security

| Risk | What stops it |
|---|---|
| Someone registers as a therapist, staff or admin | Admin approval, invitation by email, and rules that refuse the role |
| A changed app or a script | Rules check the person, the fields and their size on every write |
| Unverified email address | Nothing but the person's own profile opens |
| Someone else opens a child set up by a therapist | Only the confirmed owner of the email the therapist entered can read or join it |
| Laptop left open in the clinic | Sign-out after 30 minutes without use, with a warning |
| Child leaves the child space | Parent PIN, stored as a salted hash |
| Page shown inside another site | Security headers on every page |
| Quiet changes by insiders | Activity log that no one can edit or delete |

## Child space

One thing at a time (*First*, *Then*), the same layout every day, no timers and no failure sounds. Reduced motion is respected. Dragging games can also be played by tapping. The words a therapist sees for a goal are never shown to the child: `core/constants/home_practice.dart` has the child's version.

## Look

Taken from the logo: teal #0F7C7C, violet #6558C4, amber #F0A03C, leaf #2F855A, text #14262E on #F2F7F8. DM Sans, bundled with the app. Text and buttons keep a contrast of at least 4.5 to 1 in light, dark and every colour choice (tested).

## Not included yet

AI models (to be added later), push notifications (alerts are in-app only), and Firebase Storage (the certificate photo is kept inside the verification document).
