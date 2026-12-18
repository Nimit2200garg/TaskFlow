# TaskFlow

A cross-platform task manager in Flutter, with nested subtasks and follow-up reminders. It's built as a self-contained module, so any app (an HRMS, for example) can add it as a single widget.

## Features

- **Subtasks at any depth.** A task can have subtasks, which can have their own subtasks, and so on. Tapping a subtask opens it on the same screen, with a breadcrumb showing where it sits.
- **Completion rules that follow the tree.** Ticking a task ticks everything under it. Finishing the last open subtask ticks the parent. Reopening or adding a subtask reopens the parents.
- **Progress bars** based on how many subtasks are done.
- **Follow-ups.** Attach "check back on this" reminders to any task. A badge shows how many are due, and there's one screen for all of them, where you can close or snooze each one.
- **Priority and due dates**, with overdue tasks marked in red.
- **Saved on the device** with shared_preferences and kept separately for each user.

## Plugging it into an app

```dart
import 'package:taskflow/taskflow.dart';

// e.g. inside a tab of the host app
TaskFlowModule(
  storage: LocalTaskStorage(namespace: employeeId),
  title: 'My tasks',
)
```

The module has its own navigation stack, so opening tasks doesn't touch the host app's routes. Storage sits behind the `TaskStorage` interface, so a host app with a backend can implement `loadTasks` and `saveTasks` against its own API, and nothing else changes.

`lib/main.dart` is a small demo host: an HRMS-style shell with Dashboard, Tasks and Leave tabs, where Tasks is the module.

## Structure

```
lib/
  taskflow.dart                 public API
  main.dart                     demo host app
  src/
    models/                     Task, FollowUp (+ JSON)
    data/task_storage.dart      storage interface, local and in-memory versions
    state/task_controller.dart  all task logic (tree, completion, follow-ups)
    taskflow_module.dart        the drop-in widget
    ui/                         screens, widgets, TaskFlowScope
test/
  task_controller_test.dart
```

Tasks are stored as a flat list, and each subtask points to its parent with `parentId`. The tree is rebuilt from those links when needed, which keeps saving and loading simple no matter how deep the nesting goes. All the rules live in `TaskController`, a `ChangeNotifier`. The UI reads from it through an `InheritedNotifier` (`TaskFlowScope`), so there's no state-management package to add.

## Running it

Requires Flutter 3.19 or later.

```bash
flutter create . --project-name taskflow   # generates android/ios/web/desktop folders
flutter pub get
flutter test
flutter run
```
