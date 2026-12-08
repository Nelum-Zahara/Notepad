import 'package:flutter/material.dart';

import '../models/note.dart';
import '../services/alarm_service.dart';
import '../services/note_service.dart';
import '../services/task_service.dart';
import '../utils/date_formatter.dart';
import '../widgets/profile_menu_sheet.dart';
import 'alarms_screen.dart';
import 'note_editor_screen.dart';

/// Displays the list or grid of saved notes and allows creating, editing, and deleting them.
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
      widget.noteService.updateNote(
        id: note.id,
        title: result.title,
        content: result.content,
      );
    }
  }

  Future<void> _promptAlarmForNewNote(Note savedNote) async {
    final wantsAlarm = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        icon: const Icon(Icons.alarm_add_outlined),
        title: const Text('Set an Alarm?'),
        content: const Text(
          'Do you want to set an alarm to get notified for this note?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('No'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Yes'),
          ),
        ],
      ),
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
    final messenger = ScaffoldMessenger.of(context);
    messenger.clearSnackBars();
    messenger.showSnackBar(
      SnackBar(
        content: const Text('Moved to Recently Deleted'),
        action: SnackBarAction(
          label: 'Undo',
          onPressed: () => widget.noteService.restoreNote(note.id),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return ListenableBuilder(
      listenable: widget.noteService,
      builder: (context, _) {
        final notes = widget.noteService.notes;

        return Scaffold(
          appBar: AppBar(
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
              IconButton(
                tooltip: 'Profile menu',
                icon: const Icon(Icons.account_circle_outlined),
                onPressed: () => showProfileMenuSheet(
                  context,
                  noteService: widget.noteService,
                  alarmService: widget.alarmService,
                  taskService: widget.taskService,
                ),
              ),
            ],
          ),
          body: notes.isEmpty
              ? const _EmptyNotesView()
              : _isGridView
                  ? GridView.builder(
                      padding: const EdgeInsets.fromLTRB(16, 8, 16, 96),
                      gridDelegate:
                          const SliverGridDelegateWithFixedCrossAxisCount(
                        crossAxisCount: 2,
                        crossAxisSpacing: 12,
                        mainAxisSpacing: 12,
                        childAspectRatio: 0.9,
                      ),
                      itemCount: notes.length,
                      itemBuilder: (context, index) => _NoteCard(
                        note: notes[index],
                        isGrid: true,
                        onTap: () => _openEditor(note: notes[index]),
                        onDelete: () => _deleteNote(notes[index]),
                      ),
                    )
                  : ListView.separated(
                      padding: const EdgeInsets.fromLTRB(16, 8, 16, 96),
                      itemCount: notes.length,
                      separatorBuilder: (context, index) =>
                          const SizedBox(height: 12),
                      itemBuilder: (context, index) => _NoteCard(
                        note: notes[index],
                        isGrid: false,
                        onTap: () => _openEditor(note: notes[index]),
                        onDelete: () => _deleteNote(notes[index]),
                      ),
                    ),
          floatingActionButton: FloatingActionButton.extended(
            onPressed: () => _openEditor(),
            icon: const Icon(Icons.add),
            label: const Text('New Note'),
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
    required this.isGrid,
    required this.onTap,
    required this.onDelete,
  });

  final Note note;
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

    return Card(
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 14, 10, 10),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                displayTitle,
                maxLines: isGrid ? 2 : 1,
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w600,
                  fontStyle: hasTitle ? FontStyle.normal : FontStyle.italic,
                  color: hasTitle
                      ? colorScheme.onSurface
                      : colorScheme.onSurfaceVariant,
                ),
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
                    iconSize: 20,
                    color: colorScheme.primary,
                    icon: const Icon(Icons.edit_outlined),
                    onPressed: onTap,
                  ),
                  IconButton(
                    tooltip: 'Delete note',
                    visualDensity: VisualDensity.compact,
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
