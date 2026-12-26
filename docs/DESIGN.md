# Design notes (version 6, December 2026)

## Layers

`screens` → `data/repository.dart` → `data/store.dart` and `data/auth_gateway.dart`.

Screens never write to the database. The repository validates input and checks permissions, and `firestore.rules` checks them again on the server. The store and auth have an in-memory version used by tests only. The app ships with no sample data.

## Flows

1. Parent signs up, verifies email, picks a verified centre and sends a request. The therapist approves it and sets support level and staff.
2. Or the therapist adds the family and gives the parent an 8 character code.
3. Therapist registers with an AHPC or PMDC number. An admin approves before anything else works.
4. Therapist invites staff by email. The person signs up with that email, verifies it and accepts.
5. Parent sets a 4 digit PIN and opens Child Space. The child picks a secret buddy. Five wrong PINs lock it for a minute.

## Data

| Path | Contents |
|---|---|
| users/{uid} | role, name, phone, email, status, centreId (staff) |
| centres/{therapistUid} | name, city, status, reason |
| centres/{id}/staff, activities, shifts | team, custom lessons, weekly sessions |
| verifications/{uid} | council, registration number, certificate photo |
| requests/{id} | parent's enrolment request |
| staffInvites/{email}, childInvites/{code} | one-time joins |
| children/{id} | centre, parent, level, staff, buddy, streak |
| children/{id}/tasks/{date_slot_activity} | assigned work and results |
| children/{id}/reviews/{date} | draft or published review |
| users/{uid}/notes | in-app notifications |

## Rules the code enforces

- Only the therapist adds, edits or removes children and publishes reviews. Staff assign tasks and save review drafts for their own children.
- A parent sees only their own children and only published reviews.
- A task cannot be assigned twice for the same day and time, or in the past.
- Completed tasks cannot be removed.
- Leaving an activity early records nothing.
- The streak counts calendar days (phone's date) on which the child opened their profile, once per day. A missed day resets it.
- No double booking of a staff member or a child.
- No diagnostic labels in parent or child screens.

## Colours

Periwinkle #6C7FD8, indigo #3F4C8C, apricot #F4A261, sage #5E9E7E, cream #FAF7F2, text #232845. Users can pick other schemes, dark mode and larger text.

## Not included yet

AI models (to be added later), push notifications (alerts are in-app only), and Firebase Storage (the certificate photo is kept inside the verification document).
