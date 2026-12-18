import 'package:flutter/material.dart';

import '../../models/task.dart';
import '../taskflow_scope.dart';
import '../widgets/task_form_sheet.dart';
import '../widgets/task_tile.dart';
import 'follow_ups_screen.dart';
import 'task_detail_screen.dart';

enum TaskFilter { open, done, all }

/// Home screen of the module: the top-level tasks.
class TaskListScreen extends StatefulWidget {
  const TaskListScreen({super.key, required this.title});

  final String title;

  @override
  State<TaskListScreen> createState() => _TaskListScreenState();
}

class _TaskListScreenState extends State<TaskListScreen> {
  TaskFilter _filter = TaskFilter.open;

  List<Task> _visible(List<Task> tasks) {
    switch (_filter) {
      case TaskFilter.open:
        return tasks.where((t) => !t.isDone).toList();
      case TaskFilter.done:
        return tasks.where((t) => t.isDone).toList();
      case TaskFilter.all:
        return tasks;
    }
  }

  @override
  Widget build(BuildContext context) {
    final controller = TaskFlowScope.of(context);
    final dueCount = controller.dueFollowUps().length;
    final tasks = _visible(controller.rootTasks);

    return Scaffold(
      appBar: AppBar(
        title: Text(widget.title),
        actions: [
          IconButton(
            tooltip: 'Follow-ups',
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute<void>(builder: (_) => const FollowUpsScreen()),
            ),
            icon: Badge(
              isLabelVisible: dueCount > 0,
              label: Text('$dueCount'),
              child: const Icon(Icons.notifications_outlined),
            ),
          ),
        ],
      ),
      body: !controller.isLoaded
          ? const Center(child: CircularProgressIndicator())
          : Column(
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
                  child: SegmentedButton<TaskFilter>(
                    segments: const [
                      ButtonSegment(value: TaskFilter.open, label: Text('Open')),
                      ButtonSegment(value: TaskFilter.done, label: Text('Done')),
                      ButtonSegment(value: TaskFilter.all, label: Text('All')),
                    ],
                    selected: {_filter},
                    onSelectionChanged: (s) => setState(() => _filter = s.first),
                  ),
                ),
                Expanded(
                  child: tasks.isEmpty
                      ? _EmptyState(filter: _filter)
                      : ListView.separated(
                          padding: const EdgeInsets.only(bottom: 88),
                          itemCount: tasks.length,
                          separatorBuilder: (_, __) => const Divider(height: 1),
                          itemBuilder: (context, i) => TaskTile(
                            task: tasks[i],
                            onTap: () => openTask(context, tasks[i].id),
                          ),
                        ),
                ),
              ],
            ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => showTaskForm(context, controller),
        icon: const Icon(Icons.add),
        label: const Text('New task'),
      ),
    );
  }
}

class _EmptyState extends StatelessWidget {
  const _EmptyState({required this.filter});

  final TaskFilter filter;

  @override
  Widget build(BuildContext context) {
    final message = switch (filter) {
      TaskFilter.open => 'Nothing open. Add a task to get started.',
      TaskFilter.done => 'No finished tasks yet.',
      TaskFilter.all => 'No tasks yet.',
    };
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Text(
          message,
          textAlign: TextAlign.center,
          style: TextStyle(color: Theme.of(context).colorScheme.outline),
        ),
      ),
    );
  }
}

/// Pushes the detail screen for a task.
void openTask(BuildContext context, String taskId) {
  Navigator.of(context).push(
    MaterialPageRoute<void>(builder: (_) => TaskDetailScreen(taskId: taskId)),
  );
}
