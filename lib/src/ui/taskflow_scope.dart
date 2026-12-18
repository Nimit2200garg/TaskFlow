import 'package:flutter/widgets.dart';

import '../state/task_controller.dart';

/// Makes the [TaskController] available to every screen inside the module
/// and rebuilds those screens whenever the controller changes.
class TaskFlowScope extends InheritedNotifier<TaskController> {
  const TaskFlowScope({
    super.key,
    required TaskController controller,
    required super.child,
  }) : super(notifier: controller);

  static TaskController of(BuildContext context) {
    final scope = context.dependOnInheritedWidgetOfExactType<TaskFlowScope>();
    assert(scope != null, 'No TaskFlowScope above this widget. '
        'Wrap the screen in TaskFlowModule.');
    return scope!.notifier!;
  }
}
