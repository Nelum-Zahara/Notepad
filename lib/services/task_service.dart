import 'dart:collection';

import 'package:flutter/foundation.dart';

import '../models/task_record.dart';

/// Manages tasks to be done and completed task records.
class TaskService extends ChangeNotifier {
  final List<TaskRecord> _tasks = [];
  int _nextId = 1;

  /// All tasks ordered with newest items first within their list.
  UnmodifiableListView<TaskRecord> get tasks => UnmodifiableListView(_tasks);

  /// Tasks that are still to be done.
  List<TaskRecord> get pendingTasks =>
      _tasks.where((task) => !task.isCompleted).toList(growable: false);

  /// Tasks that have been marked as completed.
  List<TaskRecord> get completedTasks =>
      _tasks.where((task) => task.isCompleted).toList(growable: false);

  /// Adds a new pending task if [title] is non-empty.
  TaskRecord? addTask(String title) {
    final trimmed = title.trim();
    if (trimmed.isEmpty) return null;

    final task = TaskRecord(
      id: '${_nextId++}',
      title: trimmed,
      createdAt: DateTime.now(),
    );
    _tasks.insert(0, task);
    notifyListeners();
    return task;
  }

  /// Toggles whether the task with [id] is completed.
  void toggleTask(String id) {
    final index = _tasks.indexWhere((task) => task.id == id);
    if (index == -1) return;

    final current = _tasks[index];
    final nextCompleted = !current.isCompleted;
    _tasks[index] = current.copyWith(
      isCompleted: nextCompleted,
      completedAt: nextCompleted ? DateTime.now() : null,
      clearCompletedAt: !nextCompleted,
    );
    notifyListeners();
  }

  /// Deletes the task with the matching [id].
  void deleteTask(String id) {
    final removedCount = _tasks.length;
    _tasks.removeWhere((task) => task.id == id);
    if (_tasks.length != removedCount) {
      notifyListeners();
    }
  }

  /// Removes all completed tasks from the record.
  void clearCompleted() {
    final removedCount = _tasks.length;
    _tasks.removeWhere((task) => task.isCompleted);
    if (_tasks.length != removedCount) {
      notifyListeners();
    }
  }
}
