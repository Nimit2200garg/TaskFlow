import 'follow_up.dart';

enum TaskPriority { low, medium, high }

/// One task. Subtasks are plain tasks whose [parentId] points at another
/// task, so the tree can be any depth while storage stays a flat list.
class Task {
  const Task({
    required this.id,
    required this.title,
    required this.createdAt,
    this.parentId,
    this.notes = '',
    this.priority = TaskPriority.medium,
    this.dueDate,
    this.isDone = false,
    this.completedAt,
    this.followUps = const [],
  });

  final String id;
  final String? parentId;
  final String title;
  final String notes;
  final TaskPriority priority;
  final DateTime? dueDate;
  final bool isDone;
  final DateTime createdAt;
  final DateTime? completedAt;
  final List<FollowUp> followUps;

  bool get isRoot => parentId == null;

  bool isOverdue(DateTime now) =>
      !isDone && dueDate != null && dueDate!.isBefore(now);

  Task copyWith({
    String? title,
    String? notes,
    TaskPriority? priority,
    DateTime? dueDate,
    bool clearDueDate = false,
    bool? isDone,
    DateTime? completedAt,
    bool clearCompletedAt = false,
    List<FollowUp>? followUps,
  }) {
    return Task(
      id: id,
      parentId: parentId,
      title: title ?? this.title,
      notes: notes ?? this.notes,
      priority: priority ?? this.priority,
      dueDate: clearDueDate ? null : (dueDate ?? this.dueDate),
      isDone: isDone ?? this.isDone,
      createdAt: createdAt,
      completedAt:
          clearCompletedAt ? null : (completedAt ?? this.completedAt),
      followUps: followUps ?? this.followUps,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'parentId': parentId,
        'title': title,
        'notes': notes,
        'priority': priority.name,
        'dueDate': dueDate?.toIso8601String(),
        'isDone': isDone,
        'createdAt': createdAt.toIso8601String(),
        'completedAt': completedAt?.toIso8601String(),
        'followUps': followUps.map((f) => f.toJson()).toList(),
      };

  factory Task.fromJson(Map<String, dynamic> json) {
    DateTime? date(String key) {
      final value = json[key] as String?;
      return value == null ? null : DateTime.parse(value);
    }

    return Task(
      id: json['id'] as String,
      parentId: json['parentId'] as String?,
      title: json['title'] as String,
      notes: json['notes'] as String? ?? '',
      priority: TaskPriority.values.firstWhere(
        (p) => p.name == json['priority'],
        orElse: () => TaskPriority.medium,
      ),
      dueDate: date('dueDate'),
      isDone: json['isDone'] as bool? ?? false,
      createdAt: date('createdAt') ?? DateTime.now(),
      completedAt: date('completedAt'),
      followUps: (json['followUps'] as List<dynamic>? ?? const [])
          .map((f) => FollowUp.fromJson(f as Map<String, dynamic>))
          .toList(),
    );
  }
}
