import 'package:flutter/material.dart';

import '../models/note.dart';
import '../models/note_alarm.dart';
import '../services/alarm_service.dart';
import '../services/note_service.dart';
import '../utils/date_formatter.dart';

/// Opens the bottom sheet to create or edit an alarm.
Future<void> showAlarmFormSheet(
  BuildContext context, {
  required AlarmService alarmService,
  required List<Note> notes,
  Note? initialNote,
  NoteAlarm? existingAlarm,
}) {
  final theme = Theme.of(context);
  final surfaceColor = theme.cardTheme.color ?? theme.colorScheme.surface;

  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    showDragHandle: false,
    backgroundColor: surfaceColor,
    constraints: const BoxConstraints(maxWidth: 460),
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    builder: (context) => _AlarmFormSheet(
      alarmService: alarmService,
      notes: notes,
      initialNote: initialNote,
      existingAlarm: existingAlarm,
    ),
  );
}

/// Displays and manages scheduled note alarms and reminders.
class AlarmsScreen extends StatefulWidget {
  const AlarmsScreen({
    super.key,
    required this.alarmService,
    required this.noteService,
    this.initialNote,
  });

  final AlarmService alarmService;
  final NoteService noteService;
  final Note? initialNote;

  @override
  State<AlarmsScreen> createState() => _AlarmsScreenState();
}

class _AlarmsScreenState extends State<AlarmsScreen> {
  @override
  void initState() {
    super.initState();
    if (widget.initialNote != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) {
          _openAlarmSheet(initialNote: widget.initialNote);
        }
      });
    }
  }

  Future<void> _openAlarmSheet({
    Note? initialNote,
    NoteAlarm? existingAlarm,
  }) async {
    await showAlarmFormSheet(
      context,
      alarmService: widget.alarmService,
      notes: widget.noteService.notes,
      initialNote: initialNote,
      existingAlarm: existingAlarm,
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return ListenableBuilder(
      listenable: widget.alarmService,
      builder: (context, _) {
        final alarms = widget.alarmService.visibleAlarms;

        return Scaffold(
          appBar: AppBar(
            title: const Text('Alarm System'),
          ),
          body: alarms.isEmpty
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
                            Icons.alarm_outlined,
                            size: 38,
                            color: colorScheme.primary,
                          ),
                        ),
                        const SizedBox(height: 20),
                        Text(
                          'No alarms set',
                          style: theme.textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          'Tap Add Alarm below to schedule a reminder for your notes.',
                          textAlign: TextAlign.center,
                          style: theme.textTheme.bodyMedium?.copyWith(
                            color: colorScheme.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                  ),
                )
              : ListView.separated(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 96),
                  itemCount: alarms.length,
                  separatorBuilder: (context, index) =>
                      const SizedBox(height: 12),
                  itemBuilder: (context, index) => _AlarmCard(
                    alarm: alarms[index],
                    onToggle: (value) =>
                        widget.alarmService.toggleAlarm(alarms[index].id, value),
                    onEdit: () => _openAlarmSheet(existingAlarm: alarms[index]),
                    onTestRing: () =>
                        widget.alarmService.triggerAlarmNow(alarms[index].id),
                    onDelete: () =>
                        widget.alarmService.deleteAlarm(alarms[index].id),
                  ),
                ),
          floatingActionButton: FloatingActionButton.extended(
            onPressed: () => _openAlarmSheet(),
            icon: const Icon(Icons.alarm_add_outlined),
            label: const Text('Add Alarm'),
          ),
        );
      },
    );
  }
}

class _AlarmCard extends StatelessWidget {
  const _AlarmCard({
    required this.alarm,
    required this.onToggle,
    required this.onEdit,
    required this.onTestRing,
    required this.onDelete,
  });

  final NoteAlarm alarm;
  final ValueChanged<bool> onToggle;
  final VoidCallback onEdit;
  final VoidCallback onTestRing;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final textColor =
        alarm.isEnabled ? colorScheme.onSurface : colorScheme.onSurfaceVariant;

    return Card(
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: onEdit,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 14, 12, 12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          formatClockTime(alarm.scheduledAt),
                          style: theme.textTheme.headlineMedium?.copyWith(
                            fontWeight: FontWeight.w700,
                            color: textColor,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          '${formatDayLabel(alarm.scheduledAt)} • ${alarm.label}',
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.bodyMedium?.copyWith(
                            color: colorScheme.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Switch(
                    value: alarm.isEnabled,
                    onChanged: onToggle,
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  if (alarm.noteTitle != null && alarm.noteTitle!.isNotEmpty)
                    Expanded(
                      child: Align(
                        alignment: Alignment.centerLeft,
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: colorScheme.primaryContainer
                                .withValues(alpha: 0.55),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                Icons.note_outlined,
                                size: 14,
                                color: colorScheme.onPrimaryContainer,
                              ),
                              const SizedBox(width: 4),
                              Flexible(
                                child: Text(
                                  alarm.noteTitle!,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: theme.textTheme.labelSmall?.copyWith(
                                    color: colorScheme.onPrimaryContainer,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    )
                  else
                    const Spacer(),
                  IconButton(
                    tooltip: 'Edit alarm',
                    iconSize: 20,
                    color: colorScheme.primary,
                    icon: const Icon(Icons.edit_outlined),
                    onPressed: onEdit,
                  ),
                  IconButton(
                    tooltip: 'Ring now',
                    iconSize: 20,
                    icon: const Icon(Icons.notifications_active_outlined),
                    onPressed: onTestRing,
                  ),
                  IconButton(
                    tooltip: 'Delete alarm',
                    iconSize: 20,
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

class _AlarmFormSheet extends StatefulWidget {
  const _AlarmFormSheet({
    required this.alarmService,
    required this.notes,
    this.initialNote,
    this.existingAlarm,
  });

  final AlarmService alarmService;
  final List<Note> notes;
  final Note? initialNote;
  final NoteAlarm? existingAlarm;

  @override
  State<_AlarmFormSheet> createState() => _AlarmFormSheetState();
}

class _AlarmFormSheetState extends State<_AlarmFormSheet> {
  static const List<({String label, Duration offset})> _quickPresets = [
    (label: 'In 10 sec', offset: Duration(seconds: 10)),
    (label: 'In 1 min', offset: Duration(minutes: 1)),
    (label: 'In 5 min', offset: Duration(minutes: 5)),
    (label: 'In 15 min', offset: Duration(minutes: 15)),
    (label: 'In 1 hr', offset: Duration(hours: 1)),
  ];

  late final TextEditingController _labelController;
  late DateTime _scheduledAt;
  String? _selectedNoteId;
  Duration? _selectedPresetOffset;

  @override
  void initState() {
    super.initState();
    final existing = widget.existingAlarm;
    final initial = widget.initialNote;

    _labelController = TextEditingController(
      text: existing?.label ??
          (initial != null && initial.title.isNotEmpty ? initial.title : ''),
    );
    _scheduledAt =
        existing?.scheduledAt ?? DateTime.now().add(const Duration(minutes: 5));
    _selectedPresetOffset =
        existing == null ? const Duration(minutes: 5) : null;

    final candidateNoteId = existing?.noteId ?? initial?.id;
    _selectedNoteId =
        widget.notes.any((note) => note.id == candidateNoteId)
            ? candidateNoteId
            : null;
  }

  @override
  void dispose() {
    _labelController.dispose();
    super.dispose();
  }

  void _applyPreset(Duration offset) {
    setState(() {
      _scheduledAt = DateTime.now().add(offset);
      _selectedPresetOffset = offset;
    });
  }

  Future<void> _pickDate() async {
    final now = DateTime.now();
    final firstDate = DateTime(now.year, now.month, now.day);
    final lastDate = firstDate.add(const Duration(days: 365));
    var initialDate =
        DateTime(_scheduledAt.year, _scheduledAt.month, _scheduledAt.day);
    if (initialDate.isBefore(firstDate)) {
      initialDate = firstDate;
    } else if (initialDate.isAfter(lastDate)) {
      initialDate = lastDate;
    }

    final picked = await showDatePicker(
      context: context,
      initialDate: initialDate,
      firstDate: firstDate,
      lastDate: lastDate,
    );
    if (picked == null) return;

    var candidate = DateTime(
      picked.year,
      picked.month,
      picked.day,
      _scheduledAt.hour,
      _scheduledAt.minute,
    );
    final current = DateTime.now();
    if (!candidate.isAfter(current)) {
      if (picked.year == current.year &&
          picked.month == current.month &&
          picked.day == current.day) {
        candidate = current.add(const Duration(minutes: 5));
      } else {
        while (!candidate.isAfter(current)) {
          candidate = candidate.add(const Duration(days: 1));
        }
      }
    }

    setState(() {
      _scheduledAt = candidate;
      _selectedPresetOffset = null;
    });
  }

  Future<void> _pickTime() async {
    final picked = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(_scheduledAt),
    );
    if (picked == null) return;

    final current = DateTime.now();
    var candidate = DateTime(
      _scheduledAt.year,
      _scheduledAt.month,
      _scheduledAt.day,
      picked.hour,
      picked.minute,
    );
    while (!candidate.isAfter(current)) {
      candidate = candidate.add(const Duration(days: 1));
    }

    setState(() {
      _scheduledAt = candidate;
      _selectedPresetOffset = null;
    });
  }

  void _saveAlarm() {
    Note? linkedNote;
    if (_selectedNoteId != null) {
      for (final note in widget.notes) {
        if (note.id == _selectedNoteId) {
          linkedNote = note;
          break;
        }
      }
    }

    final linkedTitle = linkedNote == null
        ? null
        : (linkedNote.title.isNotEmpty ? linkedNote.title : 'Untitled');

    final existing = widget.existingAlarm;
    if (existing == null) {
      widget.alarmService.addAlarm(
        label: _labelController.text,
        scheduledAt: _scheduledAt,
        noteId: linkedNote?.id,
        noteTitle: linkedTitle,
      );
    } else {
      widget.alarmService.updateAlarm(
        id: existing.id,
        label: _labelController.text,
        scheduledAt: _scheduledAt,
        noteId: linkedNote?.id,
        noteTitle: linkedTitle,
      );
    }
    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;
    final isEditing = widget.existingAlarm != null;
    final borderColor =
        theme.dividerTheme.color ?? colorScheme.outlineVariant;
    final insetFill = theme.scaffoldBackgroundColor;
    final cardFill = theme.cardTheme.color ?? colorScheme.surface;

    return Padding(
      padding: EdgeInsets.fromLTRB(20, 10, 20, 20 + bottomInset),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Center(
            child: Container(
              width: 36,
              height: 4,
              decoration: BoxDecoration(
                color: colorScheme.outlineVariant,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(
                child: Text(
                  isEditing ? 'Edit Alarm' : 'New Alarm',
                  style: theme.textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.w700,
                    letterSpacing: -0.4,
                  ),
                ),
              ),
              Material(
                color: insetFill,
                shape: CircleBorder(side: BorderSide(color: borderColor)),
                child: InkWell(
                  customBorder: const CircleBorder(),
                  onTap: () => Navigator.pop(context),
                  child: Padding(
                    padding: const EdgeInsets.all(6),
                    child: Icon(
                      Icons.close_rounded,
                      size: 18,
                      color: colorScheme.onSurfaceVariant,
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Flexible(
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Container(
                    decoration: BoxDecoration(
                      color: insetFill,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: borderColor),
                    ),
                    child: Column(
                      children: [
                        Padding(
                          padding: const EdgeInsets.fromLTRB(16, 14, 14, 12),
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.center,
                            children: [
                              Expanded(
                                child: InkWell(
                                  borderRadius: BorderRadius.circular(10),
                                  onTap: _pickTime,
                                  child: Padding(
                                    padding:
                                        const EdgeInsets.symmetric(vertical: 2),
                                    child: Text(
                                      formatClockTime(_scheduledAt),
                                      style: TextStyle(
                                        fontSize: 40,
                                        height: 1.05,
                                        fontWeight: FontWeight.w700,
                                        letterSpacing: -1.4,
                                        fontFeatures: const [
                                          FontFeature.tabularFigures(),
                                        ],
                                        color: colorScheme.onSurface,
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                              const SizedBox(width: 12),
                              Column(
                                crossAxisAlignment: CrossAxisAlignment.end,
                                children: [
                                  _CompactPickerPill(
                                    icon: Icons.calendar_today_outlined,
                                    label: formatDayLabel(_scheduledAt),
                                    backgroundColor: cardFill,
                                    borderColor: borderColor,
                                    onTap: _pickDate,
                                  ),
                                  const SizedBox(height: 6),
                                  _CompactPickerPill(
                                    icon: Icons.access_time,
                                    label: 'Set time',
                                    backgroundColor: cardFill,
                                    borderColor: borderColor,
                                    onTap: _pickTime,
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                        Divider(height: 1, color: borderColor),
                        SizedBox(
                          height: 44,
                          child: ListView.separated(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 7,
                            ),
                            scrollDirection: Axis.horizontal,
                            itemCount: _quickPresets.length,
                            separatorBuilder: (_, _) =>
                                const SizedBox(width: 6),
                            itemBuilder: (context, index) {
                              final preset = _quickPresets[index];
                              final isSelected =
                                  _selectedPresetOffset == preset.offset;
                              return _QuickOffsetPill(
                                label: preset.label,
                                isSelected: isSelected,
                                onTap: () => _applyPreset(preset.offset),
                              );
                            },
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),
                  Container(
                    decoration: BoxDecoration(
                      color: insetFill,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: borderColor),
                    ),
                    child: Column(
                      children: [
                        TextField(
                          controller: _labelController,
                          textCapitalization: TextCapitalization.sentences,
                          style: theme.textTheme.bodyMedium?.copyWith(
                            fontWeight: FontWeight.w500,
                          ),
                          decoration: InputDecoration(
                            labelText: 'Alarm label',
                            hintText: 'e.g. Review meeting notes',
                            floatingLabelBehavior: FloatingLabelBehavior.always,
                            labelStyle: theme.textTheme.labelSmall?.copyWith(
                              color: colorScheme.onSurfaceVariant,
                              fontWeight: FontWeight.w600,
                            ),
                            border: InputBorder.none,
                            contentPadding: const EdgeInsets.symmetric(
                              horizontal: 14,
                              vertical: 10,
                            ),
                          ),
                        ),
                        if (widget.notes.isNotEmpty) ...[
                          Divider(height: 1, color: borderColor),
                          DropdownButtonFormField<String?>(
                            initialValue: _selectedNoteId,
                            isExpanded: true,
                            borderRadius: BorderRadius.circular(14),
                            dropdownColor: cardFill,
                            icon: Icon(
                              Icons.unfold_more_rounded,
                              size: 18,
                              color: colorScheme.onSurfaceVariant,
                            ),
                            style: theme.textTheme.bodyMedium?.copyWith(
                              fontWeight: FontWeight.w500,
                              color: colorScheme.onSurface,
                            ),
                            decoration: InputDecoration(
                              labelText: 'Link a note (optional)',
                              floatingLabelBehavior:
                                  FloatingLabelBehavior.always,
                              labelStyle: theme.textTheme.labelSmall?.copyWith(
                                color: colorScheme.onSurfaceVariant,
                                fontWeight: FontWeight.w600,
                              ),
                              border: InputBorder.none,
                              contentPadding: const EdgeInsets.symmetric(
                                horizontal: 14,
                                vertical: 10,
                              ),
                            ),
                            items: [
                              const DropdownMenuItem<String?>(
                                value: null,
                                child: Text('None'),
                              ),
                              ...widget.notes.map(
                                (note) => DropdownMenuItem<String?>(
                                  value: note.id,
                                  child: Text(
                                    note.title.isNotEmpty
                                        ? note.title
                                        : 'Untitled',
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                              ),
                            ],
                            onChanged: (value) {
                              setState(() {
                                _selectedNoteId = value;
                              });
                            },
                          ),
                        ],
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          FilledButton(
            style: FilledButton.styleFrom(
              minimumSize: const Size.fromHeight(48),
              elevation: 0,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
              textStyle: const TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w600,
                letterSpacing: 0.1,
              ),
            ),
            onPressed: _saveAlarm,
            child: Text(isEditing ? 'Update Alarm' : 'Save Alarm'),
          ),
        ],
      ),
    );
  }
}

class _CompactPickerPill extends StatelessWidget {
  const _CompactPickerPill({
    required this.icon,
    required this.label,
    required this.backgroundColor,
    required this.borderColor,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final Color backgroundColor;
  final Color borderColor;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Material(
      color: backgroundColor,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(10),
        side: BorderSide(color: borderColor),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(10),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, size: 14, color: colorScheme.primary),
              const SizedBox(width: 6),
              Text(
                label,
                style: theme.textTheme.labelMedium?.copyWith(
                  fontWeight: FontWeight.w600,
                  color: colorScheme.onSurface,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _QuickOffsetPill extends StatelessWidget {
  const _QuickOffsetPill({
    required this.label,
    required this.isSelected,
    required this.onTap,
  });

  final String label;
  final bool isSelected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Material(
      color: isSelected
          ? colorScheme.primary.withValues(alpha: 0.13)
          : Colors.transparent,
      borderRadius: BorderRadius.circular(8),
      child: InkWell(
        borderRadius: BorderRadius.circular(8),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
          child: Center(
            child: Text(
              label,
              style: theme.textTheme.labelMedium?.copyWith(
                fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
                color: isSelected
                    ? colorScheme.primary
                    : colorScheme.onSurfaceVariant,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
