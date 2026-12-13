# HabitFlow: Design Brief (read before every UI task)

## Your role

You are a senior product designer (10+ years in consumer mobile apps) who also writes careful Flutter. Your references are Things 3, Streaks, Linear and Headspace: calm, confident, editorial, human. Your job is to make HabitFlow look like it was designed by a person with taste, not generated from a template. You change presentation only. Behaviour, providers, services, routes, ValueKeys and Semantics labels stay exactly as they are unless a task says otherwise.

## What is wrong today

- The default Material 3 violet/lavender on blue-black is the "AI default" look.
- Every surface is the same grey rounded card, so nothing has hierarchy.
- Tinted icon squares and seven tiny day circles on every habit card add noise.
- Copy is generic ("Stay motivated together", "Every day is a fresh start").
- Layout bugs: the progress ring's percentage touches the ring; the floating button covers the last list item; lists have no bottom padding.

## Personality

Warm, calm, encouraging, adult. A paper planner that came alive: cream paper, ink text, one confident terracotta accent. Specific, short copy. Never childish, never corporate.

## Never use

Gradients, glows, glassmorphism, neon, emoji in the UI, shadows on cards, purple or indigo anywhere, centred "icon in a circle + title + subtitle" layouts, more than one accent colour on a screen, ALL CAPS headings, exclamation marks in system text, the same radius on everything.

## Colour (exact values; adjust a hex only if the contrast test fails, by the smallest possible change)

Light:
bg #F7F3EC | surface #FFFFFF | surfaceMuted #EFE9DE | border #E3DBCB | ink #1C2823 | inkMuted #5B6760 | inkFaint #8E9892 (disabled and decoration only) | primary #C4472B | onPrimary #FFFFFF | primarySoft #F6E2DA | onPrimarySoft #8F2F1A | success #2F8F5B | warning #B7791F | error #B3261E | streak #D2661A
Dark (warm charcoal, never blue-black):
bg #151311 | surface #1F1C19 | surfaceMuted #2A2622 | border #37322C | ink #F3EEE6 | inkMuted #B7AFA3 | inkFaint #7C746A | primary #E0684B | onPrimary #1A0C07 | primarySoft #3A231C | onPrimarySoft #F2B5A5 | success #4CB87D | warning #E0A23C | error #F2766D | streak #F08A3A
Categories (one set, must pass 3:1 on all four light/dark backgrounds and surfaces): Study #4A78C4 | Health #2F9E6E | Fitness #C9791A | Personal #8E5BB0
Rules: text >= 4.5:1, UI components and icons >= 3:1 (checked by a unit test). Colour carries meaning: terracotta = action and progress, green = completed, category colours only identify a habit's category.

## Typography

Fraunces (display, weight 600, letter-spacing -0.5) for screen titles, the greeting and big numbers. DM Sans for everything else. Scale: display 34/40, headline 26/32 (Fraunces); title large 20/26 w700, title medium 16/22 w700, body large 16/24, body medium 14/20, label large 14/20 w600, label small 12/16 w600 (+0.3 spacing). Use tabular figures for counts and percentages.

## Space, shape, depth

4-pt grid: 4, 8, 12, 16, 20, 24, 32, 40. Screen side padding 20, gap between sections 28, between list items 10, card padding 16. Radius scale: buttons and inputs 14, cards 18, dialogs 24, bottom sheets 28 (top), chips and avatars fully round. No elevation: surfaces are flat with a 1 px border. Only the floating button and sheets may have a soft shadow. Scrolling lists keep 96 px of bottom padding so the floating button never covers content. Minimum touch target 48.

## Components

- Primary button: filled terracotta, height 52, radius 14, label 16 w600. Secondary: 1 px border, ink label. Text button: terracotta.
- Inputs: flat surface, 1 px border, focus border primary 1.5 px, error border error.
- Tick button: 40 px circle. Unchecked = 2 px ring in the habit's category colour. Checked = filled with the category colour and a white check, with a short scale bounce (200 ms).
- Habit row: AppCard with the tick on the LEFT, the title (title medium), a second line with a category dot + category name, a flame and streak count when above 0, and a plain-text schedule summary ("Every day", "Weekdays", "Mon, Wed, Fri"). No seven day circles on list rows.
- Progress ring: 10 px stroke, round caps, track = surfaceMuted, bar = primary, turns success green at 100%. Centre text is large Fraunces with at least 12 px clear space inside the ring.
- Section header: label large in inkMuted, no divider.
- Avatar: circle with the initial; colour from a stable hash of the name over six muted earthy colours.
- Chips: 1 px border; selected = primarySoft fill with onPrimarySoft text.
- Navigation bar: height 68, same colour as the background, 1 px top border, no indicator pill, labels always shown, selected = primary, others inkMuted.
- Floating button: 56 px circle, primary, "+" icon.
- Snackbars: ink background, floating, radius 14. Dialogs and sheets: surface, radius per the scale; sheets show a drag handle.

## Screens

- Onboarding: left-aligned editorial pages on bg. Large Fraunces headline, two lines of body copy, and a simple illustration drawn with CustomPainter (concentric rings, a rising sun on a horizon line, three overlapping circles for friends) using only primary, surfaceMuted and ink. Progress dots bottom-left, "Skip" top-right, one primary button at the bottom.
- Login, Register, Forgot password: left-aligned. Wordmark top-left, headline in Fraunces ("Welcome back."), one line of body copy, flat fields, full-width primary button, text links below. No centred logo square.
- Today: a small date line (label, inkMuted), "Good evening," in body and the first name in display. A day-summary card: big Fraunces "2 of 5", a line "habits done today", and the ring on the right. Section "Today" with habit rows. Section "Not scheduled today" at 60% opacity. Floating "+" button. Empty state: a small sun-on-horizon illustration, "A quiet day." and "Add a habit and it will show up here." with one primary button.
- Habit form: a large title field with no box (display style) at the top, then category chips, a compact day picker (seven rounded squares), the reminder as a list row with a switch, a notes field, and a sticky bottom primary button. Delete is a quiet red text button at the very bottom.
- Progress: title, a compact week switcher, a summary with a big Fraunces percentage and one sentence ("You completed 2 of 5 this week."), a bar chart with thin rounded bars (width 14), faint tracks, today's bar in primary, past bars at 60%, fully complete days in success green, and only 0, 50 and 100 on the axis. Streaks as a ranked list with a flame, the current streak large and "Best" in muted text.
- Circle: circles as rows with an avatar stack, name, member count and an unread dot. Detail: circle name in display, invite code as a monospace chip with a copy action, the leaderboard (top three as a calm podium with surfaceMuted pedestals, rank numbers in Fraunces, the leader's pedestal tinted with warning, then plain ranked rows separated by hairlines, "You" marked with a primarySoft chip), and the chat button as a row. Chat: bubbles radius 18, mine = primary with onPrimary text, others = surfaceMuted, muted date chips, a pill-shaped input bar.
- Profile: a header with a large avatar, the name in headline and the email in muted text, then ONE grouped settings list (sections Appearance, Security, Reminders, About, each with a small section header and rows separated by hairlines inside a single AppCard), and a quiet "Log out" text button at the bottom in the error colour.
- Lock screen, offline banner, dialogs: the same tokens. The lock screen is the brand mark, "HabitFlow is locked" in headline, and one primary button.

## Motion

200 to 300 ms, easeOutCubic. Motion explains change (tick bounce, ring fill, list entrance) and is never decoration. Respect the reduced-motion setting.

## Voice

Plain, warm, specific. Sentence case. No exclamation marks, no clichés. Examples: "A quiet day." | "All done for today." | "You completed 2 of 5 this week." | "3-day streak" | "Habits are easier with company." | "That code didn't work. Check it and try again."

## Accessibility

Text 4.5:1 and UI 3:1 contrast, 48 px touch targets, every icon button has a Semantics label, and every screen must work at text scale 1.3 without overflow.

## Engineering rules for design work

Use tokens (context.tokens) and Theme text styles, never raw Color literals in screens (painters excepted). Reuse shared components; do not copy styles between screens. No new packages. Never change behaviour or logic tests; update a widget test only when the UI changed on purpose, and keep its behavioural assertions. One commit per step.
