/// A reminder attached to a task: "check back on this at a given time".
class FollowUp {
  const FollowUp({
    required this.id,
    required this.note,
    required this.remindAt,
    this.isDone = false,
  });

  final String id;
  final String note;
  final DateTime remindAt;
  final bool isDone;

  /// Due once its time has arrived and it hasn't been closed.
  bool isDue(DateTime now) => !isDone && !remindAt.isAfter(now);

  FollowUp copyWith({String? note, DateTime? remindAt, bool? isDone}) {
    return FollowUp(
      id: id,
      note: note ?? this.note,
      remindAt: remindAt ?? this.remindAt,
      isDone: isDone ?? this.isDone,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'note': note,
        'remindAt': remindAt.toIso8601String(),
        'isDone': isDone,
      };

  factory FollowUp.fromJson(Map<String, dynamic> json) {
    return FollowUp(
      id: json['id'] as String,
      note: json['note'] as String? ?? '',
      remindAt: DateTime.parse(json['remindAt'] as String),
      isDone: json['isDone'] as bool? ?? false,
    );
  }
}
