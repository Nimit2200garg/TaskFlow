import 'package:flutter/material.dart';

import '../../state/task_controller.dart';
import '../../utils/format.dart';

/// Form for adding a follow-up to a task.
Future<void> showFollowUpForm(
  BuildContext context,
  TaskController controller,
  String taskId,
) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    builder: (_) => _FollowUpSheet(controller: controller, taskId: taskId),
  );
}

class _FollowUpSheet extends StatefulWidget {
  const _FollowUpSheet({required this.controller, required this.taskId});

  final TaskController controller;
  final String taskId;

  @override
  State<_FollowUpSheet> createState() => _FollowUpSheetState();
}

class _FollowUpSheetState extends State<_FollowUpSheet> {
  final TextEditingController _note = TextEditingController();
  late DateTime _remindAt;

  @override
  void initState() {
    super.initState();
    // Default: tomorrow at 10 am.
    final now = DateTime.now();
    _remindAt = DateTime(now.year, now.month, now.day + 1, 10);
  }

  @override
  void dispose() {
    _note.dispose();
    super.dispose();
  }

  Future<void> _pickTime() async {
    final now = DateTime.now();
    final date = await showDatePicker(
      context: context,
      initialDate: _remindAt.isBefore(now) ? now : _remindAt,
      firstDate: DateTime(now.year, now.month, now.day),
      lastDate: DateTime(now.year + 2),
    );
    if (date == null || !mounted) return;
    final time = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(_remindAt),
    );
    if (time == null) return;
    setState(() {
      _remindAt =
          DateTime(date.year, date.month, date.day, time.hour, time.minute);
    });
  }

  void _quickPick(Duration offset) {
    setState(() => _remindAt = DateTime.now().add(offset));
  }

  Future<void> _save() async {
    final note = _note.text.trim();
    if (note.isEmpty) return;
    await widget.controller
        .addFollowUp(widget.taskId, note: note, remindAt: _remindAt);
    if (mounted) Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.fromLTRB(
        20,
        0,
        20,
        MediaQuery.of(context).viewInsets.bottom + 20,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text('New follow-up', style: Theme.of(context).textTheme.titleLarge),
          const SizedBox(height: 16),
          TextField(
            controller: _note,
            autofocus: true,
            textCapitalization: TextCapitalization.sentences,
            decoration: const InputDecoration(
              labelText: 'What to check',
              hintText: 'e.g. Ask manager about approval',
              border: OutlineInputBorder(),
            ),
            onSubmitted: (_) => _save(),
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            children: [
              ActionChip(
                label: const Text('In 1 hour'),
                onPressed: () => _quickPick(const Duration(hours: 1)),
              ),
              ActionChip(
                label: const Text('In 1 day'),
                onPressed: () => _quickPick(const Duration(days: 1)),
              ),
              ActionChip(
                label: const Text('In 1 week'),
                onPressed: () => _quickPick(const Duration(days: 7)),
              ),
            ],
          ),
          TextButton.icon(
            onPressed: _pickTime,
            icon: const Icon(Icons.alarm),
            label: Text('Remind me ${formatDateTime(_remindAt)}'),
          ),
          const SizedBox(height: 8),
          FilledButton(onPressed: _save, child: const Text('Add follow-up')),
        ],
      ),
    );
  }
}
