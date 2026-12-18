import 'package:flutter/material.dart';

import '../../models/task.dart';
import '../../state/task_controller.dart';
import '../../utils/format.dart';

/// Opens the add/edit form. Pass [existing] to edit, [parentId] to add a
/// subtask, or neither to add a top-level task.
Future<void> showTaskForm(
  BuildContext context,
  TaskController controller, {
  Task? existing,
  String? parentId,
}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    builder: (_) => _TaskFormSheet(
      controller: controller,
      existing: existing,
      parentId: parentId,
    ),
  );
}

class _TaskFormSheet extends StatefulWidget {
  const _TaskFormSheet({
    required this.controller,
    this.existing,
    this.parentId,
  });

  final TaskController controller;
  final Task? existing;
  final String? parentId;

  @override
  State<_TaskFormSheet> createState() => _TaskFormSheetState();
}

class _TaskFormSheetState extends State<_TaskFormSheet> {
  late final TextEditingController _title;
  late final TextEditingController _notes;
  late TaskPriority _priority;
  DateTime? _dueDate;

  bool get _isEditing => widget.existing != null;

  @override
  void initState() {
    super.initState();
    final task = widget.existing;
    _title = TextEditingController(text: task?.title ?? '');
    _notes = TextEditingController(text: task?.notes ?? '');
    _priority = task?.priority ?? TaskPriority.medium;
    _dueDate = task?.dueDate;
  }

  @override
  void dispose() {
    _title.dispose();
    _notes.dispose();
    super.dispose();
  }

  Future<void> _pickDueDate() async {
    final today = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: _dueDate ?? today,
      firstDate: DateTime(today.year - 1),
      lastDate: DateTime(today.year + 5),
    );
    if (picked != null) setState(() => _dueDate = picked);
  }

  Future<void> _save() async {
    final title = _title.text.trim();
    if (title.isEmpty) return;
    final existing = widget.existing;
    if (existing == null) {
      await widget.controller.addTask(
        title: title,
        notes: _notes.text,
        priority: _priority,
        dueDate: _dueDate,
        parentId: widget.parentId,
      );
    } else {
      await widget.controller.updateTask(existing.copyWith(
        title: title,
        notes: _notes.text.trim(),
        priority: _priority,
        dueDate: _dueDate,
        clearDueDate: _dueDate == null,
      ));
    }
    if (mounted) Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final heading = _isEditing
        ? 'Edit task'
        : (widget.parentId == null ? 'New task' : 'New subtask');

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
          Text(heading, style: Theme.of(context).textTheme.titleLarge),
          const SizedBox(height: 16),
          TextField(
            controller: _title,
            autofocus: !_isEditing,
            textCapitalization: TextCapitalization.sentences,
            decoration: const InputDecoration(
              labelText: 'Title',
              border: OutlineInputBorder(),
            ),
            onSubmitted: (_) => _save(),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _notes,
            minLines: 2,
            maxLines: 5,
            textCapitalization: TextCapitalization.sentences,
            decoration: const InputDecoration(
              labelText: 'Notes',
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 16),
          SegmentedButton<TaskPriority>(
            segments: const [
              ButtonSegment(value: TaskPriority.low, label: Text('Low')),
              ButtonSegment(value: TaskPriority.medium, label: Text('Medium')),
              ButtonSegment(value: TaskPriority.high, label: Text('High')),
            ],
            selected: {_priority},
            onSelectionChanged: (s) => setState(() => _priority = s.first),
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              TextButton.icon(
                onPressed: _pickDueDate,
                icon: const Icon(Icons.event_outlined),
                label: Text(_dueDate == null
                    ? 'Add due date'
                    : 'Due ${formatDate(_dueDate!)}'),
              ),
              if (_dueDate != null)
                IconButton(
                  tooltip: 'Remove due date',
                  onPressed: () => setState(() => _dueDate = null),
                  icon: const Icon(Icons.close),
                ),
            ],
          ),
          const SizedBox(height: 8),
          FilledButton(
            onPressed: _save,
            child: Text(_isEditing ? 'Save' : 'Add'),
          ),
        ],
      ),
    );
  }
}
