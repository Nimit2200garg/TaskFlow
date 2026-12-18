import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../models/task.dart';

/// Where tasks are kept. The module only talks to this interface, so a host
/// app can swap in its own backend (REST, SQLite, Firebase) without touching
/// the UI or the task logic.
abstract class TaskStorage {
  Future<List<Task>> loadTasks();
  Future<void> saveTasks(List<Task> tasks);
}

/// Saves tasks on the device as JSON via shared_preferences.
/// [namespace] keeps each user's list separate, e.g. an employee id.
class LocalTaskStorage implements TaskStorage {
  LocalTaskStorage({this.namespace = 'default'});

  final String namespace;

  String get _key => 'taskflow.tasks.$namespace';

  @override
  Future<List<Task>> loadTasks() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_key);
    if (raw == null || raw.isEmpty) return [];
    final decoded = jsonDecode(raw) as List<dynamic>;
    return decoded
        .map((item) => Task.fromJson(item as Map<String, dynamic>))
        .toList();
  }

  @override
  Future<void> saveTasks(List<Task> tasks) async {
    final prefs = await SharedPreferences.getInstance();
    final raw = jsonEncode(tasks.map((t) => t.toJson()).toList());
    await prefs.setString(_key, raw);
  }
}

/// Keeps tasks in memory only. Used in tests and previews.
class InMemoryTaskStorage implements TaskStorage {
  InMemoryTaskStorage([List<Task>? seed]) : _tasks = List.of(seed ?? const []);

  List<Task> _tasks;

  @override
  Future<List<Task>> loadTasks() async => List.of(_tasks);

  @override
  Future<void> saveTasks(List<Task> tasks) async {
    _tasks = List.of(tasks);
  }
}
