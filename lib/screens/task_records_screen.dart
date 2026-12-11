import 'package:flutter/material.dart';

import '../models/note.dart';
import '../models/note_alarm.dart';
import '../models/task_record.dart';
import '../services/alarm_service.dart';
import '../services/note_service.dart';
import '../services/task_service.dart';
import '../utils/date_formatter.dart';
import 'alarms_screen.dart';

/// Displays tasks to be done and completed tasks inside a standalone screen.
class TaskRecordsScreen extends StatelessWidget {
  const TaskRecordsScreen({
    super.key,
    required this.taskService,
    this.alarmService,
    this.noteService,
  });

  final TaskService taskService;
  final AlarmService? alarmService;
  final NoteService? noteService;

  @override
  Widget build(BuildContext context) {
    final listenables = <Listenable>[
      taskService,
      ?alarmService,
      ?noteService,
    ];

    return ListenableBuilder(
      listenable: Listenable.merge(listenables),
      builder: (context, _) {
        final activeIds = noteService?.notes.map((n) => n.id).toSet();
        final hasCompletedTasks = taskService.completedTasks.isNotEmpty;
        final hasCompletedAlarms = alarmService != null &&
            alarmService!
                .noteAlarms(activeNoteIds: activeIds, isEnabled: false)
                .isNotEmpty;

        return Scaffold(
          appBar: AppBar(
            title: const Text('Task Records'),
            actions: [
              if (hasCompletedTasks || hasCompletedAlarms)
                TextButton(
                  onPressed: () {
                    taskService.clearCompleted();
                    alarmService?.clearCompletedNoteAlarms(
                      activeNoteIds: activeIds,
                    );
                  },
                  child: const Text('Clear Done'),
                ),
            ],
          ),
          body: TaskRecordsView(
            taskService: taskService,
            alarmService: alarmService,
            noteService: noteService,
          ),
        );
      },
    );
  }
}

/// Reusable body view for displaying and managing To Do tasks, alarm-linked notes, and Completed items.
class TaskRecordsView extends StatefulWidget {
  const TaskRecordsView({
    super.key,
    required this.taskService,
    this.alarmService,
    this.noteService,
  });

  final TaskService taskService;
  final AlarmService? alarmService;
  final NoteService? noteService;

  @override
  State<TaskRecordsView> createState() => _TaskRecordsViewState();
}

class _TaskRecordsViewState extends State<TaskRecordsView> {
  final TextEditingController _taskController = TextEditingController();

  @override
  void dispose() {
    _taskController.dispose();
    super.dispose();
  }

  void _addTask() {
    final added = widget.taskService.addTask(_taskController.text);
    if (added != null) {
      _taskController.clear();
    }
  }

  Note? _findNoteById(String? noteId) {
    if (noteId == null || widget.noteService == null) return null;
    for (final note in widget.noteService!.notes) {
      if (note.id == noteId) return note;
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final listenables = <Listenable>[
      widget.taskService,
      ?widget.alarmService,
      ?widget.noteService,
    ];

    return ListenableBuilder(
      listenable: Listenable.merge(listenables),
      builder: (context, _) {
        final pendingTasks = widget.taskService.pendingTasks;
        final completedTasks = widget.taskService.completedTasks;

        final activeIds = widget.noteService?.notes.map((n) => n.id).toSet();
        final linkedAlarms = widget.alarmService == null
            ? const <NoteAlarm>[]
            : widget.alarmService!.noteAlarms(activeNoteIds: activeIds);

        final pendingNoteAlarms = linkedAlarms
            .where((alarm) => alarm.isEnabled)
            .map((alarm) => (alarm: alarm, note: _findNoteById(alarm.noteId)))
            .toList(growable: false);
        final completedNoteAlarms = linkedAlarms
            .where((alarm) => !alarm.isEnabled)
            .map((alarm) => (alarm: alarm, note: _findNoteById(alarm.noteId)))
            .toList(growable: false);

        final totalPending = pendingTasks.length + pendingNoteAlarms.length;
        final totalCompleted =
            completedTasks.length + completedNoteAlarms.length;

        return ListView(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
          children: [
            Row(
              children: [
                Expanded(
                  child: _StatCard(
                    label: 'To Be Done',
                    count: totalPending,
                    icon: Icons.pending_actions_outlined,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _StatCard(
                    label: 'Completed',
                    count: totalCompleted,
                    icon: Icons.task_alt_outlined,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            Card(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(14, 6, 8, 6),
                child: Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: _taskController,
                        textInputAction: TextInputAction.done,
                        onSubmitted: (_) => _addTask(),
                        decoration: const InputDecoration(
                          hintText: 'Add a task to be done...',
                          border: InputBorder.none,
                        ),
                      ),
                    ),
                    FilledButton.icon(
                      onPressed: _addTask,
                      icon: const Icon(Icons.add, size: 18),
                      label: const Text('Add'),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 20),
            if (totalPending == 0 && totalCompleted == 0)
              Padding(
                padding: const EdgeInsets.only(top: 48),
                child: Column(
                  children: [
                    Container(
                      width: 76,
                      height: 76,
                      decoration: BoxDecoration(
                        color:
                            colorScheme.primaryContainer.withValues(alpha: 0.6),
                        shape: BoxShape.circle,
                      ),
                      child: Icon(
                        Icons.checklist_outlined,
                        size: 36,
                        color: colorScheme.primary,
                      ),
                    ),
                    const SizedBox(height: 16),
                    Text(
                      'No task records yet',
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      'Add tasks above or set an alarm on a note to track it here.',
                      textAlign: TextAlign.center,
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              )
            else ...[
              _SectionHeader(
                title: 'To Be Done',
                count: totalPending,
              ),
              const SizedBox(height: 8),
              if (totalPending == 0)
                Padding(
                  padding: const EdgeInsets.only(bottom: 16),
                  child: Text(
                    'All tasks are completed.',
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: colorScheme.onSurfaceVariant,
                    ),
                  ),
                )
              else ...[
                ...pendingNoteAlarms.map(
                  (item) => Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: _NoteAlarmTaskCard(
                      alarm: item.alarm,
                      note: item.note,
                      onToggle: () => widget.alarmService!
                          .toggleAlarm(item.alarm.id, false),
                      onEditAlarm: () => showAlarmFormSheet(
                        context,
                        alarmService: widget.alarmService!,
                        notes: widget.noteService?.notes ?? const [],
                        existingAlarm: item.alarm,
                      ),
                      onDelete: () =>
                          widget.alarmService!.deleteAlarm(item.alarm.id),
                    ),
                  ),
                ),
                ...pendingTasks.map(
                  (task) => Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: _TaskCard(
                      task: task,
                      onToggle: () => widget.taskService.toggleTask(task.id),
                      onDelete: () => widget.taskService.deleteTask(task.id),
                    ),
                  ),
                ),
              ],
              const SizedBox(height: 12),
              _SectionHeader(
                title: 'Completed',
                count: totalCompleted,
              ),
              const SizedBox(height: 8),
              if (totalCompleted == 0)
                Text(
                  'No completed tasks yet.',
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: colorScheme.onSurfaceVariant,
                  ),
                )
              else ...[
                ...completedNoteAlarms.map(
                  (item) => Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: _NoteAlarmTaskCard(
                      alarm: item.alarm,
                      note: item.note,
                      onToggle: () => widget.alarmService!
                          .toggleAlarm(item.alarm.id, true),
                      onEditAlarm: () => showAlarmFormSheet(
                        context,
                        alarmService: widget.alarmService!,
                        notes: widget.noteService?.notes ?? const [],
                        existingAlarm: item.alarm,
                      ),
                      onDelete: () =>
                          widget.alarmService!.deleteAlarm(item.alarm.id),
                    ),
                  ),
                ),
                ...completedTasks.map(
                  (task) => Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: _TaskCard(
                      task: task,
                      onToggle: () => widget.taskService.toggleTask(task.id),
                      onDelete: () => widget.taskService.deleteTask(task.id),
                    ),
                  ),
                ),
              ],
            ],
          ],
        );
      },
    );
  }
}

class _StatCard extends StatelessWidget {
  const _StatCard({
    required this.label,
    required this.count,
    required this.icon,
  });

  final String label;
  final int count;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Row(
          children: [
            Icon(icon, color: colorScheme.primary),
            const SizedBox(width: 10),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '$count',
                  style: theme.textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
                Text(
                  label,
                  style: theme.textTheme.labelMedium?.copyWith(
                    color: colorScheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _SectionHeader extends StatelessWidget {
  const _SectionHeader({required this.title, required this.count});

  final String title;
  final int count;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Row(
      children: [
        Text(
          title,
          style: theme.textTheme.titleSmall?.copyWith(
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(width: 8),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
          decoration: BoxDecoration(
            color: colorScheme.primaryContainer,
            borderRadius: BorderRadius.circular(10),
          ),
          child: Text(
            '$count',
            style: theme.textTheme.labelSmall?.copyWith(
              fontWeight: FontWeight.w700,
              color: colorScheme.onPrimaryContainer,
            ),
          ),
        ),
      ],
    );
  }
}

class _NoteAlarmTaskCard extends StatelessWidget {
  const _NoteAlarmTaskCard({
    required this.alarm,
    required this.note,
    required this.onToggle,
    required this.onEditAlarm,
    required this.onDelete,
  });

  final NoteAlarm alarm;
  final Note? note;
  final VoidCallback onToggle;
  final VoidCallback onEditAlarm;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final isDone = !alarm.isEnabled;
    final noteTitle = (note != null && note!.title.isNotEmpty)
        ? note!.title
        : (alarm.noteTitle?.isNotEmpty == true ? alarm.noteTitle! : 'Untitled');
    final alarmMeta = isDone
        ? 'Note alarm off • ${alarm.label}'
        : 'Note alarm: ${formatTimestamp(alarm.scheduledAt)}';

    return Card(
      child: ListTile(
        leading: Checkbox(
          value: isDone,
          onChanged: (_) => onToggle(),
        ),
        title: Text(
          noteTitle,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: theme.textTheme.bodyLarge?.copyWith(
            fontWeight: FontWeight.w600,
            decoration: isDone ? TextDecoration.lineThrough : null,
            color:
                isDone ? colorScheme.onSurfaceVariant : colorScheme.onSurface,
          ),
        ),
        subtitle: Row(
          children: [
            Icon(
              isDone ? Icons.alarm_off_outlined : Icons.alarm_on,
              size: 13,
              color: isDone ? colorScheme.onSurfaceVariant : colorScheme.primary,
            ),
            const SizedBox(width: 4),
            Expanded(
              child: Text(
                alarmMeta,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.labelSmall?.copyWith(
                  color: isDone
                      ? colorScheme.onSurfaceVariant
                      : colorScheme.primary,
                ),
              ),
            ),
          ],
        ),
        trailing: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            IconButton(
              tooltip: 'Edit alarm',
              iconSize: 20,
              color: colorScheme.primary,
              icon: const Icon(Icons.edit_outlined),
              onPressed: onEditAlarm,
            ),
            IconButton(
              tooltip: 'Delete alarm',
              iconSize: 20,
              icon: const Icon(Icons.delete_outline),
              onPressed: onDelete,
            ),
          ],
        ),
        onTap: onToggle,
      ),
    );
  }
}

class _TaskCard extends StatelessWidget {
  const _TaskCard({
    required this.task,
    required this.onToggle,
    required this.onDelete,
  });

  final TaskRecord task;
  final VoidCallback onToggle;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final subtitle = task.isCompleted && task.completedAt != null
        ? 'Completed ${formatTimestamp(task.completedAt!)}'
        : 'Added ${formatTimestamp(task.createdAt)}';

    return Card(
      child: ListTile(
        leading: Checkbox(
          value: task.isCompleted,
          onChanged: (_) => onToggle(),
        ),
        title: Text(
          task.title,
          style: theme.textTheme.bodyLarge?.copyWith(
            decoration: task.isCompleted ? TextDecoration.lineThrough : null,
            color: task.isCompleted
                ? colorScheme.onSurfaceVariant
                : colorScheme.onSurface,
          ),
        ),
        subtitle: Text(
          subtitle,
          style: theme.textTheme.labelSmall?.copyWith(
            color: colorScheme.onSurfaceVariant,
          ),
        ),
        trailing: IconButton(
          tooltip: 'Delete task',
          icon: const Icon(Icons.delete_outline),
          onPressed: onDelete,
        ),
        onTap: onToggle,
      ),
    );
  }
}
