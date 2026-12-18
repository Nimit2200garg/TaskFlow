import 'package:flutter/foundation.dart';

import '../data/task_storage.dart';
import '../models/follow_up.dart';
import '../models/task.dart';
import '../utils/id.dart';

/// A follow-up together with the task it belongs to.
class FollowUpEntry {
  const FollowUpEntry(this.task, this.followUp);

  final Task task;
  final FollowUp followUp;
}

/// Holds all tasks and every rule about how they change.
///
/// Tasks are stored flat in a map keyed by id; the tree is rebuilt on demand
/// from parentId links. Screens listen to this controller and redraw when it
/// calls notifyListeners().
class TaskController extends ChangeNotifier {
  TaskController({
    required TaskStorage storage,
    DateTime Function()? clock,
  })  : _storage = storage,
        _clock = clock ?? DateTime.now;

  final TaskStorage _storage;
  final DateTime Function() _clock;
  final Map<String, Task> _tasks = {};

  bool _loaded = false;
  bool get isLoaded => _loaded;

  DateTime get now => _clock();

  Future<void> load() async {
    final saved = await _storage.loadTasks();
    _tasks
      ..clear()
      ..addEntries(saved.map((t) => MapEntry(t.id, t)));
    _loaded = true;
    notifyListeners();
  }

  // ---------------------------------------------------------------- reading

  Task? byId(String id) => _tasks[id];

  List<Task> get allTasks => _sorted(_tasks.values);

  List<Task> get rootTasks => _sorted(_tasks.values.where((t) => t.isRoot));

  List<Task> childrenOf(String id) =>
      _sorted(_tasks.values.where((t) => t.parentId == id));

  /// Every task below [id], at any depth.
  List<Task> descendantsOf(String id) {
    final result = <Task>[];
    for (final child in childrenOf(id)) {
      result
        ..add(child)
        ..addAll(descendantsOf(child.id));
    }
    return result;
  }

  /// Ancestors of [id] from the top-level task down, not including [id].
  List<Task> ancestorsOf(String id) {
    final path = <Task>[];
    var parentId = _tasks[id]?.parentId;
    while (parentId != null) {
      final parent = _tasks[parentId];
      if (parent == null) break;
      path.insert(0, parent);
      parentId = parent.parentId;
    }
    return path;
  }

  /// Share of finished work under a task, from 0 to 1.
  /// A task with no subtasks is either 0 or 1.
  double progressOf(String id) {
    final below = descendantsOf(id);
    if (below.isEmpty) return (_tasks[id]?.isDone ?? false) ? 1 : 0;
    return below.where((t) => t.isDone).length / below.length;
  }

  /// Open follow-ups whose time has come, oldest first.
  List<FollowUpEntry> dueFollowUps() {
    final current = _clock();
    return _followUpEntries((f) => f.isDue(current));
  }

  /// Open follow-ups still in the future, soonest first.
  List<FollowUpEntry> upcomingFollowUps() {
    final current = _clock();
    return _followUpEntries((f) => !f.isDone && f.remindAt.isAfter(current));
  }

  // ---------------------------------------------------------------- tasks

  Future<Task> addTask({
    required String title,
    String? parentId,
    String notes = '',
    TaskPriority priority = TaskPriority.medium,
    DateTime? dueDate,
  }) async {
    if (title.trim().isEmpty) {
      throw ArgumentError('Task title cannot be empty');
    }
    if (parentId != null && !_tasks.containsKey(parentId)) {
      throw ArgumentError('No task with id $parentId');
    }
    final task = Task(
      id: newId(),
      parentId: parentId,
      title: title.trim(),
      notes: notes.trim(),
      priority: priority,
      dueDate: dueDate,
      createdAt: _clock(),
    );
    _tasks[task.id] = task;
    // A new open subtask means its parents aren't finished any more.
    _reopenUpwards(parentId);
    await _commit();
    return task;
  }

  Future<void> updateTask(Task updated) async {
    if (!_tasks.containsKey(updated.id)) return;
    _tasks[updated.id] = updated;
    await _commit();
  }

  /// Deletes the task and everything under it.
  Future<void> deleteTask(String id) async {
    final task = _tasks[id];
    if (task == null) return;
    for (final child in descendantsOf(id)) {
      _tasks.remove(child.id);
    }
    _tasks.remove(id);
    // Removing the last open subtask can finish the parent.
    _completeUpwards(task.parentId, _clock());
    await _commit();
  }

  /// Ticking a task ticks everything under it; finishing the last open
  /// subtask ticks the parent. Unticking reopens the parents.
  Future<void> setDone(String id, bool done) async {
    final task = _tasks[id];
    if (task == null || task.isDone == done) return;
    final current = _clock();

    if (done) {
      _tasks[id] = task.copyWith(isDone: true, completedAt: current);
      for (final child in descendantsOf(id)) {
        if (!child.isDone) {
          _tasks[child.id] =
              child.copyWith(isDone: true, completedAt: current);
        }
      }
      _completeUpwards(task.parentId, current);
    } else {
      _tasks[id] = task.copyWith(isDone: false, clearCompletedAt: true);
      _reopenUpwards(task.parentId);
    }
    await _commit();
  }

  // ---------------------------------------------------------------- follow-ups

  Future<FollowUp> addFollowUp(
    String taskId, {
    required String note,
    required DateTime remindAt,
  }) async {
    final task = _tasks[taskId];
    if (task == null) throw ArgumentError('No task with id $taskId');
    final followUp = FollowUp(id: newId(), note: note.trim(), remindAt: remindAt);
    final updated = [...task.followUps, followUp]
      ..sort((a, b) => a.remindAt.compareTo(b.remindAt));
    _tasks[taskId] = task.copyWith(followUps: updated);
    await _commit();
    return followUp;
  }

  Future<void> setFollowUpDone(String taskId, String followUpId, bool done) {
    return _editFollowUp(taskId, followUpId, (f) => f.copyWith(isDone: done));
  }

  /// Moves a follow-up to [by] from now.
  Future<void> snoozeFollowUp(String taskId, String followUpId, Duration by) {
    final later = _clock().add(by);
    return _editFollowUp(taskId, followUpId, (f) => f.copyWith(remindAt: later));
  }

  Future<void> deleteFollowUp(String taskId, String followUpId) async {
    final task = _tasks[taskId];
    if (task == null) return;
    _tasks[taskId] = task.copyWith(
      followUps: task.followUps.where((f) => f.id != followUpId).toList(),
    );
    await _commit();
  }

  // ---------------------------------------------------------------- helpers

  Future<void> _editFollowUp(
    String taskId,
    String followUpId,
    FollowUp Function(FollowUp) change,
  ) async {
    final task = _tasks[taskId];
    if (task == null) return;
    final updated = task.followUps
        .map((f) => f.id == followUpId ? change(f) : f)
        .toList()
      ..sort((a, b) => a.remindAt.compareTo(b.remindAt));
    _tasks[taskId] = task.copyWith(followUps: updated);
    await _commit();
  }

  List<FollowUpEntry> _followUpEntries(bool Function(FollowUp) test) {
    final entries = <FollowUpEntry>[
      for (final task in _tasks.values)
        for (final f in task.followUps)
          if (test(f)) FollowUpEntry(task, f),
    ];
    entries.sort((a, b) => a.followUp.remindAt.compareTo(b.followUp.remindAt));
    return entries;
  }

  /// Walks up from [parentId], ticking each parent whose subtasks are all done.
  void _completeUpwards(String? parentId, DateTime at) {
    var currentId = parentId;
    while (currentId != null) {
      final parent = _tasks[currentId];
      if (parent == null || parent.isDone) return;
      final children = childrenOf(currentId);
      if (children.isEmpty || children.any((c) => !c.isDone)) return;
      _tasks[currentId] = parent.copyWith(isDone: true, completedAt: at);
      currentId = parent.parentId;
    }
  }

  /// Walks up from [parentId], unticking every finished parent.
  void _reopenUpwards(String? parentId) {
    var currentId = parentId;
    while (currentId != null) {
      final parent = _tasks[currentId];
      if (parent == null) return;
      if (parent.isDone) {
        _tasks[currentId] =
            parent.copyWith(isDone: false, clearCompletedAt: true);
      }
      currentId = parent.parentId;
    }
  }

  /// Open tasks first, then by priority, due date, and age.
  List<Task> _sorted(Iterable<Task> tasks) {
    final list = tasks.toList();
    list.sort((a, b) {
      if (a.isDone != b.isDone) return a.isDone ? 1 : -1;
      final byPriority = b.priority.index.compareTo(a.priority.index);
      if (byPriority != 0) return byPriority;
      final aDue = a.dueDate, bDue = b.dueDate;
      if (aDue != null && bDue != null) {
        final byDue = aDue.compareTo(bDue);
        if (byDue != 0) return byDue;
      } else if (aDue != null) {
        return -1;
      } else if (bDue != null) {
        return 1;
      }
      return a.createdAt.compareTo(b.createdAt);
    });
    return list;
  }

  Future<void> _commit() async {
    notifyListeners();
    await _storage.saveTasks(_tasks.values.toList());
  }
}
