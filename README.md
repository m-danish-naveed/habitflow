# HabitFlow

A cloud-based habit tracker built with Flutter and Firebase for a university Mobile Application Development project.

## Team members

- M Danish Naveed (SP-23921)
- M Abdullah Bandesha (SP-23898)
- Atiq-ur-Rehman (SP-23895)

## Tech stack

- Flutter
- Dart
- Firebase Authentication
- Cloud Firestore
- Provider

## Project structure

```
lib/
├── main.dart              # Entry point: Firebase init, providers, theme, first screen
├── firebase_options.dart  # Generated Firebase config (safe to commit)
├── models/                # Plain Dart classes with toMap / fromMap
├── providers/             # ChangeNotifier state; screens listen here, services are called here
├── screens/
│   ├── auth/              # Login, register, forgot password, AuthGate
│   ├── home/              # Home screen (placeholder dashboard for now)
│   └── onboarding/        # First-launch intro pages
├── services/              # The only layer that talks to Firebase and local storage
├── theme/                 # App colors and Material 3 light/dark themes
├── utils/                 # Pure helpers such as form validators
└── widgets/               # Reusable UI pieces (text field, primary button)
```

## Features

- [x] Email register / login / logout
- [x] Password reset
- [x] First-launch onboarding
- [x] Light theme toggle with system following
- [x] Profile editing
- [x] Habits CRUD
- [x] Validated Firestore security rules
- [x] Daily tracking and streaks
- [x] Streak celebration and card animations
- [x] Weekly chart
- [x] Reminders
- [ ] Settings
- [x] Circles and leaderboard
- [x] Group chat
- [x] Offline banner
- [x] Biometric app lock
- [ ] Heatmap

## Firestore data model

```
users/{uid}
  displayName  string (2-50 characters)
  email        string
  createdAt    server timestamp

users/{uid}/habits/{habitId}
  title          string (1-50 characters)
  category       'Study' | 'Health' | 'Fitness' | 'Personal'
  description    string (0-200 characters)
  scheduledDays  list of numbers 1-7 (1 = Monday, 7 = Sunday)
  reminderTime   string 'HH:mm' or null
  isActive       boolean
  createdAt      server timestamp
```

`firestore.rules` in this repo is the source of truth for these rules. After every change, paste it into Firebase Console → Firestore Database → Rules and publish.

## Streak rules

- Only scheduled days count towards a streak; unscheduled days are skipped.
- Today never breaks a streak until the day is over.
- Completions live at `users/{uid}/habits/{habitId}/completions/{yyyy-MM-dd}`.
- Only the last 90 days of completions are loaded, so streaks longer than 90 days display as about 90.

## Progress rules

- A habit counts for a day when it is active, scheduled that day, and the day is on or after the habit's creation date.
- Future days are excluded from totals.
- The current week counts today so far.
- The chart adds no Firestore reads: it reuses the live completion listeners from Phase 3.

## Reminders

- Reminders are local notifications scheduled on the phone; no server is involved.
- Each scheduled weekday gets one weekly repeating notification.
- The schedule is derived from the habit list, so adding, editing or deleting a habit (and logging out) keeps it in sync.
- Notification ids are stable across app runs.
- Scheduling is inexact, so a reminder can arrive a few minutes late.
- Known limitations: a reminder still fires if the habit was already ticked, and some phone brands need autostart plus unrestricted battery for HabitFlow.

## Settings

- The theme choice (System, Light) is stored on the phone with shared_preferences and loaded before the first frame.
- The display name is edited in Firestore (`users/{uid}`) and shown live through a stream.

## Animations

- A confetti burst and a message celebrate streak milestones at 3, 7, 14, 30, 60 and 90 days (the list ends at 90 because only 90 days are loaded).
- Habit cards fade and slide in with a short staggered entrance.
- The streak number animates when it changes.
- All animations are switched off when the phone's reduced-motion setting is on.

## Circles

- Private circles are joined with a 6-character code.
- Data lives at `circles/{code}` and `circles/{code}/members/{uid}`.
- Only the name, top streak, best streak, weekly percent and stats date are shared.
- Members update their own numbers automatically from their phone, so joining or leaving needs no server.
- Ranking is by top streak, then weekly percent, then name; members equal on both streak and percent share a rank.
- Limits: 20 members per circle and 5 circles per user.
- The owner can remove members. Removed members are added to the circle's `bannedIds`, so they cannot rejoin with the same code.
- The join code is still the only way in, so share it only with people you trust.
- Limitation: streaks are self-reported. Verifying them would need Cloud Functions on the paid plan.

## Chat

- One chat per circle at `circles/{code}/messages`.
- Members only, enforced by the security rules on every request.
- Text only, 1 to 500 characters.
- Messages cannot be edited; senders can delete their own and the owner can delete any.
- Only the newest 50 messages are loaded.
- Unread dots use one document per circle plus a per-device "last seen" marker.
- Works offline: messages queue and show a clock until the server confirms.
- Limitations: no push notifications for new messages on the free plan, no spam limit, and messages are not end-to-end encrypted (project admins can read them in the console).

## Offline behavior

- Firestore keeps a local copy and queues writes.
- Ticking habits, sending chat messages and adding or editing habits work offline and sync later. A habit save waits up to 3 seconds for the server, then reports that it was saved on the phone.
- Deleting a habit, all circle actions (create, join, leave, delete, remove member) and changing the name need the internet.
- The banner appears after 2 seconds offline.
- Limitation: connectivity_plus reports the network type, not whether the internet really works.

## App lock

- Optional lock (off by default) using the phone's fingerprint, face or PIN through local_auth.
- The setting is stored on this device.
- Choices: Immediately, 1 minute (default) and 5 minutes.
- It locks on cold start and when returning after the chosen time.
- Turning it on or off requires an unlock.
- It turns itself off if the phone's screen lock is removed, so the user can never be locked out.
- Limitations: it protects the app screens, not the data, and it does not hide the app preview in the recent apps screen.

## Getting started

1. Install Flutter and the Android tooling: <https://docs.flutter.dev/get-started/install>
2. Clone the repo and open the `habitflow` folder.
3. Run `flutter pub get`.
4. Run `firebase login` only if you need to change the Firebase project and re-run `flutterfire configure`.
5. Connect an Android phone with USB debugging enabled.
6. Run `flutter run`.

`lib/firebase_options.dart` and `android/app/google-services.json` are already in the repo, so teammates do **not** need to run `flutterfire configure` to run the app.

## Git workflow

- Each phase lives on its own branch named `phase-N-name` (for example `phase-1-auth`).
- Never commit directly to `main`.
- Commit messages use `type(scope): short description`, where type is one of `feat`, `fix`, `chore`, `refactor`, `test` or `docs`.
- Merge each phase into `main` through a pull request.
- Tag a finished phase with `git tag phase-N-done`.
