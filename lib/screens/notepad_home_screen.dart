import 'package:flutter/material.dart';

import '../models/note.dart';
import '../models/note_alarm.dart';
import '../services/alarm_service.dart';
import '../services/note_service.dart';
import '../services/task_service.dart';
import '../utils/date_formatter.dart';
import '../widgets/profile_menu_sheet.dart';
import 'alarms_screen.dart';
import 'note_editor_screen.dart';
import 'task_records_screen.dart';

/// Main shell displaying Notes, To Do, and Profile tabs via a bottom navigation footer.
class NotepadHomeScreen extends StatefulWidget {
  const NotepadHomeScreen({
    super.key,
    required this.noteService,
    required this.alarmService,
    required this.taskService,
  });

  final NoteService noteService;
  final AlarmService alarmService;
  final TaskService taskService;

  @override
  State<NotepadHomeScreen> createState() => _NotepadHomeScreenState();
}

class _NotepadHomeScreenState extends State<NotepadHomeScreen> {
  int _selectedTabIndex = 0;
  bool _isGridView = false;

  Future<void> _openEditor({Note? note}) async {
    final result = await Navigator.push<NoteDraft>(
      context,
      MaterialPageRoute(
        builder: (context) => NoteEditorScreen(
          note: note,
          alarmService: widget.alarmService,
          noteService: widget.noteService,
        ),
      ),
    );

    if (result == null) return;

    if (note == null) {
      if (!result.deleted) {
        final savedNote = widget.noteService.addNote(
          title: result.title,
          content: result.content,
        );
        if (savedNote != null && mounted) {
          await _promptAlarmForNewNote(savedNote);
        }
      }
    } else if (result.deleted) {
      _deleteNote(note);
    } else {
      final trimmedTitle = result.title.trim();
      final trimmedContent = result.content.trim();
      if (trimmedTitle.isEmpty && trimmedContent.isEmpty) {
        _deleteNote(note);
      } else {
        widget.noteService.updateNote(
          id: note.id,
          title: result.title,
          content: result.content,
        );
        widget.alarmService.syncNoteTitle(note.id, result.title);
      }
    }
  }

  Future<void> _promptAlarmForNewNote(Note savedNote) async {
    final wantsAlarm = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        final theme = Theme.of(dialogContext);
        final colorScheme = theme.colorScheme;
        final noteTitle =
            savedNote.title.isNotEmpty ? savedNote.title : 'Untitled';

        return AlertDialog(
          backgroundColor: theme.cardTheme.color ?? colorScheme.surface,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(22),
          ),
          icon: Container(
            width: 56,
            height: 56,
            decoration: BoxDecoration(
              color: colorScheme.primaryContainer,
              shape: BoxShape.circle,
            ),
            child: Icon(
              Icons.alarm_add_outlined,
              size: 28,
              color: colorScheme.onPrimaryContainer,
            ),
          ),
          title: const Text('Set an Alarm?'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 6,
                ),
                decoration: BoxDecoration(
                  color: colorScheme.surfaceContainerHighest
                      .withValues(alpha: 0.6),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Icons.note_outlined,
                      size: 14,
                      color: colorScheme.primary,
                    ),
                    const SizedBox(width: 6),
                    Flexible(
                      child: Text(
                        noteTitle,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.labelMedium?.copyWith(
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              Text(
                'Do you want to set an alarm to get notified for this note?',
                textAlign: TextAlign.center,
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: colorScheme.onSurfaceVariant,
                ),
              ),
            ],
          ),
          actionsAlignment: MainAxisAlignment.spaceBetween,
          actionsPadding: const EdgeInsets.fromLTRB(20, 0, 20, 18),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext, false),
              child: const Text('No'),
            ),
            FilledButton.icon(
              onPressed: () => Navigator.pop(dialogContext, true),
              icon: const Icon(Icons.alarm_on, size: 18),
              label: const Text('Yes'),
            ),
          ],
        );
      },
    );

    if (wantsAlarm == true && mounted) {
      await Navigator.push(
        context,
        MaterialPageRoute(
          builder: (context) => AlarmsScreen(
            alarmService: widget.alarmService,
            noteService: widget.noteService,
            initialNote: savedNote,
          ),
        ),
      );
    }
  }

  void _deleteNote(Note note) {
    widget.noteService.deleteNote(note.id);
    widget.alarmService.suspendAlarmsForNote(note.id);
    final messenger = ScaffoldMessenger.of(context);
    messenger.clearSnackBars();
    messenger.showSnackBar(
      SnackBar(
        content: const Text('Moved to Recently Deleted'),
        action: SnackBarAction(
          label: 'Undo',
          onPressed: () {
            widget.noteService.restoreNote(note.id);
            widget.alarmService.restoreAlarmsForNote(note.id);
          },
        ),
      ),
    );
  }

  AppBar _buildAppBar(BuildContext context, List<Note> notes) {
    final colorScheme = Theme.of(context).colorScheme;

    if (_selectedTabIndex == 1) {
      final activeIds = notes.map((n) => n.id).toSet();
      final hasCompleted = widget.taskService.completedTasks.isNotEmpty ||
          widget.alarmService
              .noteAlarms(activeNoteIds: activeIds, isEnabled: false)
              .isNotEmpty;
      return AppBar(
        title: const Text('To Do'),
        actions: [
          if (hasCompleted)
            TextButton(
              onPressed: () {
                widget.taskService.clearCompleted();
                widget.alarmService
                    .clearCompletedNoteAlarms(activeNoteIds: activeIds);
              },
              child: const Text('Clear Done'),
            ),
        ],
      );
    }

    if (_selectedTabIndex == 2) {
      return AppBar(
        title: const Text('Profile'),
      );
    }

    return AppBar(
      title: Row(
        children: [
          const Text('Notepad'),
          if (notes.isNotEmpty) ...[
            const SizedBox(width: 10),
            Container(
              padding: const EdgeInsets.symmetric(
                horizontal: 10,
                vertical: 3,
              ),
              decoration: BoxDecoration(
                color: colorScheme.primaryContainer,
                borderRadius: BorderRadius.circular(20),
              ),
              child: Text(
                '${notes.length}',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: colorScheme.onPrimaryContainer,
                ),
              ),
            ),
          ],
        ],
      ),
      actions: [
        if (notes.isNotEmpty)
          IconButton(
            tooltip: _isGridView ? 'List view' : 'Grid view',
            icon: Icon(
              _isGridView
                  ? Icons.view_agenda_outlined
                  : Icons.grid_view_outlined,
            ),
            onPressed: () {
              setState(() {
                _isGridView = !_isGridView;
              });
            },
          ),
      ],
    );
  }

  Widget _buildNotesBody(List<Note> notes) {
    if (notes.isEmpty) {
      return const _EmptyNotesView();
    }

    if (_isGridView) {
      return GridView.builder(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 96),
        gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: 2,
          crossAxisSpacing: 12,
          mainAxisSpacing: 12,
          childAspectRatio: 0.9,
        ),
        itemCount: notes.length,
        itemBuilder: (context, index) {
          final note = notes[index];
          return _NoteCard(
            note: note,
            linkedAlarm: widget.alarmService.alarmForNote(note.id),
            isGrid: true,
            onTap: () => _openEditor(note: note),
            onDelete: () => _deleteNote(note),
          );
        },
      );
    }

    return ListView.separated(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 96),
      itemCount: notes.length,
      separatorBuilder: (context, index) => const SizedBox(height: 12),
      itemBuilder: (context, index) {
        final note = notes[index];
        return _NoteCard(
          note: note,
          linkedAlarm: widget.alarmService.alarmForNote(note.id),
          isGrid: false,
          onTap: () => _openEditor(note: note),
          onDelete: () => _deleteNote(note),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: Listenable.merge([
        widget.noteService,
        widget.alarmService,
        widget.taskService,
      ]),
      builder: (context, _) {
        final notes = widget.noteService.notes;
        final activeIds = notes.map((n) => n.id).toSet();
        final pendingTasksCount = widget.taskService.pendingTasks.length +
            widget.alarmService
                .noteAlarms(activeNoteIds: activeIds, isEnabled: true)
                .length;
        final activeAlarmsCount = widget.alarmService.activeCount;

        return Scaffold(
          appBar: _buildAppBar(context, notes),
          body: IndexedStack(
            index: _selectedTabIndex,
            children: [
              _buildNotesBody(notes),
              TaskRecordsView(
                taskService: widget.taskService,
                alarmService: widget.alarmService,
                noteService: widget.noteService,
              ),
              ProfileMenuView(
                noteService: widget.noteService,
                alarmService: widget.alarmService,
                taskService: widget.taskService,
                onSelectNotesTab: () {
                  setState(() {
                    _selectedTabIndex = 0;
                  });
                },
                onSelectToDoTab: () {
                  setState(() {
                    _selectedTabIndex = 1;
                  });
                },
              ),
            ],
          ),
          floatingActionButton: _selectedTabIndex == 0
              ? FloatingActionButton.extended(
                  onPressed: () => _openEditor(),
                  icon: const Icon(Icons.add),
                  label: const Text('New Note'),
                )
              : null,
          bottomNavigationBar: NavigationBar(
            selectedIndex: _selectedTabIndex,
            onDestinationSelected: (index) {
              setState(() {
                _selectedTabIndex = index;
              });
            },
            destinations: [
              const NavigationDestination(
                icon: Icon(Icons.note_alt_outlined),
                selectedIcon: Icon(Icons.note_alt),
                label: 'Notes',
              ),
              NavigationDestination(
                icon: Badge.count(
                  count: pendingTasksCount,
                  isLabelVisible: pendingTasksCount > 0,
                  child: const Icon(Icons.checklist_outlined),
                ),
                selectedIcon: Badge.count(
                  count: pendingTasksCount,
                  isLabelVisible: pendingTasksCount > 0,
                  child: const Icon(Icons.checklist),
                ),
                label: 'To Do',
              ),
              NavigationDestination(
                icon: Badge.count(
                  count: activeAlarmsCount,
                  isLabelVisible: activeAlarmsCount > 0,
                  child: const Icon(Icons.person_outline),
                ),
                selectedIcon: Badge.count(
                  count: activeAlarmsCount,
                  isLabelVisible: activeAlarmsCount > 0,
                  child: const Icon(Icons.person),
                ),
                label: 'Profile',
              ),
            ],
          ),
        );
      },
    );
  }
}

class _EmptyNotesView extends StatelessWidget {
  const _EmptyNotesView();

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 80,
              height: 80,
              decoration: BoxDecoration(
                color: colorScheme.primaryContainer.withValues(alpha: 0.6),
                shape: BoxShape.circle,
              ),
              child: Icon(
                Icons.note_alt_outlined,
                size: 38,
                color: colorScheme.primary,
              ),
            ),
            const SizedBox(height: 20),
            Text(
              'No notes yet',
              style: theme.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              'Tap New Note below to jot down your thoughts.',
              textAlign: TextAlign.center,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: colorScheme.onSurfaceVariant,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _NoteCard extends StatelessWidget {
  const _NoteCard({
    required this.note,
    required this.linkedAlarm,
    required this.isGrid,
    required this.onTap,
    required this.onDelete,
  });

  final Note note;
  final NoteAlarm? linkedAlarm;
  final bool isGrid;
  final VoidCallback onTap;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final hasTitle = note.title.isNotEmpty;
    final displayTitle = hasTitle ? note.title : 'Untitled';
    final timestamp = formatTimestamp(note.updatedAt);
    final activeAlarm =
        linkedAlarm != null && linkedAlarm!.isEnabled ? linkedAlarm : null;

    final titleWidget = Text(
      displayTitle,
      maxLines: isGrid ? 2 : 1,
      overflow: TextOverflow.ellipsis,
      style: theme.textTheme.titleMedium?.copyWith(
        fontWeight: FontWeight.w600,
        fontStyle: hasTitle ? FontStyle.normal : FontStyle.italic,
        color: hasTitle ? colorScheme.onSurface : colorScheme.onSurfaceVariant,
      ),
    );

    final alarmBadge = activeAlarm == null
        ? null
        : Container(
            padding: const EdgeInsets.symmetric(
              horizontal: 8,
              vertical: 3,
            ),
            decoration: BoxDecoration(
              color: colorScheme.primaryContainer.withValues(alpha: 0.6),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  Icons.alarm_on,
                  size: 13,
                  color: colorScheme.onPrimaryContainer,
                ),
                const SizedBox(width: 4),
                Flexible(
                  child: Text(
                    formatTimestamp(activeAlarm.scheduledAt),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.labelSmall?.copyWith(
                      fontWeight: FontWeight.w600,
                      color: colorScheme.onPrimaryContainer,
                    ),
                  ),
                ),
              ],
            ),
          );

    return Card(
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 14, 10, 10),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (isGrid) ...[
                titleWidget,
                if (alarmBadge != null) ...[
                  const SizedBox(height: 6),
                  alarmBadge,
                ],
              ] else
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(child: titleWidget),
                    if (alarmBadge != null)
                      Padding(
                        padding: const EdgeInsets.only(left: 6),
                        child: alarmBadge,
                      ),
                  ],
                ),
              if (note.content.isNotEmpty) ...[
                const SizedBox(height: 6),
                if (isGrid)
                  Expanded(
                    child: Text(
                      note.content,
                      maxLines: 5,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: colorScheme.onSurfaceVariant,
                        height: 1.4,
                      ),
                    ),
                  )
                else
                  Text(
                    note.content,
                    maxLines: 3,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: colorScheme.onSurfaceVariant,
                      height: 1.4,
                    ),
                  ),
              ] else if (isGrid)
                const Spacer(),
              const SizedBox(height: 8),
              Row(
                children: [
                  Icon(
                    Icons.schedule,
                    size: 14,
                    color: colorScheme.onSurfaceVariant,
                  ),
                  const SizedBox(width: 4),
                  Expanded(
                    child: Text(
                      timestamp,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.labelSmall?.copyWith(
                        color: colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ),
                  IconButton(
                    tooltip: 'Edit note',
                    visualDensity: VisualDensity.compact,
                    padding: const EdgeInsets.all(4),
                    constraints: const BoxConstraints(
                      minWidth: 32,
                      minHeight: 32,
                    ),
                    iconSize: 20,
                    color: colorScheme.primary,
                    icon: const Icon(Icons.edit_outlined),
                    onPressed: onTap,
                  ),
                  IconButton(
                    tooltip: 'Delete note',
                    visualDensity: VisualDensity.compact,
                    padding: const EdgeInsets.all(4),
                    constraints: const BoxConstraints(
                      minWidth: 32,
                      minHeight: 32,
                    ),
                    iconSize: 22,
                    color: colorScheme.error,
                    icon: const Icon(Icons.delete_outline),
                    onPressed: onDelete,
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
