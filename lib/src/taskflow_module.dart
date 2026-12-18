import 'package:flutter/material.dart';

import 'data/task_storage.dart';
import 'state/task_controller.dart';
import 'ui/screens/task_list_screen.dart';
import 'ui/taskflow_scope.dart';

/// The whole task manager as one widget.
///
/// Drop it into a tab, a drawer destination or a route of any app. It keeps
/// its own navigation stack, so opening a task doesn't disturb the host's
/// navigation. Pass a [TaskStorage] to decide where tasks are saved.
class TaskFlowModule extends StatefulWidget {
  const TaskFlowModule({
    super.key,
    required this.storage,
    this.title = 'Tasks',
  });

  final TaskStorage storage;
  final String title;

  @override
  State<TaskFlowModule> createState() => _TaskFlowModuleState();
}

class _TaskFlowModuleState extends State<TaskFlowModule> {
  final GlobalKey<NavigatorState> _navigatorKey = GlobalKey<NavigatorState>();
  late final TaskController _controller;

  @override
  void initState() {
    super.initState();
    _controller = TaskController(storage: widget.storage);
    _controller.load();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return TaskFlowScope(
      controller: _controller,
      // Sends the system back button to the module's own stack first.
      child: NavigatorPopHandler(
        onPop: () => _navigatorKey.currentState?.maybePop(),
        child: Navigator(
          key: _navigatorKey,
          onGenerateRoute: (_) => MaterialPageRoute<void>(
            builder: (_) => TaskListScreen(title: widget.title),
          ),
        ),
      ),
    );
  }
}
