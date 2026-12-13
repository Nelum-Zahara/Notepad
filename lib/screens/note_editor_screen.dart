import 'package:flutter/material.dart';

import '../models/note.dart';
import '../models/note_alarm.dart';
import '../services/alarm_service.dart';
import '../services/note_service.dart';
import '../utils/date_formatter.dart';
import 'alarms_screen.dart';

/// Holds the result returned from [NoteEditorScreen].
typedef NoteDraft = ({String title, String content, bool deleted});

/// Screen for creating a new note or editing an existing [Note].
class NoteEditorScreen extends StatefulWidget {
  const NoteEditorScreen({
    super.key,
    this.note,
    this.alarmService,
    this.noteService,
  });

  final Note? note;
  final AlarmService? alarmService;
  final NoteService? noteService;

  @override
  State<NoteEditorScreen> createState() => _NoteEditorScreenState();
}

class _NoteEditorScreenState extends State<NoteEditorScreen> {
  late final TextEditingController _titleController;
  late final TextEditingController _contentController;

  @override
  void initState() {
    super.initState();
    _titleController = TextEditingController(text: widget.note?.title ?? '');
    _contentController =
        TextEditingController(text: widget.note?.content ?? '');
  }

  @override
  void dispose() {
    _titleController.dispose();
    _contentController.dispose();
    super.dispose();
  }

  void _saveNote() {
    Navigator.pop<NoteDraft>(
      context,
      (
        title: _titleController.text,
        content: _contentController.text,
        deleted: false,
      ),
    );
  }

  void _deleteNote() {
    Navigator.pop<NoteDraft>(
      context,
      (
        title: _titleController.text,
        content: _contentController.text,
        deleted: true,
      ),
    );
  }

  Future<void> _openAlarmEditor(Note existingNote, NoteAlarm? linkedAlarm) {
    final alarmService = widget.alarmService;
    if (alarmService == null) return Future.value();

    final availableNotes = widget.noteService?.notes ?? [existingNote];
    final draftNote = existingNote.copyWith(title: _titleController.text.trim());

    return showAlarmFormSheet(
      context,
      alarmService: alarmService,
      notes: availableNotes,
      initialNote: linkedAlarm == null ? draftNote : null,
      existingAlarm: linkedAlarm,
    );
  }

  int _countWords(String text) {
    final trimmed = text.trim();
    if (trimmed.isEmpty) return 0;
    return trimmed.split(RegExp(r'\s+')).length;
  }

  @override
  Widget build(BuildContext context) {
    final existingNote = widget.note;
    final alarmService = widget.alarmService;

    if (existingNote != null && alarmService != null) {
      return ListenableBuilder(
        listenable: alarmService,
        builder: (context, _) {
          final linkedAlarm = alarmService.alarmForNote(existingNote.id);
          return _buildScaffold(
            context,
            existingNote: existingNote,
            linkedAlarm: linkedAlarm,
            canManageAlarm: true,
          );
        },
      );
    }

    return _buildScaffold(
      context,
      existingNote: existingNote,
      linkedAlarm: null,
      canManageAlarm: false,
    );
  }

  Widget _buildScaffold(
    BuildContext context, {
    required Note? existingNote,
    required NoteAlarm? linkedAlarm,
    required bool canManageAlarm,
  }) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Scaffold(
      appBar: AppBar(
        title: Text(existingNote == null ? 'New Note' : 'Edit Note'),
        actions: [
          if (canManageAlarm && existingNote != null)
            IconButton(
              tooltip: linkedAlarm != null ? 'Edit alarm' : 'Set alarm',
              icon: Icon(
                linkedAlarm != null
                    ? Icons.alarm_on
                    : Icons.alarm_add_outlined,
                color: linkedAlarm != null ? colorScheme.primary : null,
              ),
              onPressed: () => _openAlarmEditor(existingNote, linkedAlarm),
            ),
          if (existingNote != null)
            Padding(
              padding: const EdgeInsets.only(right: 8),
              child: IconButton(
                tooltip: 'Delete note',
                icon: Icon(Icons.delete_outline, color: colorScheme.error),
                onPressed: _deleteNote,
              ),
            ),
        ],
      ),
      body: LayoutBuilder(
        builder: (context, constraints) {
          final isKeyboardOpen = MediaQuery.viewInsetsOf(context).bottom > 0;
          final bottomPadding = isKeyboardOpen ? 16.0 : 88.0;
          final isCompactHeight = constraints.maxHeight < 260;

          final headerCard = Card(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 14, 16, 12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  TextField(
                    controller: _titleController,
                    autofocus: existingNote == null,
                    textInputAction: TextInputAction.next,
                    style: theme.textTheme.titleLarge?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                    decoration: InputDecoration(
                      hintText: 'Title',
                      hintStyle: theme.textTheme.titleLarge?.copyWith(
                        fontWeight: FontWeight.w700,
                        color: colorScheme.onSurfaceVariant
                            .withValues(alpha: 0.55),
                      ),
                      prefixIcon: Icon(
                        Icons.edit_note_rounded,
                        color: colorScheme.primary,
                      ),
                      prefixIconConstraints: const BoxConstraints(
                        minWidth: 36,
                        minHeight: 32,
                      ),
                      border: InputBorder.none,
                      isDense: true,
                      contentPadding: const EdgeInsets.symmetric(vertical: 4),
                    ),
                  ),
                  const SizedBox(height: 10),
                  ValueListenableBuilder<TextEditingValue>(
                    valueListenable: _contentController,
                    builder: (context, value, _) {
                      final charCount = value.text.length;
                      final wordCount = _countWords(value.text);
                      return Wrap(
                        spacing: 8,
                        runSpacing: 6,
                        children: [
                          if (existingNote != null)
                            _MetaChip(
                              icon: Icons.schedule,
                              label:
                                  'Edited ${formatTimestamp(existingNote.updatedAt)}',
                            )
                          else
                            const _MetaChip(
                              icon: Icons.auto_awesome_outlined,
                              label: 'Draft',
                            ),
                          _MetaChip(
                            icon: Icons.short_text,
                            label:
                                '$wordCount ${wordCount == 1 ? 'word' : 'words'}',
                          ),
                          _MetaChip(
                            icon: Icons.text_fields,
                            label:
                                '$charCount ${charCount == 1 ? 'char' : 'chars'}',
                          ),
                          if (canManageAlarm && existingNote != null)
                            _MetaChip(
                              icon: linkedAlarm != null
                                  ? Icons.alarm_on
                                  : Icons.alarm_add_outlined,
                              label: linkedAlarm == null
                                  ? 'Set alarm'
                                  : linkedAlarm.isEnabled
                                      ? 'Alarm: ${formatTimestamp(linkedAlarm.scheduledAt)}'
                                      : 'Alarm: Off',
                              onTap: () =>
                                  _openAlarmEditor(existingNote, linkedAlarm),
                            ),
                        ],
                      );
                    },
                  ),
                ],
              ),
            ),
          );

          Widget buildContentCard({required bool expands}) {
            return Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: TextField(
                  controller: _contentController,
                  minLines: expands ? null : 4,
                  maxLines: null,
                  expands: expands,
                  textAlignVertical: TextAlignVertical.top,
                  style: theme.textTheme.bodyLarge?.copyWith(
                    height: 1.6,
                  ),
                  decoration: InputDecoration(
                    hintText: 'Write your note here...',
                    hintStyle: theme.textTheme.bodyLarge?.copyWith(
                      color:
                          colorScheme.onSurfaceVariant.withValues(alpha: 0.55),
                    ),
                    border: InputBorder.none,
                    contentPadding: EdgeInsets.zero,
                  ),
                ),
              ),
            );
          }

          if (isCompactHeight) {
            return ListView(
              padding: EdgeInsets.fromLTRB(16, 8, 16, bottomPadding),
              children: [
                headerCard,
                const SizedBox(height: 12),
                buildContentCard(expands: false),
              ],
            );
          }

          return Padding(
            padding: EdgeInsets.fromLTRB(16, 8, 16, bottomPadding),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                headerCard,
                const SizedBox(height: 12),
                Expanded(child: buildContentCard(expands: true)),
              ],
            ),
          );
        },
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _saveNote,
        icon: const Icon(Icons.check),
        label: const Text('Save'),
      ),
    );
  }
}

class _MetaChip extends StatelessWidget {
  const _MetaChip({
    required this.icon,
    required this.label,
    this.onTap,
  });

  final IconData icon;
  final String label;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Material(
      color: colorScheme.primaryContainer.withValues(alpha: 0.45),
      borderRadius: BorderRadius.circular(20),
      child: InkWell(
        borderRadius: BorderRadius.circular(20),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                icon,
                size: 13,
                color: colorScheme.onPrimaryContainer,
              ),
              const SizedBox(width: 5),
              Text(
                label,
                style: theme.textTheme.labelSmall?.copyWith(
                  fontWeight: FontWeight.w600,
                  color: colorScheme.onPrimaryContainer,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
