# HabitFlow

HabitFlow is a cloud-based habit tracker for Android built with Flutter and Firebase. It helps users build consistent routines through daily tracking, streaks, reminders, progress insights, and private accountability circles with group chat.

## Features

- **Authentication:** email and password registration, login, logout, password reset, and first-launch onboarding.
- **Habit management:** create, edit, and delete habits with a category, description, weekly schedule, and optional reminder time.
- **Daily tracking:** tick habits for the day, calculate streaks, and celebrate streak milestones.
- **Progress:** weekly completion chart, weekly summary, and ranked streak overview.
- **Reminders:** local notifications scheduled per habit and weekday.
- **Circles:** join private groups with a 6-character code, track a shared leaderboard, and manage members.
- **Group chat:** one chat per circle with unread indicators, optimistic sending, and offline queueing.
- **Offline support:** local Firestore cache, queued writes, and an offline banner.
- **App lock:** optional fingerprint, face, or device PIN lock with configurable timeout.
- **Themes:** warm editorial light and dark themes with system mode support.

## Tech stack

- **Framework:** Flutter and Dart
- **Backend:** Firebase Authentication and Cloud Firestore (Spark plan compatible)
- **State management:** Provider
- **Local storage and device features:** `shared_preferences`, `flutter_local_notifications`, `timezone`, `flutter_timezone`, `connectivity_plus`, `local_auth`
- **UI and charts:** `google_fonts`, `fl_chart`, `confetti`, `intl`

## Architecture

The app follows a layered structure:

- `screens/` contain full pages and talk only to providers.
- `providers/` hold `ChangeNotifier` state and call services.
- `services/` are the only layer that talks to Firebase or device storage.
- `models/` contain plain Dart data classes with `toMap` and `fromMap`.
- `theme/`, `widgets/`, and `utils/` hold shared styling, reusable UI components, and pure helper logic.

## Project structure

```
lib/
├── main.dart
├── models/
├── providers/
├── screens/
│   ├── auth/
│   ├── circles/
│   ├── habits/
│   ├── home/
│   ├── onboarding/
│   ├── profile/
│   └── progress/
├── services/
├── theme/
├── utils/
└── widgets/
test/                # Unit and widget tests
android/             # Android platform project
firestore.rules      # Firestore security rules
DESIGN.md            # Design system reference
```

## Getting started

### Prerequisites

- Flutter SDK with Dart `^3.13.3`
- Android Studio and the Android SDK
- An Android device or emulator
- A Firebase project (the free Spark plan is sufficient)

### 1. Clone the repository

```bash
git clone https://github.com/m-danish-naveed/habitflow.git
cd habitflow
```

### 2. Configure Firebase locally

Firebase configuration files are intentionally excluded from version control. Each developer generates their own local copies.

1. Create a Firebase project and register an Android app with the package name `com.habitflow.habitflow`.
2. Enable the **Email/Password** sign-in provider in Firebase Authentication.
3. Create a Cloud Firestore database.
4. Install the FlutterFire CLI and generate the local configuration from the repository root:

```bash
dart pub global activate flutterfire_cli
flutterfire configure
```

Select the Android app when prompted. This generates `lib/firebase_options.dart`, `android/app/google-services.json`, and `firebase.json`, all of which are ignored by Git.

5. Publish the security rules from `firestore.rules`. In the Firebase Console, open **Firestore Database → Rules**, paste the contents of `firestore.rules`, and publish.

### 3. Install dependencies and run

```bash
flutter pub get
flutter run
```

Connect an Android device with USB debugging enabled, or start an emulator, before running the app.

### Tests

```bash
flutter analyze
flutter test
```

## Firestore data model

```text
users/{uid}
  displayName      string (2-50 characters)
  email            string
  createdAt        server timestamp

users/{uid}/habits/{habitId}
  title            string (1-50 characters)
  category         'Study' | 'Health' | 'Fitness' | 'Personal'
  description      string (0-200 characters)
  scheduledDays    list of integers 1-7 (1 = Monday, 7 = Sunday)
  reminderTime     string 'HH:mm' or null
  isActive         boolean
  createdAt        server timestamp

users/{uid}/habits/{habitId}/completions/{yyyy-MM-dd}
  completionDate   string matching the document ID
  isCompleted      true
  createdAt        server timestamp

circles/{circleId}
  name             string (2-30 characters)
  ownerId          user ID
  memberIds        list of user IDs (maximum 20)
  bannedIds        list of user IDs removed by the owner
  createdAt        server timestamp

circles/{circleId}/members/{uid}
  displayName      string (2-50 characters)
  topStreak        integer (0-365)
  bestStreak       integer (0-365)
  weeklyPercent    integer (0-100)
  statsDate        string 'yyyy-MM-dd'
  joinedAt         server timestamp
  updatedAt        server timestamp

circles/{circleId}/messages/{messageId}
  senderId         user ID
  senderName       string (2-50 characters)
  text             string (1-500 characters)
  createdAt        server timestamp
```

`firestore.rules` is the source of truth for validation and access control. The rules restrict user data to its owner, validate document fields, and allow circle data only for current members. A circle's join code is also its document ID and uses 6 characters from a set that excludes `I`, `L`, `O`, `0`, and `1`.

## Behavior notes

### Streaks and progress

- Only scheduled days count toward a streak; unscheduled days are skipped.
- Today never breaks a streak until the day is over.
- Only the last 90 days of completions are loaded, so streaks longer than 90 days display as approximately 90.
- Progress counts a habit for a day when it is active, scheduled for that day, and created on or before that day.
- Future days are excluded from totals, and the current week counts up to today.
- The progress chart reuses the live completion listeners, so it adds no extra Firestore reads.

### Reminders

- Reminders are local notifications scheduled on the device; no server is involved.
- Each scheduled weekday gets one weekly repeating notification.
- The schedule is derived from the habit list and stays in sync after adding, editing, or deleting a habit and after logging out.
- Notification IDs are stable across app runs.
- Scheduling is inexact, so a reminder can arrive a few minutes late.

### Circles and chat

- Circles are joined with a 6-character code and hold up to 20 members; each user can belong to up to 5 circles.
- Members share only their display name, top streak, best streak, weekly percent, and stats date.
- Members update their own statistics from their device, so joining or leaving requires no server-side function.
- Ranking is by top streak, then weekly percent, then name; members tied on both streak and percent share a rank.
- The owner can remove members. Removed members are added to `bannedIds` and cannot rejoin with the same code.
- Chat messages are text only (1-500 characters), cannot be edited, and only the newest 50 messages are loaded.
- Senders can delete their own messages, and the circle owner can delete any message.
- Unread indicators use a per-device "last seen" marker.
- Messages sent offline are queued and show a pending clock until the server confirms them.

### Offline support and app lock

- Firestore keeps a local copy and queues writes. Ticking habits, sending messages, and adding or editing habits work offline and sync later.
- Deleting a habit, all circle actions (create, join, leave, delete, remove member), and changing the display name require an internet connection.
- The offline banner appears after 2 seconds without connectivity.
- The app lock is optional and off by default. It uses the device's fingerprint, face, or PIN through `local_auth`.
- The lock timeout can be set to Immediately, 1 minute (default), or 5 minutes. Turning the lock on or off requires an unlock.
- The lock disables itself if the device screen lock is removed, preventing lockout.

## Security and privacy

- Firebase configuration files and signing secrets are kept out of version control via `.gitignore`.
- Access control and data validation are enforced in `firestore.rules`, not in client code alone.
- No service-account keys, passwords, or private keys are stored in the repository.
- Chat messages are stored in Cloud Firestore and are not end-to-end encrypted; project administrators can read them in the Firebase Console.

## Known limitations

- Reminder scheduling is inexact and a reminder may still fire for a habit that is already ticked.
- Some Android manufacturers require enabling autostart and unrestricted battery access for reminders to work reliably.
- Streaks shared in circles are self-reported; server-side verification would require Cloud Functions.
- Group chat has no push notifications on the free Spark plan, no spam rate limiting, and no end-to-end encryption.
- Offline detection checks the network connection type rather than verifying internet reachability.
- The app lock protects the app screens, not the underlying data, and does not hide the app preview in the recent-apps view.
- Completion history is limited to the last 90 days, and the app currently targets Android only.

## Contributing

1. Create a branch for your change.
2. Follow the existing code style and run `flutter analyze` and `flutter test` before committing.
3. Use commit messages in the form `type(scope): short description`, where `type` is one of `feat`, `fix`, `chore`, `refactor`, `test`, or `docs`.
4. Open a pull request against `master`.
