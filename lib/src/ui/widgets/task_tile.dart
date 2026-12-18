import 'package:flutter/material.dart';

import '../../models/task.dart';
import '../../utils/format.dart';
import '../taskflow_scope.dart';

Color priorityColor(TaskPriority priority) {
  switch (priority) {
    case TaskPriority.high:
      return Colors.red.shade400;
    case TaskPriority.medium:
      return Colors.amber.shade600;
    case TaskPriority.low:
      return Colors.green.shade400;
  }
}

/// One row in a task list: checkbox, title, due date, subtask progress.
class TaskTile extends StatelessWidget {
  const TaskTile({super.key, required this.task, required this.onTap});

  final Task task;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final controller = TaskFlowScope.of(context);
    final theme = Theme.of(context);
    final subtasks = controller.descendantsOf(task.id);
    final doneSubtasks = subtasks.where((t) => t.isDone).length;
    final openFollowUps = task.followUps.where((f) => !f.isDone).length;
    final overdue = task.isOverdue(controller.now);

    final meta = <String>[
      if (task.dueDate != null) 'Due ${formatDate(task.dueDate!)}',
      if (subtasks.isNotEmpty) '$doneSubtasks/${subtasks.length} subtasks',
      if (openFollowUps > 0)
        '$openFollowUps follow-up${openFollowUps == 1 ? '' : 's'}',
    ];

    return ListTile(
      onTap: onTap,
      leading: Checkbox(
        value: task.isDone,
        onChanged: (value) => controller.setDone(task.id, value ?? false),
      ),
      title: Text(
        task.title,
        style: task.isDone
            ? TextStyle(
                decoration: TextDecoration.lineThrough,
                color: theme.colorScheme.outline,
              )
            : null,
      ),
      subtitle: meta.isEmpty && subtasks.isEmpty
          ? null
          : Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (meta.isNotEmpty)
                  Text(
                    meta.join('  ·  '),
                    style: overdue
                        ? TextStyle(color: theme.colorScheme.error)
                        : null,
                  ),
                if (subtasks.isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.only(top: 6),
                    child: LinearProgressIndicator(
                      value: controller.progressOf(task.id),
                      minHeight: 4,
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
              ],
            ),
      trailing: Icon(Icons.circle, size: 12, color: priorityColor(task.priority)),
    );
  }
}
