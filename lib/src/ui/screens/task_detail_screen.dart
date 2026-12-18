import 'package:flutter/material.dart';

import '../../models/follow_up.dart';
import '../../models/task.dart';
import '../../state/task_controller.dart';
import '../../utils/format.dart';
import '../taskflow_scope.dart';
import '../widgets/follow_up_sheet.dart';
import '../widgets/task_form_sheet.dart';
import '../widgets/task_tile.dart';
import 'task_list_screen.dart';

/// One task with its subtasks and follow-ups. Tapping a subtask opens this
/// same screen for it, so you can drill down as deep as the tree goes.
class TaskDetailScreen extends StatelessWidget {
  const TaskDetailScreen({super.key, required this.taskId});

  final String taskId;

  Future<void> _confirmDelete(
    BuildContext context,
    TaskController controller,
    Task task,
  ) async {
    final subtaskCount = controller.descendantsOf(task.id).length;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Delete task?'),
        content: Text(subtaskCount == 0
            ? '"${task.title}" will be removed.'
            : '"${task.title}" and its $subtaskCount '
                'subtask${subtaskCount == 1 ? '' : 's'} will be removed.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (confirmed != true || !context.mounted) return;
    Navigator.of(context).pop();
    await controller.deleteTask(task.id);
  }

  @override
  Widget build(BuildContext context) {
    final controller = TaskFlowScope.of(context);
    final task = controller.byId(taskId);

    if (task == null) {
      return Scaffold(
        appBar: AppBar(),
        body: const Center(child: Text('This task no longer exists.')),
      );
    }

    final theme = Theme.of(context);
    final path = controller.ancestorsOf(task.id);
    final subtasks = controller.childrenOf(task.id);
    final hasDescendants = subtasks.isNotEmpty;

    return Scaffold(
      appBar: AppBar(
        title: Text(task.title, overflow: TextOverflow.ellipsis),
        actions: [
          IconButton(
            tooltip: 'Edit',
            onPressed: () => showTaskForm(context, controller, existing: task),
            icon: const Icon(Icons.edit_outlined),
          ),
          IconButton(
            tooltip: 'Delete',
            onPressed: () => _confirmDelete(context, controller, task),
            icon: const Icon(Icons.delete_outline),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.only(bottom: 32),
        children: [
          if (path.isNotEmpty)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
              child: Text(
                path.map((t) => t.title).join('  ›  '),
                style: theme.textTheme.bodySmall
                    ?.copyWith(color: theme.colorScheme.outline),
              ),
            ),
          CheckboxListTile(
            value: task.isDone,
            onChanged: (v) => controller.setDone(task.id, v ?? false),
            controlAffinity: ListTileControlAffinity.leading,
            title: Text(task.isDone ? 'Completed' : 'Mark as done'),
            subtitle: task.isDone && task.completedAt != null
                ? Text('on ${formatDateTime(task.completedAt!)}')
                : null,
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                Chip(
                  avatar: Icon(Icons.circle,
                      size: 12, color: priorityColor(task.priority)),
                  label: Text('${task.priority.name[0].toUpperCase()}'
                      '${task.priority.name.substring(1)} priority'),
                ),
                if (task.dueDate != null)
                  Chip(
                    avatar: const Icon(Icons.event_outlined, size: 18),
                    label: Text('Due ${formatDate(task.dueDate!)}'),
                  ),
              ],
            ),
          ),
          if (task.notes.isNotEmpty)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
              child: Text(task.notes, style: theme.textTheme.bodyLarge),
            ),
          if (hasDescendants)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
              child: LinearProgressIndicator(
                value: controller.progressOf(task.id),
                minHeight: 6,
                borderRadius: BorderRadius.circular(3),
              ),
            ),
          _SectionHeader(
            title: 'Subtasks',
            actionLabel: 'Add subtask',
            onAction: () =>
                showTaskForm(context, controller, parentId: task.id),
          ),
          if (subtasks.isEmpty)
            const _Hint('Break this task into smaller steps.')
          else
            for (final sub in subtasks)
              TaskTile(task: sub, onTap: () => openTask(context, sub.id)),
          _SectionHeader(
            title: 'Follow-ups',
            actionLabel: 'Add follow-up',
            onAction: () => showFollowUpForm(context, controller, task.id),
          ),
          if (task.followUps.isEmpty)
            const _Hint('Set a reminder to check back on this task.')
          else
            for (final f in task.followUps)
              _FollowUpRow(task: task, followUp: f, controller: controller),
        ],
      ),
    );
  }
}

class _SectionHeader extends StatelessWidget {
  const _SectionHeader({
    required this.title,
    required this.actionLabel,
    required this.onAction,
  });

  final String title;
  final String actionLabel;
  final VoidCallback onAction;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 24, 8, 4),
      child: Row(
        children: [
          Expanded(
            child: Text(title, style: Theme.of(context).textTheme.titleMedium),
          ),
          TextButton.icon(
            onPressed: onAction,
            icon: const Icon(Icons.add, size: 18),
            label: Text(actionLabel),
          ),
        ],
      ),
    );
  }
}

class _Hint extends StatelessWidget {
  const _Hint(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      child: Text(
        text,
        style: TextStyle(color: Theme.of(context).colorScheme.outline),
      ),
    );
  }
}

class _FollowUpRow extends StatelessWidget {
  const _FollowUpRow({
    required this.task,
    required this.followUp,
    required this.controller,
  });

  final Task task;
  final FollowUp followUp;
  final TaskController controller;

  @override
  Widget build(BuildContext context) {
    final due = followUp.isDue(controller.now);
    final theme = Theme.of(context);

    return ListTile(
      leading: Checkbox(
        value: followUp.isDone,
        onChanged: (v) =>
            controller.setFollowUpDone(task.id, followUp.id, v ?? false),
      ),
      title: Text(
        followUp.note,
        style: followUp.isDone
            ? const TextStyle(decoration: TextDecoration.lineThrough)
            : null,
      ),
      subtitle: Text(
        due ? 'Due since ${formatDateTime(followUp.remindAt)}'
            : formatDateTime(followUp.remindAt),
        style: due ? TextStyle(color: theme.colorScheme.error) : null,
      ),
      trailing: IconButton(
        tooltip: 'Remove',
        icon: const Icon(Icons.close),
        onPressed: () => controller.deleteFollowUp(task.id, followUp.id),
      ),
    );
  }
}
