import 'package:flutter/material.dart';

import '../screens/alarms_screen.dart';
import '../screens/recently_deleted_screen.dart';
import '../services/alarm_service.dart';
import '../services/note_service.dart';
import '../services/task_service.dart';

/// Profile tab view showing workspace summary, Recently Deleted, Alarm System, and To Do shortcut.
class ProfileMenuView extends StatelessWidget {
  const ProfileMenuView({
    super.key,
    required this.noteService,
    required this.alarmService,
    required this.taskService,
    required this.onSelectNotesTab,
    required this.onSelectToDoTab,
  });

  final NoteService noteService;
  final AlarmService alarmService;
  final TaskService taskService;
  final VoidCallback onSelectNotesTab;
  final VoidCallback onSelectToDoTab;

  void _openScreen(BuildContext context, Widget screen) {
    Navigator.push(
      context,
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
        final activeIds = noteService.notes.map((n) => n.id).toSet();
        final deletedCount = noteService.deletedNotes.length;
        final activeAlarmsCount = alarmService.activeCount;
        final pendingTasksCount = taskService.pendingTasks.length +
            alarmService
                .noteAlarms(activeNoteIds: activeIds, isEnabled: true)
                .length;
        final completedTasksCount = taskService.completedTasks.length +
            alarmService
                .noteAlarms(activeNoteIds: activeIds, isEnabled: false)
                .length;

        return ListView(
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
          children: [
            Card(
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 6),
                child: ListTile(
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
                    '$pendingTasksCount to-do • '
                    '$activeAlarmsCount alarms',
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: colorScheme.onSurfaceVariant,
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: _OverviewChipCard(
                    icon: Icons.note_alt_outlined,
                    label: 'Saved Notes',
                    count: notesCount,
                    onTap: onSelectNotesTab,
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: _OverviewChipCard(
                    icon: Icons.pending_actions_outlined,
                    label: 'Pending',
                    count: pendingTasksCount,
                    onTap: onSelectToDoTab,
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: _OverviewChipCard(
                    icon: Icons.task_alt_outlined,
                    label: 'Done',
                    count: completedTasksCount,
                    onTap: onSelectToDoTab,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            _ProfileMenuTile(
              icon: Icons.delete_sweep_outlined,
              title: 'Recently Deleted',
              subtitle: 'Restore or permanently remove deleted notes',
              badgeCount: deletedCount,
              onTap: () => _openScreen(
                context,
                RecentlyDeletedScreen(
                  noteService: noteService,
                  alarmService: alarmService,
                ),
              ),
            ),
            const SizedBox(height: 8),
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
            const SizedBox(height: 8),
            _ProfileMenuTile(
              icon: Icons.checklist_outlined,
              title: 'Task Records',
              subtitle: 'View and manage To Do and Completed tasks',
              badgeCount: pendingTasksCount,
              onTap: onSelectToDoTab,
            ),
          ],
        );
      },
    );
  }
}

class _OverviewChipCard extends StatelessWidget {
  const _OverviewChipCard({
    required this.icon,
    required this.label,
    required this.count,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final int count;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Card(
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 8),
          child: Column(
            children: [
              Icon(icon, size: 20, color: colorScheme.primary),
              const SizedBox(height: 4),
              Text(
                '$count',
                style: theme.textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
              Text(
                label,
                style: theme.textTheme.labelSmall?.copyWith(
                  color: colorScheme.onSurfaceVariant,
                ),
              ),
            ],
          ),
        ),
      ),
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
