import 'package:flutter/material.dart';

import '../screens/alarms_screen.dart';
import '../screens/recently_deleted_screen.dart';
import '../screens/task_records_screen.dart';
import '../services/alarm_service.dart';
import '../services/note_service.dart';
import '../services/task_service.dart';

/// Shows the profile menu bottom sheet with Recently Deleted, Alarm System, and Task Records.
Future<void> showProfileMenuSheet(
  BuildContext context, {
  required NoteService noteService,
  required AlarmService alarmService,
  required TaskService taskService,
}) {
  return showModalBottomSheet<void>(
    context: context,
    showDragHandle: true,
    isScrollControlled: true,
    builder: (sheetContext) => _ProfileMenuContent(
      parentContext: context,
      noteService: noteService,
      alarmService: alarmService,
      taskService: taskService,
    ),
  );
}

class _ProfileMenuContent extends StatelessWidget {
  const _ProfileMenuContent({
    required this.parentContext,
    required this.noteService,
    required this.alarmService,
    required this.taskService,
  });

  final BuildContext parentContext;
  final NoteService noteService;
  final AlarmService alarmService;
  final TaskService taskService;

  void _openScreen(BuildContext sheetContext, Widget screen) {
    Navigator.pop(sheetContext);
    Navigator.push(
      parentContext,
      MaterialPageRoute(builder: (context) => screen),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return ListenableBuilder(
      listenable: Listenable.merge([noteService, alarmService, taskService]),
      builder: (context, _) {
        final notesCount = noteService.notes.length;
        final deletedCount = noteService.deletedNotes.length;
        final activeAlarmsCount = alarmService.activeCount;
        final pendingTasksCount = taskService.pendingTasks.length;

        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                ListTile(
                  contentPadding: const EdgeInsets.symmetric(horizontal: 8),
                  leading: CircleAvatar(
                    radius: 24,
                    backgroundColor: colorScheme.primaryContainer,
                    child: Icon(
                      Icons.person_outline,
                      color: colorScheme.onPrimaryContainer,
                    ),
                  ),
                  title: Text(
                    'Notepad Profile',
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  subtitle: Text(
                    '$notesCount ${notesCount == 1 ? 'note' : 'notes'} • '
                    '$deletedCount trash • '
                    '$activeAlarmsCount alarms • '
                    '$pendingTasksCount to-do',
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: colorScheme.onSurfaceVariant,
                    ),
                  ),
                ),
                const SizedBox(height: 8),
                const Divider(),
                const SizedBox(height: 8),
                _ProfileMenuTile(
                  icon: Icons.delete_sweep_outlined,
                  title: 'Recently Deleted',
                  subtitle: 'Restore or permanently remove deleted notes',
                  badgeCount: deletedCount,
                  onTap: () => _openScreen(
                    context,
                    RecentlyDeletedScreen(noteService: noteService),
                  ),
                ),
                const SizedBox(height: 6),
                _ProfileMenuTile(
                  icon: Icons.alarm_outlined,
                  title: 'Alarm System',
                  subtitle: 'Schedule reminders and manage note alarms',
                  badgeCount: activeAlarmsCount,
                  onTap: () => _openScreen(
                    context,
                    AlarmsScreen(
                      alarmService: alarmService,
                      noteService: noteService,
                    ),
                  ),
                ),
                const SizedBox(height: 6),
                _ProfileMenuTile(
                  icon: Icons.checklist_outlined,
                  title: 'Task Records',
                  subtitle: 'Track completed tasks and tasks to be done',
                  badgeCount: pendingTasksCount,
                  onTap: () => _openScreen(
                    context,
                    TaskRecordsScreen(taskService: taskService),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _ProfileMenuTile extends StatelessWidget {
  const _ProfileMenuTile({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.badgeCount,
    required this.onTap,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final int badgeCount;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Card(
      child: ListTile(
        leading: Icon(icon, color: colorScheme.primary),
        title: Text(
          title,
          style: theme.textTheme.titleSmall?.copyWith(
            fontWeight: FontWeight.w600,
          ),
        ),
        subtitle: Text(
          subtitle,
          style: theme.textTheme.bodySmall?.copyWith(
            color: colorScheme.onSurfaceVariant,
          ),
        ),
        trailing: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (badgeCount > 0)
              Container(
                margin: const EdgeInsets.only(right: 6),
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                decoration: BoxDecoration(
                  color: colorScheme.primaryContainer,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  '$badgeCount',
                  style: theme.textTheme.labelSmall?.copyWith(
                    fontWeight: FontWeight.w700,
                    color: colorScheme.onPrimaryContainer,
                  ),
                ),
              ),
            Icon(
              Icons.chevron_right,
              color: colorScheme.onSurfaceVariant,
            ),
          ],
        ),
        onTap: onTap,
      ),
    );
  }
}
