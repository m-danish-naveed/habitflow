# HabitFlow: Project Rules for the AI Agent

## About the project

HabitFlow is a cloud-based habit tracker built with Flutter (Android only) for a university Mobile Application Development project by students. Backend: Firebase Authentication + Cloud Firestore on the free Spark plan. State management: Provider. Firebase is already connected (lib/firebase_options.dart exists, project id habitflow-3d818). I run on a physical Android phone, on Windows PowerShell.

## Who I am

I'm a student and must be able to explain every line in a viva. So:

- Keep code simple, readable and consistently formatted. Short comments where the "why" isn't obvious.
- Do not write anything I didn't ask for in the current step. No extra features, no extra packages without asking.
- Explain in 3 to 5 plain sentences what you built and why, after each step.

## Architecture (never break this)

lib/

- theme/ : colors, ThemeData
- models/ : plain Dart classes (toMap / fromMap)
- services/ : the ONLY place that talks to FirebaseAuth / Firestore
- providers/ : Provider state (ChangeNotifier), calls services
- screens/ : full pages; widgets/ : reusable UI pieces; utils/ : pure helpers
  Screens never call Firebase directly. Screens talk to providers, providers talk to services.

## Firebase / free plan rules

- Stay on the Spark (free) plan. No Cloud Functions, no Cloud Storage, no phone auth.
- Keep Firestore reads low: never load whole history, query only what a screen needs, and limit queries.
- Never put secrets, service-account keys or passwords in the repo.

## Version control rules (strict)

1. Never commit directly to `main`. Each phase has its own branch: `phase-N-short-name`.
2. Before starting any task: run `git status` and `git branch --show-current` and tell me the result.
3. One commit per working step, not per phase. Commit only when the app builds and runs.
4. Commit message format: `type(scope): short description`, for example
   `feat(auth): add AuthService`, `chore(setup): add folder structure`, `fix(auth): handle no-internet error`, `test(streak): add streak unit tests`.
   Types: feat, fix, chore, refactor, test, docs.
5. Before each commit, show me `git status` and `git diff --stat`, and wait for me to say "commit".
6. Stage files by name or folder. Never run a blind `git add .` unless I've seen `git status` first.
7. Never run `git push --force`, `git reset --hard`, or delete branches without asking.
8. When a phase is finished and tested on my phone: push the branch, and I'll merge into `main` via a pull request. Then tag it: `git tag phase-N-done`.
9. Never commit: build/, .dart_tool/, .idea/, _.iml, local.properties, keystores (_.jks), or any file with passwords.

## Working rules

- Work in the order I give you. One step at a time. Stop at the end of each step and wait.
- After code changes, run `flutter analyze` and fix every error and warning in the code you wrote.
- Ask before running any command that installs, deletes, or modifies anything outside the current step.
- If something is unclear or you're about to guess, ask me instead.
