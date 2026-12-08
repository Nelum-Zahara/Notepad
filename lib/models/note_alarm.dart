/// Represents a scheduled alarm or reminder, optionally linked to a note.
class NoteAlarm {
  const NoteAlarm({
    required this.id,
    required this.label,
    required this.scheduledAt,
    this.isEnabled = true,
    this.noteId,
    this.noteTitle,
  });

  final String id;
  final String label;
  final DateTime scheduledAt;
  final bool isEnabled;
  final String? noteId;
  final String? noteTitle;

  NoteAlarm copyWith({
    String? label,
    DateTime? scheduledAt,
    bool? isEnabled,
    String? noteId,
    String? noteTitle,
    bool clearNote = false,
  }) {
    return NoteAlarm(
      id: id,
      label: label ?? this.label,
      scheduledAt: scheduledAt ?? this.scheduledAt,
      isEnabled: isEnabled ?? this.isEnabled,
      noteId: clearNote ? null : (noteId ?? this.noteId),
      noteTitle: clearNote ? null : (noteTitle ?? this.noteTitle),
    );
  }
}
