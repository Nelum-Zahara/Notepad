import 'dart:async';
import 'dart:collection';

import 'package:flutter/foundation.dart';

import '../models/note_alarm.dart';
import '../utils/alarm_sound.dart';

/// Manages scheduled alarms and notifies listeners when alarms change or ring.
class AlarmService extends ChangeNotifier {
  AlarmService({DateTime Function()? nowProvider})
      : _now = nowProvider ?? DateTime.now;

  final DateTime Function() _now;
  final List<NoteAlarm> _alarms = [];
  final Set<String> _suspendedAlarmIds = {};
  int _nextId = 1;
  Timer? _nextAlarmTimer;
  Timer? _ringingRepeatTimer;
  NoteAlarm? _ringingAlarm;

  static const Duration _maxTimerDelay = Duration(days: 20);

  /// All alarms sorted chronologically by [NoteAlarm.scheduledAt].
  UnmodifiableListView<NoteAlarm> get alarms => UnmodifiableListView(_alarms);

  /// Alarms visible to the user (excludes alarms suspended by trashed notes).
  List<NoteAlarm> get visibleAlarms => _alarms
      .where((alarm) => !_suspendedAlarmIds.contains(alarm.id))
      .toList(growable: false);

  /// Count of currently enabled alarms.
  int get activeCount => _alarms.where((alarm) => alarm.isEnabled).length;

  /// Currently ringing alarm, if one has fired and has not been dismissed.
  NoteAlarm? get ringingAlarm => _ringingAlarm;

  /// Returns the alarm linked to [noteId], preferring an enabled alarm if present.
  NoteAlarm? alarmForNote(String noteId) {
    NoteAlarm? fallback;
    for (final alarm in _alarms) {
      if (alarm.noteId == noteId) {
        if (alarm.isEnabled) return alarm;
        fallback ??= alarm;
      }
    }
    return fallback;
  }

  /// Adds a new alarm and schedules its timer.
  NoteAlarm addAlarm({
    required String label,
    required DateTime scheduledAt,
    String? noteId,
    String? noteTitle,
  }) {
    warmUpAlarmSound();
    final cleanLabel = label.trim().isEmpty ? 'Note Reminder' : label.trim();
    final normalizedTime = _normalizeFutureTime(scheduledAt);
    final alarm = NoteAlarm(
      id: '${_nextId++}',
      label: cleanLabel,
      scheduledAt: normalizedTime,
      isEnabled: true,
      noteId: noteId,
      noteTitle: noteTitle,
    );

    _alarms.add(alarm);
    _sortAlarms();
    _scheduleNextTimer();
    notifyListeners();
    return alarm;
  }

  /// Returns note-linked alarms, optionally filtered by [activeNoteIds] and [isEnabled].
  List<NoteAlarm> noteAlarms({Set<String>? activeNoteIds, bool? isEnabled}) {
    return _alarms.where((alarm) {
      if (alarm.noteId == null) return false;
      if (activeNoteIds != null && !activeNoteIds.contains(alarm.noteId)) {
        return false;
      }
      if (isEnabled != null && alarm.isEnabled != isEnabled) return false;
      return true;
    }).toList(growable: false);
  }

  /// Removes disabled note-linked alarms (optionally scoped to [activeNoteIds]).
  void clearCompletedNoteAlarms({Set<String>? activeNoteIds}) {
    final removedCount = _alarms.length;
    _alarms.removeWhere((alarm) {
      if (alarm.noteId == null || alarm.isEnabled) return false;
      if (_suspendedAlarmIds.contains(alarm.id)) return false;
      if (activeNoteIds != null && !activeNoteIds.contains(alarm.noteId)) {
        return false;
      }
      return true;
    });
    if (_alarms.length != removedCount) {
      _scheduleNextTimer();
      notifyListeners();
    }
  }

  /// Updates the cached [noteTitle] on all alarms linked to [noteId].
  void syncNoteTitle(String noteId, String newTitle) {
    final trimmed = newTitle.trim();
    final displayTitle = trimmed.isEmpty ? 'Untitled' : trimmed;
    var changed = false;

    for (var i = 0; i < _alarms.length; i++) {
      final alarm = _alarms[i];
      if (alarm.noteId == noteId && alarm.noteTitle != displayTitle) {
        _alarms[i] = alarm.copyWith(noteTitle: displayTitle);
        changed = true;
      }
    }
    if (_ringingAlarm?.noteId == noteId &&
        _ringingAlarm?.noteTitle != displayTitle) {
      _ringingAlarm = _ringingAlarm!.copyWith(noteTitle: displayTitle);
      changed = true;
    }
    if (changed) {
      notifyListeners();
    }
  }

  /// Temporarily disables active alarms linked to a trashed [noteId].
  void suspendAlarmsForNote(String noteId) {
    var changed = false;
    for (var i = 0; i < _alarms.length; i++) {
      final alarm = _alarms[i];
      if (alarm.noteId == noteId && alarm.isEnabled) {
        if (_ringingAlarm?.id == alarm.id) {
          _stopRinging();
        }
        _suspendedAlarmIds.add(alarm.id);
        _alarms[i] = alarm.copyWith(isEnabled: false);
        changed = true;
      }
    }
    if (changed) {
      _scheduleNextTimer();
      notifyListeners();
    }
  }

  /// Re-enables alarms that were suspended when [noteId] was moved to trash.
  void restoreAlarmsForNote(String noteId) {
    var changed = false;
    for (var i = 0; i < _alarms.length; i++) {
      final alarm = _alarms[i];
      if (alarm.noteId == noteId && _suspendedAlarmIds.remove(alarm.id)) {
        _alarms[i] = alarm.copyWith(
          isEnabled: true,
          scheduledAt: _normalizeFutureTime(alarm.scheduledAt),
        );
        changed = true;
      }
    }
    if (changed) {
      _sortAlarms();
      _scheduleNextTimer();
      notifyListeners();
    }
  }

  /// Permanently removes all alarms linked to [noteId].
  void removeAlarmsForNote(String noteId) {
    removeAlarmsForNotes([noteId]);
  }

  /// Permanently removes all alarms linked to any note in [noteIds].
  void removeAlarmsForNotes(Iterable<String> noteIds) {
    final targetIds = noteIds.toSet();
    if (targetIds.isEmpty) return;

    final beforeCount = _alarms.length;
    if (_ringingAlarm != null && targetIds.contains(_ringingAlarm!.noteId)) {
      _stopRinging();
    }
    _alarms.removeWhere((alarm) {
      final matches = alarm.noteId != null && targetIds.contains(alarm.noteId);
      if (matches) {
        _suspendedAlarmIds.remove(alarm.id);
      }
      return matches;
    });
    if (_alarms.length != beforeCount) {
      _scheduleNextTimer();
      notifyListeners();
    }
  }

  /// Updates an existing alarm by [id] and reschedules its timer.
  void updateAlarm({
    required String id,
    required String label,
    required DateTime scheduledAt,
    String? noteId,
    String? noteTitle,
  }) {
    final index = _alarms.indexWhere((alarm) => alarm.id == id);
    if (index == -1) return;

    _suspendedAlarmIds.remove(id);
    warmUpAlarmSound();
    final cleanLabel = label.trim().isEmpty ? 'Note Reminder' : label.trim();
    final normalizedTime = _normalizeFutureTime(scheduledAt);
    _alarms[index] = _alarms[index].copyWith(
      label: cleanLabel,
      scheduledAt: normalizedTime,
      isEnabled: true,
      noteId: noteId,
      noteTitle: noteTitle,
      clearNote: noteId == null,
    );
    _sortAlarms();
    _scheduleNextTimer();
    notifyListeners();
  }

  /// Toggles an alarm on or off. Re-enabling a past time shifts it forward.
  void toggleAlarm(String id, bool isEnabled) {
    final index = _alarms.indexWhere((alarm) => alarm.id == id);
    if (index == -1) return;

    _suspendedAlarmIds.remove(id);
    if (isEnabled) {
      warmUpAlarmSound();
    } else if (_ringingAlarm?.id == id) {
      _stopRinging();
    }

    var nextTime = _alarms[index].scheduledAt;
    if (isEnabled) {
      nextTime = _normalizeFutureTime(nextTime);
    }

    _alarms[index] = _alarms[index].copyWith(
      isEnabled: isEnabled,
      scheduledAt: nextTime,
    );
    _sortAlarms();
    _scheduleNextTimer();
    notifyListeners();
  }

  /// Deletes the alarm with the matching [id].
  void deleteAlarm(String id) {
    final removedCount = _alarms.length;
    _suspendedAlarmIds.remove(id);
    _alarms.removeWhere((alarm) => alarm.id == id);
    if (_ringingAlarm?.id == id) {
      _stopRinging();
    }
    if (_alarms.length != removedCount) {
      _scheduleNextTimer();
      notifyListeners();
    }
  }

  /// Triggers an alarm immediately (useful for testing or previewing).
  void triggerAlarmNow(String id) {
    warmUpAlarmSound();
    final index = _alarms.indexWhere((alarm) => alarm.id == id);
    if (index == -1) return;
    _fireAlarmAt(index);
  }

  /// Snoozes the currently ringing alarm by [duration].
  void snoozeRingingAlarm({Duration duration = const Duration(minutes: 5)}) {
    final current = _ringingAlarm;
    if (current == null) return;

    final index = _alarms.indexWhere((alarm) => alarm.id == current.id);
    if (index != -1) {
      _alarms[index] = _alarms[index].copyWith(
        scheduledAt: _now().add(duration),
        isEnabled: true,
      );
      _sortAlarms();
    }
    _stopRinging();
    _scheduleNextTimer();
    notifyListeners();
  }

  /// Dismisses the currently ringing alarm and turns it off.
  void dismissRingingAlarm() {
    final current = _ringingAlarm;
    if (current == null) return;

    final index = _alarms.indexWhere((alarm) => alarm.id == current.id);
    if (index != -1) {
      _alarms[index] = _alarms[index].copyWith(isEnabled: false);
    }
    _stopRinging();
    _scheduleNextTimer();
    notifyListeners();
  }

  DateTime _normalizeFutureTime(DateTime scheduledAt) {
    final now = _now();
    var candidate = scheduledAt;
    while (!candidate.isAfter(now)) {
      candidate = candidate.add(const Duration(days: 1));
    }
    return candidate;
  }

  void _sortAlarms() {
    _alarms.sort((a, b) => a.scheduledAt.compareTo(b.scheduledAt));
  }

  void _scheduleNextTimer() {
    _nextAlarmTimer?.cancel();
    _nextAlarmTimer = null;

    // Wait until the current ringing alarm is snoozed or dismissed before
    // firing another due alarm so two alarms never overwrite each other.
    if (_ringingAlarm != null) return;

    final now = _now();
    NoteAlarm? nextAlarm;
    for (final alarm in _alarms) {
      if (alarm.isEnabled) {
        nextAlarm = alarm;
        break;
      }
    }

    if (nextAlarm == null) return;

    final delay = nextAlarm.scheduledAt.difference(now);
    if (delay <= Duration.zero) {
      _nextAlarmTimer = Timer(Duration.zero, _checkDueAlarms);
    } else {
      // Clamp timer delay so JS setTimeout on web never overflows 32-bit int.
      final clampedDelay = delay > _maxTimerDelay ? _maxTimerDelay : delay;
      _nextAlarmTimer = Timer(clampedDelay, _checkDueAlarms);
    }
  }

  void _checkDueAlarms() {
    if (_ringingAlarm != null) return;

    final cutoff = _now().add(const Duration(milliseconds: 500));
    for (var i = 0; i < _alarms.length; i++) {
      final alarm = _alarms[i];
      if (alarm.isEnabled && !alarm.scheduledAt.isAfter(cutoff)) {
        _fireAlarmAt(i);
        return;
      }
    }
    _scheduleNextTimer();
  }

  void _fireAlarmAt(int index) {
    _stopRinging();
    final alarm = _alarms[index];
    _ringingAlarm = alarm;
    playAlarmRingSound();
    _ringingRepeatTimer = Timer.periodic(
      const Duration(seconds: 2),
      (_) => playAlarmRingSound(),
    );
    _scheduleNextTimer();
    notifyListeners();
  }

  void _stopRinging() {
    _ringingRepeatTimer?.cancel();
    _ringingRepeatTimer = null;
    _ringingAlarm = null;
  }

  @override
  void dispose() {
    _nextAlarmTimer?.cancel();
    _nextAlarmTimer = null;
    _ringingRepeatTimer?.cancel();
    _ringingRepeatTimer = null;
    super.dispose();
  }
}
