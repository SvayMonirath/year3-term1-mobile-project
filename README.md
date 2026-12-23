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
    assignment.dart         # task title, due date, type, and steps
    assignment_step.dart    # small step with estimated minutes and done state
    study_session.dart      # saved record of time spent on a step
    study_profile.dart      # daily goal, workload limit, step/break length
  service/
    study_service.dart      # manages courses, assignments, steps, workload
    focus_service.dart      # logs sessions, streaks, today wins, ranking
    recommended_action.dart # combines a step with its assignment and score
  screens/
    home_screen.dart        # Today, Courses, History tabs
    courses_screen.dart     # list and delete courses
    course_form.dart        # add a course
    assignments_screen.dart # list, sort, and delete assignments
    assignment_form.dart    # add an assignment with optional due date
    steps_screen.dart       # list, check off, delete, and start a step
    step_form.dart          # add a step with minutes
    timer_screen.dart       # plain countdown timer (Start/Pause, Reset, Done)
    history_screen.dart     # total minutes by course and recent sessions
```

## Screens (MVP)

- **Today**: Shows today's minutes vs. daily goal, steps done, streak, and top 3 suggested steps with a `Start` button.
- **Courses**: Add or delete courses, and tap a course to open its assignments.
- **Assignments**: Add, delete, or sort assignments (`all`, `priority`, `easiest`, `hardest`, `dueSoon`).
- **Steps**: Add, delete, check off steps, or tap play to open the timer.
- **Timer**: Shows a plain `MM:SS` countdown number with `Start`/`Pause`, `Reset`, `Done`, and `Save and stop`.
- **History**: Shows total minutes logged per course and a list of recent study sessions.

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

The `Today` tab picks the first unfinished step from each of the top 3 scoring assignments.

## What We Used From Outside Class

Most of the UI uses widgets covered in weeks 1 to 12 (`StatelessWidget`, `StatefulWidget`, `setState`, `ListView.builder`, `Card`, `ListTile`, `CircleAvatar`, `Checkbox`, `Form`, `TextFormField`, `DropdownButtonFormField`, `Navigator.push`/`pop`, and `BottomNavigationBar`).

We used two standard APIs that were not covered in the lesson `.dart` files:

- **`Timer.periodic` (`dart:async`)** in `lib/screens/timer_screen.dart`
  - Why: Updates the countdown text by 1 second while the timer is running and cancels cleanly in `dispose()`.
  - Docs: [Timer.periodic API reference](https://api.dart.dev/dart-async/Timer/Timer.periodic.html)
- **`showDatePicker`** in `lib/screens/assignment_form.dart`
  - Why: Opens Flutter's built-in calendar dialog to pick an optional due date instead of parsing typed date strings.
  - Docs: [showDatePicker API reference](https://api.flutter.dev/flutter/material/showDatePicker.html)
- **`ReorderableListView.builder` & `ReorderableDelayedDragStartListener`** in `lib/screens/steps_screen.dart`
  - Why: Lets you press and hold a step to drag and reorder it without adding an external package.
  - Docs: [ReorderableListView API reference](https://api.flutter.dev/flutter/material/ReorderableListView-class.html)
- **`Dismissible`** in `lib/screens/steps_screen.dart`
  - Why: Lets you swipe left on a step to delete it with a confirmation dialog.
  - Docs: [Dismissible API reference](https://api.flutter.dev/flutter/widgets/Dismissible-class.html)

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

- All data is stored in memory, so closing the app resets to the sample data.
- Edit forms and a profile settings screen are not built yet.
