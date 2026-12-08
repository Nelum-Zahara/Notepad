/// Represents a trackable task that is either pending or completed.
class TaskRecord {
  const TaskRecord({
    required this.id,
    required this.title,
    required this.createdAt,
    this.isCompleted = false,
    this.completedAt,
  });

  final String id;
  final String title;
  final DateTime createdAt;
  final bool isCompleted;
  final DateTime? completedAt;

  /// Returns a copy of this task with the specified fields updated.
  TaskRecord copyWith({
    String? title,
    bool? isCompleted,
    DateTime? completedAt,
    bool clearCompletedAt = false,
  }) {
    return TaskRecord(
      id: id,
      title: title ?? this.title,
      createdAt: createdAt,
      isCompleted: isCompleted ?? this.isCompleted,
      completedAt: clearCompletedAt ? null : (completedAt ?? this.completedAt),
    );
  }
}
