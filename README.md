# TutorTap

A Flutter-based tutoring marketplace for students and tutors, built as the final project for
**CCE106/L – Applications Development and Emerging Technologies**.

TutorTap connects students with vetted tutors for online sessions. Students browse tutors, book a slot,
pay a simulated checkout, join an in-app video call, work through classroom material, and message their
tutor. Tutors manage their profile, availability, courses, assignments and earnings. An admin console
reviews tutor identity documents and grants verified status.

---

## Features

### Students

- Browse tutors by subject and availability, with ratings and hourly rates in PHP.
- Book an open time slot, review the itemised checkout, and confirm (payment is simulated).
- Reschedule or cancel a booking with a reason.
- Join the session from the booking screen: the app opens a Jitsi video call in a room derived from the
  booking, 15 minutes before the session starts.
- Open the classroom: view course modules and documents, submit assignments, and read grades and feedback.
- Message tutors in real time; unread counts are derived from message state, not stored.
- Study tools: flashcard decks and mock exams.
- Rate a completed session.

### Tutors

- Manage a public profile: headline, bio, subjects, languages, hourly rate, and meeting link.
- Set availability; booked slots close automatically.
- Attach an identity document (JPG, PNG or PDF, up to 5 MB) to request verification.
- Build courses, ordered modules with attached documents, and quizzes.
- Create assignments with due dates; each assignment is fanned out per student so grading is per student.
- Mark sessions complete after the slot ends and track earnings.

### Admin

- A verification console available to accounts with the `admin` role.
- Review the pending queue and inspect the uploaded identity document inline.
- Approve or reject, which atomically updates both the request and the tutor's verification status.
- View the full review history with counts, and revoke a decision to send the application back to the queue.

---

## Tech stack

| Layer | Choice |
|---|---|
| Framework | Flutter (Dart), Android-first |
| State | Provider / `ChangeNotifier`, one provider per domain |
| Auth | Firebase Authentication: email/password and Google Sign-In |
| Database | Cloud Firestore with real-time streams |
| Security | Firestore Security Rules, deployed per environment |
| Media | Cloudinary (avatars, classroom documents, identity documents) |
| Video | `jitsi_meet_wrapper` (Jitsi Meet SDK) |

---

## Architecture

```text
lib/
  core/
    constants/     app constants, Cloudinary config, cancellation and reschedule reasons
    theme/         AppColors, AppSpacing, AppRadius, AppDurations, AppShadows, app theme
    utils/         pluralize, firestore value helpers (kUnset sentinel), file icons
  models/          plain Dart models with manual fromMap / toMap and copyWith
  providers/       ChangeNotifier state, one per domain
  routing/         route table, AuthGate, role guard, student and tutor shells
  screens/         one file per screen
  services/        AuthService, FirestoreService, CloudinaryService, SeedService
  widgets/         shared UI: SectionCard, EmptyHint, PillButton, TutorCard, StatusBadge
```

### Conventions the code follows

- **State:** a provider per domain, registered by name in `main.dart` and exposed through
  `ChangeNotifierProvider.value`. Screens start watches in `didChangeDependencies` behind an `_initialized`
  guard and read with `context.select`. Subscriptions are cancelled in `dispose` *and* on sign-out.
- **Firestore:** one getter per collection. Models map documents by hand, with `copyWith` and a sentinel so
  `null` can mean "clear this field". Write-time fields use `serverTimestamp()`.
- **Widget lifecycle:** never call `Theme.of`, `MediaQuery.of`, `ModalRoute.of` or `setState` in `initState`;
  resolve them in `didChangeDependencies` behind a guard. Always check `mounted` after an `await`.
- **Rules:** a small expression budget, `getAfter()` for writes that depend on a write from the same batch,
  and queries that carry a provable clause.
- **UI:** one scaffold (`ScreenScaffold`), composed `SectionCard`s, centred `EmptyHint` empty states, and
  tokens for colour, spacing, radius and duration. No hard-coded hex values.
- **Non-ASCII text:** punctuation is written as `\uXXXX` escapes so an encoding round-trip cannot corrupt it.

### Roles

`UserRole { student, tutor, admin }`. Admin accounts are seeded manually (`users/{uid}.role = "admin"`);
Security Rules reject role writes from the client. `AuthGate` sends each role to its own destination.

---

## Data model

| Collection | Purpose | Notes |
|---|---|---|
| `users` | account and role | `role` is console-managed |
| `tutors` | public tutor profile | `verificationStatus` is admin-managed |
| `tutor_private` | tutor-only settings | |
| `courses` | courses owned by a tutor | |
| `modules` | ordered modules inside a course | sorted by `orderIndex` |
| `exams` | quizzes with questions | tutor-authored |
| `mock_exams` | student practice exams | owner-only |
| `flashcard_decks` | student flashcard decks | owner-only |
| `assignments` | one document per student recipient | fanned out on create |
| `bookings` | a booked session | document id is stable across reschedules |
| `reviews` | post-session ratings | |
| `chats` | 1-to-1 conversations | deterministic id: the two UIDs sorted and joined with `_` |
| `messages` | chat messages | top-level collection |
| `verification_requests` | identity review queue | document id equals the tutor UID |

---

## Getting started

### Prerequisites

- Flutter 3.x (stable channel) and the Android SDK
- A Firebase project with Authentication and Cloud Firestore enabled
- A Cloudinary account for media uploads

### Setup

```bash
# 1. Install dependencies
flutter pub get

# 2. Configure Firebase (creates firebase_options.dart for this project)
flutterfire configure

# 3. Deploy Security Rules and indexes
firebase deploy --only firestore:rules,firestore:indexes

# 4. Run on a connected Android device
flutter run -d <device-id>
```

Cloudinary settings live in `lib/core/constants/cloudinary_config.dart`.

> **Admin access:** the admin role cannot be granted from the app. Set `users/{your-uid}.role` to
> `"admin"` in the Firebase Console, then sign in again.

---

## Scripts

| Command | What it does |
| --- | --- |
| `flutter analyze --no-pub` | Static analysis; must report no issues |
| `flutter build apk --debug` | Build a debug APK |
| `dart run flutter_launcher_icons` | Regenerate launcher icons from `assets/branding/` |
| `dart run flutter_native_splash:create` | Regenerate the splash screen |
| `flutter test` | Run widget tests |

---

## Known limitations

These are documented because they are planned work, not oversights:

- **Payments are simulated.** Checkout computes a platform commission (10–15%, default 12%) but charges no
  money.
- **Students cannot take exams in-app yet.** Tutors author quizzes and exams, and students can view and
  submit assignments, but the in-app exam-taking flow is not reachable and attempts are not recorded.
- **Video calls depend on the Jitsi SDK's native activity.** Join failures are surfaced in the UI, but the
  call screen depends on device support for the Jitsi Meet SDK.
- **The Jitsi Android plugin needs local Gradle patches.** Its build files were patched locally; a
  `flutter pub cache repair` reverts them. A fork is planned.
- **The Jitsi wrapper dependency must be portable.** If `jitsi_meet_wrapper` in `pubspec.yaml` points to a
  local pub-cache/path dependency, the build may only work on the author's machine. Use a published pub/git
  source for reproducible builds.
- **Students who book after an assignment is created** do not receive a copy of that assignment
  (backfill is planned).
- **No push notifications yet.** Unread chat counts are derived and refreshed while the app is open.


---

## References

- Fielding, R. T. (2000). *Architectural styles and the design of network-based software architectures*
  [Doctoral dissertation, University of California, Irvine].
- Flutter. (2025). *Flutter documentation*. https://docs.flutter.dev
- Google. (2025). *Cloud Firestore documentation*. https://firebase.google.com/docs/firestore
- Cloudinary. (2025). *Cloudinary documentation*. https://cloudinary.com/documentation
