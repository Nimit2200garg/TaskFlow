import 'package:flutter/material.dart';

import '../../state/task_controller.dart';
import '../../utils/format.dart';
import '../taskflow_scope.dart';
import 'task_list_screen.dart';

/// Every open follow-up across all tasks: what's due now, then what's coming.
class FollowUpsScreen extends StatelessWidget {
  const FollowUpsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final controller = TaskFlowScope.of(context);
    final due = controller.dueFollowUps();
    final upcoming = controller.upcomingFollowUps();

    return Scaffold(
      appBar: AppBar(title: const Text('Follow-ups')),
      body: due.isEmpty && upcoming.isEmpty
          ? Center(
              child: Text(
                'No follow-ups scheduled.',
                style: TextStyle(color: Theme.of(context).colorScheme.outline),
              ),
            )
          : ListView(
              children: [
                if (due.isNotEmpty) ...[
                  const _Label('Due now'),
                  for (final entry in due)
                    _EntryTile(entry: entry, controller: controller, isDue: true),
                ],
                if (upcoming.isNotEmpty) ...[
                  const _Label('Coming up'),
                  for (final entry in upcoming)
                    _EntryTile(
                        entry: entry, controller: controller, isDue: false),
                ],
              ],
            ),
    );
  }
}

class _Label extends StatelessWidget {
  const _Label(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 20, 16, 4),
      child: Text(text, style: Theme.of(context).textTheme.titleSmall),
    );
  }
}

enum _SnoozeOption { hour, day, week }

class _EntryTile extends StatelessWidget {
  const _EntryTile({
    required this.entry,
    required this.controller,
    required this.isDue,
  });

  final FollowUpEntry entry;
  final TaskController controller;
  final bool isDue;

  Duration _duration(_SnoozeOption option) => switch (option) {
        _SnoozeOption.hour => const Duration(hours: 1),
        _SnoozeOption.day => const Duration(days: 1),
        _SnoozeOption.week => const Duration(days: 7),
      };

  @override
  Widget build(BuildContext context) {
    final taskId = entry.task.id;
    final followUpId = entry.followUp.id;
    final errorColor = Theme.of(context).colorScheme.error;

    return ListTile(
      onTap: () => openTask(context, taskId),
      leading: Checkbox(
        value: false,
        onChanged: (_) => controller.setFollowUpDone(taskId, followUpId, true),
      ),
      title: Text(entry.followUp.note),
      subtitle: Text(
        '${entry.task.title}  ·  ${formatDateTime(entry.followUp.remindAt)}',
        style: isDue ? TextStyle(color: errorColor) : null,
      ),
      trailing: PopupMenuButton<_SnoozeOption>(
        tooltip: 'Snooze',
        icon: const Icon(Icons.snooze),
        onSelected: (option) =>
            controller.snoozeFollowUp(taskId, followUpId, _duration(option)),
        itemBuilder: (_) => const [
          PopupMenuItem(value: _SnoozeOption.hour, child: Text('1 hour')),
          PopupMenuItem(value: _SnoozeOption.day, child: Text('1 day')),
          PopupMenuItem(value: _SnoozeOption.week, child: Text('1 week')),
        ],
      ),
    );
  }
}
