# Rumbo

Personal, local-first Android app to track tasks, subtasks and goals. Built with Flutter and SQLite.

## Features

- **Quick capture**: type one line and send. The sheet stays open, so you can add several in a row.
- **Tasks with optional dates**: a due date, a start and a due date, or none.
- **Priority**: none, low, medium, high.
- **Goals**: add steps over time; each goal shows its progress and its next step.
- **Stats dashboard**: completion rate, streak, last 7 days, pending by priority, goal progress.
- **Daily reminder**: what is pending, what is due or overdue, what comes next in each goal, and what you finished yesterday.
- **Light, dark and automatic themes**, with fluid animations.
- **Swipe gestures**: swipe right to complete, left to delete (with undo).

## Quick capture syntax (Spanish)

| You type | Meaning |
|---|---|
| `hoy`, `mañana`, `pasado mañana` | due date |
| `lunes` … `domingo`, `el viernes` | next occurrence of that day |
| `20/12`, `3/2/2027` | due date (rolls to next year if already past) |
| `en 3 días`, `en 2 semanas` | relative due date |
| `del 14/12 al 20/12` | start and due date |
| `desde lunes`, `hasta 30/12`, `para mañana` | start or due date |
| `!alta` `!media` `!baja` (or `!!!` `!!` `!`) | priority |
| `#meta` / `#objetivo` | create a goal |

Example: `Informe viernes !alta`, `App nueva #meta`.

## Architecture

Screaming, clean architecture by feature under `lib/features/<feature>/{domain,data,application,presentation}`:

- `tasks`: the `Task` entity, the goal/subtask tree, the `TaskRepository` port and its SQLite adapter.
- `quick_add`: the shorthand parser and the capture sheet.
- `stats`: dashboard calculations and page.
- `reminders`: the daily digest (pure domain) and a local-notifications adapter behind the `ReminderScheduler` port.
- `settings`: theme and reminder preferences, stored in SQLite.

`lib/app` is the composition root (Riverpod providers, theme, navigation shell).

## Development

```bash
flutter test                 # unit and widget tests
SCREENS_DIR=/tmp/screens flutter test tool/screens_test.dart --update-goldens  # screenshots
flutter build apk --release  # build/app/outputs/flutter-apk/app-release.apk
```

Release signing reads `android/key.properties` (git-ignored). Without that file, the build is signed with debug keys.
