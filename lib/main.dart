import 'package:flutter/material.dart';

import 'screens/notepad_home_screen.dart';
import 'services/alarm_service.dart';
import 'services/note_service.dart';
import 'services/task_service.dart';
import 'theme/app_theme.dart';

void main() {
  runApp(const MyApp());
}

/// Root widget for the Notepad application.
class MyApp extends StatefulWidget {
  const MyApp({
    super.key,
    this.noteService,
    this.alarmService,
    this.taskService,
  });

  final NoteService? noteService;
  final AlarmService? alarmService;
  final TaskService? taskService;

  @override
  State<MyApp> createState() => _MyAppState();
}

class _MyAppState extends State<MyApp> {
  final GlobalKey<NavigatorState> _navigatorKey = GlobalKey<NavigatorState>();
  late final NoteService _noteService;
  late final AlarmService _alarmService;
  late final TaskService _taskService;
  late final bool _ownsNoteService;
  late final bool _ownsAlarmService;
  late final bool _ownsTaskService;
  bool _isAlarmDialogOpen = false;

  @override
  void initState() {
    super.initState();
    _ownsNoteService = widget.noteService == null;
    _ownsAlarmService = widget.alarmService == null;
    _ownsTaskService = widget.taskService == null;
    _noteService = widget.noteService ?? NoteService();
    _alarmService = widget.alarmService ?? AlarmService();
    _taskService = widget.taskService ?? TaskService();
    _alarmService.addListener(_onAlarmChanged);
  }

  @override
  void dispose() {
    _alarmService.removeListener(_onAlarmChanged);
    if (_ownsNoteService) {
      _noteService.dispose();
    }
    if (_ownsAlarmService) {
      _alarmService.dispose();
    }
    if (_ownsTaskService) {
      _taskService.dispose();
    }
    super.dispose();
  }

  void _onAlarmChanged() {
    if (_alarmService.ringingAlarm != null && !_isAlarmDialogOpen) {
      WidgetsBinding.instance.scheduleFrame();
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) {
          _showRingingAlarmDialog();
        }
      });
    }
  }

  Future<void> _showRingingAlarmDialog() async {
    final alarm = _alarmService.ringingAlarm;
    final dialogContext = _navigatorKey.currentContext;
    if (alarm == null || dialogContext == null || _isAlarmDialogOpen) return;

    _isAlarmDialogOpen = true;
    try {
      await showDialog<void>(
        context: dialogContext,
        barrierDismissible: false,
        builder: (context) => AlertDialog(
          icon: Icon(
            Icons.alarm_on,
            size: 40,
            color: Theme.of(context).colorScheme.primary,
          ),
          title: const Text('Alarm'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                alarm.label,
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
              ),
              if (alarm.noteTitle != null && alarm.noteTitle!.isNotEmpty) ...[
                const SizedBox(height: 8),
                Text(
                  'Linked note: ${alarm.noteTitle}',
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ],
            ],
          ),
          actions: [
            TextButton(
              onPressed: () {
                _alarmService.snoozeRingingAlarm();
                Navigator.pop(context);
              },
              child: const Text('Snooze 5 min'),
            ),
            FilledButton(
              onPressed: () {
                _alarmService.dismissRingingAlarm();
                Navigator.pop(context);
              },
              child: const Text('Dismiss'),
            ),
          ],
        ),
      );
    } finally {
      _isAlarmDialogOpen = false;
    }

    if (mounted && _alarmService.ringingAlarm != null) {
      WidgetsBinding.instance.scheduleFrame();
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) {
          _showRingingAlarmDialog();
        }
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      navigatorKey: _navigatorKey,
      title: 'Notepad',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light,
      darkTheme: AppTheme.dark,
      themeMode: ThemeMode.system,
      home: NotepadHomeScreen(
        noteService: _noteService,
        alarmService: _alarmService,
        taskService: _taskService,
      ),
    );
  }
}
