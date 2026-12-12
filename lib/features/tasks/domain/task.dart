/// A unit of work. A goal is a task whose purpose is to group subtasks.
enum TaskKind { task, goal }

/// Priority ordered from least to most urgent; the index is persisted.
enum Priority { none, low, medium, high }

class Task {
  Task({
    this.id,
    this.parentId,
    required this.title,
    this.notes,
    this.kind = TaskKind.task,
    this.priority = Priority.none,
    this.startDate,
    this.dueDate,
    required this.createdAt,
    this.completedAt,
  });

  /// Builds a new, validated task that has not been persisted yet.
  factory Task.draft({
    required String title,
    int? parentId,
    String? notes,
    TaskKind kind = TaskKind.task,
    Priority priority = Priority.none,
    DateTime? startDate,
    DateTime? dueDate,
    DateTime? now,
  }) {
    final task = Task(
      parentId: parentId,
      title: title.trim(),
      notes: notes,
      kind: kind,
      priority: priority,
      startDate: startDate,
      dueDate: dueDate,
      createdAt: now ?? DateTime.now(),
    );
    task.validate();
    return task;
  }

  final int? id;
  final int? parentId;
  final String title;
  final String? notes;
  final TaskKind kind;
  final Priority priority;
  final DateTime? startDate;
  final DateTime? dueDate;
  final DateTime createdAt;
  final DateTime? completedAt;

  bool get isDone => completedAt != null;
  bool get isGoal => kind == TaskKind.goal;

  void validate() {
    if (title.trim().isEmpty) {
      throw ArgumentError.value(title, 'title', 'must not be empty');
    }
    final start = startDate;
    final due = dueDate;
    if (start != null && due != null && start.isAfter(due)) {
      throw ArgumentError.value(start, 'startDate', 'must not be after the due date');
    }
  }

  bool isOverdue(DateTime now) {
    final due = dueDate;
    if (due == null || isDone) return false;
    return due.isBefore(DateTime(now.year, now.month, now.day));
  }

  static const _unset = Object();

  Task copyWith({
    Object? id = _unset,
    Object? parentId = _unset,
    String? title,
    Object? notes = _unset,
    TaskKind? kind,
    Priority? priority,
    Object? startDate = _unset,
    Object? dueDate = _unset,
    DateTime? createdAt,
    Object? completedAt = _unset,
  }) {
    return Task(
      id: identical(id, _unset) ? this.id : id as int?,
      parentId: identical(parentId, _unset) ? this.parentId : parentId as int?,
      title: title ?? this.title,
      notes: identical(notes, _unset) ? this.notes : notes as String?,
      kind: kind ?? this.kind,
      priority: priority ?? this.priority,
      startDate: identical(startDate, _unset) ? this.startDate : startDate as DateTime?,
      dueDate: identical(dueDate, _unset) ? this.dueDate : dueDate as DateTime?,
      createdAt: createdAt ?? this.createdAt,
      completedAt: identical(completedAt, _unset) ? this.completedAt : completedAt as DateTime?,
    );
  }
}
