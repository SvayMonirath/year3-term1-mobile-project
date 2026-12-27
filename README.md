# Study Focus App

A simple offline Flutter app that helps university students (especially students with ADHD) break assignments into small steps, pick what to do next, and focus on one step at a time.

## Problems It Solves

1. **Hard to start**: Picking what to work on first can take too much energy. The app shows up to 3 suggested steps on the home screen.
2. **Deadlines sneak up**: Tasks due soon get higher priority so big work does not get pushed to the last night.
3. **Losing your place**: Every assignment is split into short steps, and recent work gets a small boost so it is easy to continue.
4. **Too much on screen**: The `Today` tab only shows daily numbers and the next few steps instead of every deadline at once.

## Architecture Overview

![Architecture Overview](docs/images/architecture_overview.jpg)

```text
lib/
  main.dart                 # sets up services, sample data, and runs the app
  model/
    course.dart             # subject name, color, and list of assignments
    assignment.dart         # task title, optional notes, due date, type, and steps
    assignment_step.dart    # small step with estimated minutes and done state
    study_session.dart      # saved record of time spent on a step
    study_profile.dart      # daily goal, workload limit, step/break length
  service/
    study_service.dart      # manages courses, assignments, steps, workload
    focus_service.dart      # logs sessions, streaks, today wins, ranking
    recommended_action.dart # combines a step with its assignment and score
  ui/
    widgets/                # reusable UI widgets
    screens/
      home_screen.dart      # Today and navigation
      history_screen.dart   # study history
      profile_screen.dart   # study settings
      courses/              # course list and form
      assignments/          # assignment list and form
      assignment_steps/     # step list and form
      study_session/        # timer and session result
```

## Screens (MVP)

- **Today**: Shows up to three suggested steps, highlights the top recommendation, confirms alternative choices before starting, and offers quick add for assignments and steps. Study streak is available in the header, and settings is in the bottom bar.
- **Courses**: Add or delete courses, and tap a course to open its assignments.
- **Assignments**: Add, edit, delete, or sort assignments. A due date and time are optional; a date without a time is due through the end of that day. Optional notes appear on the assignment and its steps screen.
- **Steps**: Add an optional description, edit or review study notes, delete and check off steps, start a timer, or press and hold to reorder. Steps start at the bottom; the first unfinished step is used for recommendations.
- **Timer**: Shows the step title and description alongside a countdown with Pause/Resume, Reset, Complete step, and End session. Study notes are kept separately and can be reviewed after the session. Back and End session ask before leaving a study session.
- **History**: Shows total minutes logged per course and a list of recent study sessions.
- **Settings**: Change study goals and default timer lengths from the bottom navigation.
- **Session result**: Lets the student review study notes and optionally copy them to the next unfinished step. It announces when the assignment is completed.

## How Priority Scoring Works

`FocusService.calculatePriorityScore` scores each unfinished assignment from 5 factors:

1. **Due date**:
   - Due now or overdue (within 7 days): `100`
   - Due within 24 hours: `80`
   - Due within 72 hours: `50`
   - Overdue more than 7 days: `40` (lowered so current work comes first)
   - Later or no due date: `20`
2. **Progress done**: `0` to `30` (closer to finished gets more points).
3. **Worked on recently**: `+15` if a session was logged in the last 24 hours.
4. **Task type**: `exam` `+15`, `project` `+10`, `homework` `+0`.
5. **Task size (due within 48 hours, not overdue)**: `+10` if over 120 minutes left, `+5` if 60 to 120 minutes left.

The `Today` tab shows up to three high-scoring assignments. It suggests the first unfinished step, or offers to add a step if the assignment has none. Deadline ranges use whole-hour rounding. A selected midnight is an exact due time; a date without a time remains due until the following midnight.

## What We Used From Outside Class

Most of the UI uses widgets covered in weeks 1 to 12 (`StatelessWidget`, `StatefulWidget`, `setState`, `ListView.builder`, `Card`, `ListTile`, `CircleAvatar`, `Checkbox`, `Form`, `TextFormField`, `DropdownButtonFormField`, `Navigator.push`/`pop`, and `BottomNavigationBar`).

The app uses these standard APIs that may not have been covered in the lesson `.dart` files:

- **`Timer.periodic` (`dart:async`)** in `lib/ui/screens/study_session/timer_screen.dart`
  - Why: Updates the countdown text by 1 second while the timer is running and cancels cleanly in `dispose()`.
  - Docs: [Timer.periodic API reference](https://api.dart.dev/dart-async/Timer/Timer.periodic.html)
- **`showDatePicker`** in `lib/ui/screens/assignments/assignment_form.dart`
  - Why: Opens Flutter's built-in calendar dialog to pick an optional due date instead of parsing typed date strings.
  - Docs: [showDatePicker API reference](https://api.flutter.dev/flutter/material/showDatePicker.html)
- **`showTimePicker`** in `lib/ui/screens/assignments/assignment_form.dart`
  - Why: Lets the student optionally choose a due time using Flutter's built-in time picker.
  - Docs: [showTimePicker API reference](https://api.flutter.dev/flutter/material/showTimePicker.html)
- **`ReorderableListView.builder` & `ReorderableDelayedDragStartListener`** in `lib/ui/screens/assignment_steps/assignment_steps_screen.dart`
  - Why: Lets you press and hold a step to drag and reorder it without adding an external package.
  - Docs: [ReorderableListView API reference](https://api.flutter.dev/flutter/material/ReorderableListView-class.html)
- **`Dismissible`** in `lib/ui/screens/assignment_steps/assignment_steps_screen.dart`
  - Why: Lets you swipe left on a step to delete it with a confirmation dialog.
  - Docs: [Dismissible API reference](https://api.flutter.dev/flutter/widgets/Dismissible-class.html)

Debug builds start with sample courses, assignments, step descriptions, and a study note. Profile and release builds start empty. All data is kept in memory and resets when the app restarts.

## How to Run

1. Get dependencies:
   ```bash
   flutter pub get
   ```

2. Run tests:
   ```bash
   flutter test
   ```

3. Run the app:
   ```bash
   flutter run -d macos
   ```
   You can also use `flutter run -d chrome`, or open an iOS Simulator / Android Emulator and run `flutter run`.

## Current Limitations

- All data is stored in memory and is lost when the app closes. Debug builds reload sample data; profile and release builds start empty.
- Study time is saved in seconds. History shows the exact time, while the daily goal shows completed whole minutes after adding the sessions together.
