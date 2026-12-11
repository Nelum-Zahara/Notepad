import 'package:flutter/material.dart';

import '../models/note.dart';
import '../services/alarm_service.dart';
import '../services/note_service.dart';
import '../utils/date_formatter.dart';

/// Displays deleted notes and lets the user restore or permanently remove them.
class RecentlyDeletedScreen extends StatelessWidget {
  const RecentlyDeletedScreen({
    super.key,
    required this.noteService,
    this.alarmService,
  });

  final NoteService noteService;
  final AlarmService? alarmService;

  Future<void> _confirmEmptyTrash(BuildContext context) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Empty Recently Deleted?'),
        content: const Text(
          'All notes in Recently Deleted will be permanently removed.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Empty'),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      final deletedIds =
          noteService.deletedNotes.map((note) => note.id).toList();
      noteService.emptyTrash();
      alarmService?.removeAlarmsForNotes(deletedIds);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return ListenableBuilder(
      listenable: noteService,
      builder: (context, _) {
        final deletedNotes = noteService.deletedNotes;

        return Scaffold(
          appBar: AppBar(
            title: const Text('Recently Deleted'),
            actions: [
              if (deletedNotes.isNotEmpty)
                TextButton(
                  onPressed: () => _confirmEmptyTrash(context),
                  child: const Text('Empty'),
                ),
            ],
          ),
          body: deletedNotes.isEmpty
              ? Center(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 32),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Container(
                          width: 80,
                          height: 80,
                          decoration: BoxDecoration(
                            color: colorScheme.primaryContainer
                                .withValues(alpha: 0.6),
                            shape: BoxShape.circle,
                          ),
                          child: Icon(
                            Icons.delete_sweep_outlined,
                            size: 38,
                            color: colorScheme.primary,
                          ),
                        ),
                        const SizedBox(height: 20),
                        Text(
                          'Trash is empty',
                          style: theme.textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          'Deleted notes appear here so you can restore them anytime.',
                          textAlign: TextAlign.center,
                          style: theme.textTheme.bodyMedium?.copyWith(
                            color: colorScheme.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                  ),
                )
              : Column(
                  children: [
                    Padding(
                      padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
                      child: Container(
                        width: double.infinity,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 10,
                        ),
                        decoration: BoxDecoration(
                          color: colorScheme.surfaceContainerHighest
                              .withValues(alpha: 0.5),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Text(
                          'Restore a note to move it back to Notepad, or delete it permanently.',
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: colorScheme.onSurfaceVariant,
                          ),
                        ),
                      ),
                    ),
                    Expanded(
                      child: ListView.separated(
                        padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
                        itemCount: deletedNotes.length,
                        separatorBuilder: (context, index) =>
                            const SizedBox(height: 12),
                        itemBuilder: (context, index) => _DeletedNoteCard(
                          note: deletedNotes[index],
                          onRestore: () {
                            final noteId = deletedNotes[index].id;
                            noteService.restoreNote(noteId);
                            alarmService?.restoreAlarmsForNote(noteId);
                          },
                          onDeleteForever: () {
                            final noteId = deletedNotes[index].id;
                            noteService.permanentlyDeleteNote(noteId);
                            alarmService?.removeAlarmsForNote(noteId);
                          },
                        ),
                      ),
                    ),
                  ],
                ),
        );
      },
    );
  }
}

class _DeletedNoteCard extends StatelessWidget {
  const _DeletedNoteCard({
    required this.note,
    required this.onRestore,
    required this.onDeleteForever,
  });

  final Note note;
  final VoidCallback onRestore;
  final VoidCallback onDeleteForever;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final hasTitle = note.title.isNotEmpty;
    final displayTitle = hasTitle ? note.title : 'Untitled';

    return Card(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 14, 12, 8),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              displayTitle,
              maxLines: 1,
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
              Text(
                note.content,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: colorScheme.onSurfaceVariant,
                ),
              ),
            ],
            const SizedBox(height: 10),
            Row(
              children: [
                if (note.deletedAt != null)
                  Expanded(
                    child: Text(
                      'Deleted ${formatTimestamp(note.deletedAt!)}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.labelSmall?.copyWith(
                        color: colorScheme.onSurfaceVariant,
                      ),
                    ),
                  )
                else
                  const Spacer(),
                TextButton.icon(
                  onPressed: onRestore,
                  icon: const Icon(Icons.restore, size: 18),
                  label: const Text('Restore'),
                ),
                IconButton(
                  tooltip: 'Delete forever',
                  icon: const Icon(Icons.delete_forever_outlined),
                  color: colorScheme.error,
                  onPressed: onDeleteForever,
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
