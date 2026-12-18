/// TaskFlow: a task manager with nested subtasks and follow-ups that a host
/// app embeds as a single widget.
///
/// ```dart
/// TaskFlowModule(storage: LocalTaskStorage(namespace: employeeId))
/// ```
library;

export 'src/data/task_storage.dart';
export 'src/models/follow_up.dart';
export 'src/models/task.dart';
export 'src/state/task_controller.dart';
export 'src/taskflow_module.dart';
export 'src/ui/taskflow_scope.dart';
