import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:notepad/main.dart';
import 'package:notepad/models/note_alarm.dart';
import 'package:notepad/screens/alarms_screen.dart';
import 'package:notepad/screens/note_editor_screen.dart';
import 'package:notepad/services/alarm_service.dart';
import 'package:notepad/services/note_service.dart';
import 'package:notepad/utils/date_formatter.dart';

void main() {
  testWidgets('Create, edit, toggle view, and delete a note',
      (WidgetTester tester) async {
    await tester.pumpWidget(const MyApp());

    // Initially empty.
    expect(find.text('No notes yet'), findsOneWidget);

    // Open editor for a new note.
    await tester.tap(find.byIcon(Icons.add));
    await tester.pumpAndSettle();

    expect(find.text('New Note'), findsOneWidget);

    // Enter title and body content, then save.
    await tester.enterText(
      find.widgetWithText(TextField, 'Title'),
      'Shopping List',
    );
    await tester.enterText(
      find.widgetWithText(TextField, 'Write your note here...'),
      'Milk and Bread',
    );
    await tester.pump();
    expect(find.text('14 chars'), findsOneWidget);

    await tester.tap(find.byIcon(Icons.check));
    await tester.pumpAndSettle();

    // Decline alarm prompt to save only.
    expect(find.text('Set an Alarm?'), findsOneWidget);
    await tester.tap(find.text('No'));
    await tester.pumpAndSettle();

    // Verify note card shows title, timestamp, content preview, and count badge.
    expect(find.text('No notes yet'), findsNothing);
    expect(find.text('1'), findsOneWidget);
    expect(find.text('Shopping List'), findsOneWidget);
    expect(find.textContaining('Today,'), findsOneWidget);
    expect(find.text('Milk and Bread'), findsOneWidget);

    // Toggle to grid view and back to list view.
    expect(find.byType(ListView), findsOneWidget);
    await tester.tap(find.byIcon(Icons.grid_view_outlined));
    await tester.pumpAndSettle();
    expect(find.byType(GridView), findsOneWidget);

    await tester.tap(find.byIcon(Icons.view_agenda_outlined));
    await tester.pumpAndSettle();
    expect(find.byType(ListView), findsOneWidget);

    // Tap the Edit button on the saved note card.
    await tester.tap(find.byIcon(Icons.edit_outlined));
    await tester.pumpAndSettle();

    expect(find.text('Edit Note'), findsOneWidget);
    expect(find.textContaining('Edited Today,'), findsOneWidget);

    await tester.enterText(
      find.widgetWithText(TextField, 'Title'),
      'Groceries',
    );
    await tester.enterText(
      find.widgetWithText(TextField, 'Write your note here...'),
      'Milk, Bread, Eggs',
    );
    await tester.tap(find.byIcon(Icons.check));
    await tester.pumpAndSettle();

    expect(find.text('Groceries'), findsOneWidget);
    expect(find.text('Milk, Bread, Eggs'), findsOneWidget);

    // Delete the note (moves to Recently Deleted).
    await tester.tap(find.byIcon(Icons.delete_outline));
    await tester.pumpAndSettle();

    expect(find.text('Groceries'), findsNothing);
    expect(find.text('No notes yet'), findsOneWidget);
  });

  testWidgets('Recently Deleted restores and permanently deletes notes',
      (WidgetTester tester) async {
    await tester.pumpWidget(const MyApp());

    // Create and delete a note.
    await tester.tap(find.byIcon(Icons.add));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.widgetWithText(TextField, 'Title'),
      'Draft Idea',
    );
    await tester.tap(find.byIcon(Icons.check));
    await tester.pumpAndSettle();
    await tester.tap(find.text('No'));
    await tester.pumpAndSettle();

    await tester.tap(find.byIcon(Icons.delete_outline));
    await tester.pumpAndSettle();
    expect(find.text('Draft Idea'), findsNothing);

    // Open Profile tab -> Recently Deleted.
    await tester.tap(find.text('Profile'));
    await tester.pumpAndSettle();
    expect(find.text('Notepad Profile'), findsOneWidget);

    await tester.tap(find.text('Recently Deleted'));
    await tester.pumpAndSettle();

    expect(find.text('Draft Idea'), findsOneWidget);
    expect(find.textContaining('Deleted Today,'), findsOneWidget);

    // Restore the note and return to Notes tab.
    await tester.tap(find.text('Restore'));
    await tester.pumpAndSettle();
    expect(find.text('Trash is empty'), findsOneWidget);

    await tester.pageBack();
    await tester.pumpAndSettle();
    await tester.tap(find.text('Notes'));
    await tester.pumpAndSettle();
    expect(find.text('Draft Idea'), findsOneWidget);

    // Delete again and permanently remove from Recently Deleted.
    await tester.tap(find.byIcon(Icons.delete_outline));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Profile'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Recently Deleted'));
    await tester.pumpAndSettle();

    await tester.tap(find.byIcon(Icons.delete_forever_outlined));
    await tester.pumpAndSettle();
    expect(find.text('Trash is empty'), findsOneWidget);
  });

  testWidgets('Alarm System schedules, rings, dismisses, and deletes alarms',
      (WidgetTester tester) async {
    await tester.pumpWidget(const MyApp());

    // Open Profile tab -> Alarm System.
    await tester.tap(find.text('Profile'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Alarm System'));
    await tester.pumpAndSettle();
    expect(find.text('No alarms set'), findsOneWidget);

    // Add a new alarm.
    await tester.tap(find.byIcon(Icons.alarm_add_outlined));
    await tester.pumpAndSettle();

    await tester.enterText(
      find.widgetWithText(TextField, 'Alarm label'),
      'Read Notes',
    );
    await tester.tap(find.text('Save Alarm'));
    await tester.pumpAndSettle();

    expect(find.textContaining('Read Notes'), findsOneWidget);

    // Edit the alarm label.
    await tester.tap(find.byIcon(Icons.edit_outlined));
    await tester.pumpAndSettle();
    expect(find.text('Edit Alarm'), findsOneWidget);

    await tester.enterText(
      find.widgetWithText(TextField, 'Alarm label'),
      'Study Notes',
    );
    await tester.tap(find.text('Update Alarm'));
    await tester.pumpAndSettle();

    expect(find.textContaining('Study Notes'), findsOneWidget);
    expect(find.textContaining('Read Notes'), findsNothing);

    // Trigger the alarm immediately and dismiss the dialog.
    await tester.tap(find.byIcon(Icons.notifications_active_outlined));
    await tester.pumpAndSettle();

    expect(find.text('Alarm'), findsOneWidget);
    expect(find.text('Snooze 5 min'), findsOneWidget);
    await tester.tap(find.text('Dismiss'));
    await tester.pumpAndSettle();

    // Delete the alarm so everything is clean.
    await tester.tap(find.byIcon(Icons.delete_outline));
    await tester.pumpAndSettle();
    expect(find.text('No alarms set'), findsOneWidget);
  });

  testWidgets('Footer tabs navigate between Notes, To Do, and Profile',
      (WidgetTester tester) async {
    await tester.pumpWidget(const MyApp());

    // Verify all 3 footer destinations are rendered.
    expect(find.text('Notes'), findsOneWidget);
    expect(find.text('To Do'), findsOneWidget);
    expect(find.text('Profile'), findsOneWidget);

    // Switch to Profile tab and check entries.
    await tester.tap(find.text('Profile'));
    await tester.pumpAndSettle();

    expect(find.text('Recently Deleted'), findsOneWidget);
    expect(find.text('Alarm System'), findsOneWidget);
    expect(find.text('Task Records'), findsOneWidget);

    // Tap Task Records in Profile to jump to the To Do tab.
    await tester.tap(find.text('Task Records'));
    await tester.pumpAndSettle();
    expect(find.text('No task records yet'), findsOneWidget);

    // Add a task to be done.
    await tester.enterText(
      find.widgetWithText(TextField, 'Add a task to be done...'),
      'Push code to GitHub',
    );
    await tester.tap(find.text('Add'));
    await tester.pumpAndSettle();

    expect(find.text('Push code to GitHub'), findsOneWidget);
    expect(find.textContaining('Added Today,'), findsOneWidget);

    // Mark the task as completed.
    await tester.tap(find.byType(Checkbox));
    await tester.pumpAndSettle();

    expect(find.text('All tasks are completed.'), findsOneWidget);
    expect(find.textContaining('Completed Today,'), findsOneWidget);

    // Clear completed tasks.
    await tester.tap(find.text('Clear Done'));
    await tester.pumpAndSettle();
    expect(find.text('No task records yet'), findsOneWidget);
  });

  testWidgets('Delete note from editor screen and undo from snackbar',
      (WidgetTester tester) async {
    await tester.pumpWidget(const MyApp());

    // Create a note.
    await tester.tap(find.byIcon(Icons.add));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.widgetWithText(TextField, 'Title'),
      'Temp Note',
    );
    await tester.tap(find.byIcon(Icons.check));
    await tester.pumpAndSettle();
    await tester.tap(find.text('No'));
    await tester.pumpAndSettle();

    // Open the note in editor and tap delete icon in AppBar.
    await tester.tap(find.text('Temp Note'));
    await tester.pumpAndSettle();
    await tester.tap(find.byIcon(Icons.delete_outline));
    await tester.pumpAndSettle();

    expect(find.text('Temp Note'), findsNothing);
    expect(find.text('Moved to Recently Deleted'), findsOneWidget);

    // Tap Undo to restore it immediately.
    await tester.tap(find.text('Undo'));
    await tester.pumpAndSettle();
    expect(find.text('Temp Note'), findsOneWidget);
  });

  testWidgets('New note alarm prompt opens Alarm System when Yes is tapped',
      (WidgetTester tester) async {
    await tester.pumpWidget(const MyApp());

    // Create a new note.
    await tester.tap(find.byIcon(Icons.add));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.widgetWithText(TextField, 'Title'),
      'Doctor Visit',
    );
    await tester.tap(find.byIcon(Icons.check));
    await tester.pumpAndSettle();

    // Accept alarm prompt.
    expect(find.text('Set an Alarm?'), findsOneWidget);
    await tester.tap(find.text('Yes'));
    await tester.pumpAndSettle();

    // Alarm System opens with the New Alarm sheet pre-filled.
    expect(find.text('Alarm System'), findsOneWidget);
    expect(find.text('New Alarm'), findsOneWidget);
    expect(
      find.widgetWithText(TextField, 'Doctor Visit'),
      findsOneWidget,
    );

    await tester.tap(find.text('Save Alarm'));
    await tester.pumpAndSettle();

    // Alarm card appears linked to the note; navigate back to verify note saved.
    expect(find.textContaining('Doctor Visit'), findsWidgets);
    await tester.tap(find.byIcon(Icons.delete_outline));
    await tester.pumpAndSettle();

    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(find.text('Doctor Visit'), findsOneWidget);
  });

  testWidgets('Set and edit an alarm directly from Edit Note screen',
      (WidgetTester tester) async {
    await tester.pumpWidget(const MyApp());

    // Create a note without setting an alarm initially.
    await tester.tap(find.byIcon(Icons.add));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.widgetWithText(TextField, 'Title'),
      'Team Sync',
    );
    await tester.tap(find.byIcon(Icons.check));
    await tester.pumpAndSettle();
    await tester.tap(find.text('No'));
    await tester.pumpAndSettle();

    // Open Edit Note and set an alarm from the header chip.
    await tester.tap(find.byIcon(Icons.edit_outlined));
    await tester.pumpAndSettle();
    expect(find.text('Set alarm'), findsOneWidget);

    await tester.tap(find.text('Set alarm'));
    await tester.pumpAndSettle();
    expect(find.text('New Alarm'), findsOneWidget);

    await tester.tap(find.text('Save Alarm'));
    await tester.pumpAndSettle();

    // The alarm chip updates to show the scheduled time, and tapping it opens Edit Alarm.
    expect(find.textContaining('Alarm: Today,'), findsOneWidget);
    await tester.tap(find.textContaining('Alarm: Today,'));
    await tester.pumpAndSettle();
    expect(find.text('Edit Alarm'), findsOneWidget);

    await tester.enterText(
      find.widgetWithText(TextField, 'Alarm label'),
      'Updated Sync',
    );
    await tester.tap(find.text('Update Alarm'));
    await tester.pumpAndSettle();

    // Save note, confirm alarm indicator on card, and verify updated alarm in Alarm System.
    await tester.tap(find.byIcon(Icons.check));
    await tester.pumpAndSettle();
    expect(find.byIcon(Icons.alarm_on), findsOneWidget);

    await tester.tap(find.text('Profile'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Alarm System'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Updated Sync'), findsOneWidget);

    // Clean up alarm timer before test ends.
    await tester.tap(find.byIcon(Icons.delete_outline));
    await tester.pumpAndSettle();
  });

  testWidgets('Note with an alarm appears in both Notes and To Do tabs',
      (WidgetTester tester) async {
    await tester.pumpWidget(const MyApp());

    // Create a note and accept the alarm prompt.
    await tester.tap(find.byIcon(Icons.add));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.widgetWithText(TextField, 'Title'),
      'Pay Rent',
    );
    await tester.tap(find.byIcon(Icons.check));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Yes'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Save Alarm'));
    await tester.pumpAndSettle();

    // Go back to Notes tab and verify note + alarm pill appear there.
    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(find.text('Pay Rent'), findsOneWidget);
    expect(find.byIcon(Icons.alarm_on), findsOneWidget);

    // Switch to To Do tab and verify the alarm-linked note also appears there.
    await tester.tap(find.text('To Do'));
    await tester.pumpAndSettle();
    expect(find.text('Pay Rent'), findsOneWidget);
    expect(find.textContaining('Note alarm: Today,'), findsOneWidget);

    // Mark it completed in To Do and then clear completed alarm.
    await tester.tap(find.byType(Checkbox));
    await tester.pumpAndSettle();
    expect(find.text('All tasks are completed.'), findsOneWidget);
    expect(find.textContaining('Note alarm off'), findsOneWidget);

    await tester.tap(find.text('Clear Done'));
    await tester.pumpAndSettle();
    expect(find.text('No task records yet'), findsOneWidget);
  });

  testWidgets('Scheduled alarm rings when its timer fires while idle on Notes tab',
      (WidgetTester tester) async {
    final alarmService = AlarmService(nowProvider: tester.binding.clock.now);
    addTearDown(alarmService.dispose);
    await tester.pumpWidget(MyApp(alarmService: alarmService));

    // Schedule an alarm 10 seconds in the future using the fake clock.
    alarmService.addAlarm(
      label: 'Timer Ring Test',
      scheduledAt: tester.binding.clock.now().add(const Duration(seconds: 10)),
    );
    await tester.pumpAndSettle();

    // Advance fake clock past 10 seconds while idle on Notes tab.
    await tester.pump(const Duration(seconds: 11));
    await tester.pumpAndSettle();

    // Alarm dialog appears automatically and stays ringing until Dismiss is tapped.
    expect(find.text('Alarm'), findsOneWidget);
    expect(find.text('Timer Ring Test'), findsOneWidget);
    expect(find.text('Snooze 5 min'), findsOneWidget);
    expect(alarmService.alarms.single.isEnabled, isTrue);

    await tester.tap(find.text('Dismiss'));
    await tester.pumpAndSettle();

    expect(find.text('Timer Ring Test'), findsNothing);
    expect(alarmService.alarms.single.isEnabled, isFalse);
  });

  testWidgets('Note title edit, delete/restore, and permanent delete sync linked alarms',
      (WidgetTester tester) async {
    final noteService = NoteService();
    final alarmService = AlarmService(nowProvider: tester.binding.clock.now);
    addTearDown(noteService.dispose);
    addTearDown(alarmService.dispose);

    await tester.pumpWidget(
      MyApp(noteService: noteService, alarmService: alarmService),
    );

    // Create a note and attach an alarm.
    await tester.tap(find.byIcon(Icons.add));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.widgetWithText(TextField, 'Title'),
      'Initial Title',
    );
    await tester.tap(find.byIcon(Icons.check));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Yes'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Save Alarm'));
    await tester.pumpAndSettle();
    await tester.pageBack();
    await tester.pumpAndSettle();

    expect(alarmService.alarms.single.noteTitle, 'Initial Title');
    expect(alarmService.activeCount, 1);

    // Edit note title -> linked alarm noteTitle updates.
    await tester.tap(find.byIcon(Icons.edit_outlined));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.widgetWithText(TextField, 'Title'),
      'Renamed Title',
    );
    await tester.tap(find.byIcon(Icons.check));
    await tester.pumpAndSettle();
    expect(alarmService.alarms.single.noteTitle, 'Renamed Title');

    // Delete note -> alarm is suspended (disabled) so it will not ring in Trash.
    await tester.tap(find.byIcon(Icons.delete_outline));
    await tester.pumpAndSettle();
    expect(alarmService.activeCount, 0);
    expect(alarmService.alarms.single.isEnabled, isFalse);

    // Restore via Undo -> alarm is re-enabled.
    await tester.tap(find.text('Undo'));
    await tester.pumpAndSettle();
    expect(alarmService.activeCount, 1);
    expect(alarmService.alarms.single.isEnabled, isTrue);

    // Delete again and permanently delete from Recently Deleted -> alarm removed.
    await tester.tap(find.byIcon(Icons.delete_outline));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Profile'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Recently Deleted'));
    await tester.pumpAndSettle();
    await tester.tap(find.byIcon(Icons.delete_forever_outlined));
    await tester.pumpAndSettle();
    expect(alarmService.alarms, isEmpty);
  });

  testWidgets('Two due alarms ring sequentially without overwriting each other',
      (WidgetTester tester) async {
    final alarmService = AlarmService(nowProvider: tester.binding.clock.now);
    addTearDown(alarmService.dispose);
    await tester.pumpWidget(MyApp(alarmService: alarmService));

    final now = tester.binding.clock.now();
    alarmService.addAlarm(
      label: 'First Alarm',
      scheduledAt: now.add(const Duration(seconds: 5)),
    );
    alarmService.addAlarm(
      label: 'Second Alarm',
      scheduledAt: now.add(const Duration(seconds: 6)),
    );
    await tester.pumpAndSettle();

    // Advance past both alarm times.
    await tester.pump(const Duration(seconds: 10));
    await tester.pumpAndSettle();

    // First alarm rings first; second does not overwrite it.
    expect(find.text('First Alarm'), findsOneWidget);
    expect(find.text('Second Alarm'), findsNothing);

    await tester.tap(find.text('Dismiss'));
    await tester.pumpAndSettle();

    // Second alarm rings immediately after first is dismissed.
    expect(find.text('Second Alarm'), findsOneWidget);
    await tester.tap(find.text('Dismiss'));
    await tester.pumpAndSettle();

    expect(alarmService.alarms.every((a) => !a.isEnabled), isTrue);
  });

  testWidgets('Editing a past alarm opens date picker without crashing and handles long note titles',
      (WidgetTester tester) async {
    final alarmService = AlarmService();
    addTearDown(alarmService.dispose);

    final pastDate = DateTime.now().subtract(const Duration(days: 3));
    final pastAlarm = NoteAlarm(
      id: '99',
      label: 'Old Alarm',
      scheduledAt: pastDate,
      isEnabled: false,
    );

    final noteService = NoteService();
    addTearDown(noteService.dispose);
    noteService.addNote(
      title:
          'A very long note title that should ellipsis inside the dropdown without overflowing horizontally',
      content: 'Body',
    );

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Builder(
            builder: (context) => TextButton(
              onPressed: () => showAlarmFormSheet(
                context,
                alarmService: alarmService,
                notes: noteService.notes,
                existingAlarm: pastAlarm,
              ),
              child: const Text('Open'),
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.text('Open'));
    await tester.pumpAndSettle();

    // Tapping date button for a past-dated alarm should clamp initialDate and open cleanly.
    await tester.tap(find.byIcon(Icons.calendar_today_outlined));
    await tester.pumpAndSettle();
    expect(find.byType(DatePickerDialog), findsOneWidget);

    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
  });

  testWidgets('NoteEditorScreen handles compact height without overflow and does not leak unsaved title to alarm',
      (WidgetTester tester) async {
    final noteService = NoteService();
    final alarmService = AlarmService();
    addTearDown(noteService.dispose);
    addTearDown(alarmService.dispose);

    final note = noteService.addNote(title: 'Saved Title', content: 'Body')!;

    await tester.binding.setSurfaceSize(const Size(360, 220));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    await tester.pumpWidget(
      MaterialApp(
        home: NoteEditorScreen(
          note: note,
          alarmService: alarmService,
          noteService: noteService,
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);

    // Restore normal height to interact with alarm sheet cleanly.
    await tester.binding.setSurfaceSize(const Size(800, 600));
    await tester.pumpAndSettle();

    await tester.enterText(
      find.widgetWithText(TextField, 'Title'),
      'Unsaved Draft Title',
    );
    await tester.tap(find.text('Set alarm'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Save Alarm'));
    await tester.pumpAndSettle();

    expect(alarmService.alarms.single.noteTitle, 'Saved Title');
    alarmService.deleteAlarm(alarmService.alarms.single.id);
  });

  testWidgets('Trashed note alarms stay hidden in Alarm System and Grid View fits alarm badge on narrow phone',
      (WidgetTester tester) async {
    final noteService = NoteService();
    final alarmService = AlarmService(nowProvider: tester.binding.clock.now);
    addTearDown(noteService.dispose);
    addTearDown(alarmService.dispose);

    await tester.binding.setSurfaceSize(const Size(360, 640));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    final note = noteService.addNote(
      title: 'Meeting Notes With Long Title',
      content: 'Agenda items',
    )!;
    alarmService.addAlarm(
      label: 'Prep',
      scheduledAt: tester.binding.clock.now().add(const Duration(days: 2)),
      noteId: note.id,
      noteTitle: note.title,
    );

    await tester.pumpWidget(
      MyApp(noteService: noteService, alarmService: alarmService),
    );
    await tester.pumpAndSettle();

    // Switch to Grid View on narrow 360px phone and verify zero overflow.
    await tester.tap(find.byIcon(Icons.grid_view_outlined));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);

    // Delete the note -> alarm is hidden in Alarm System.
    await tester.tap(find.byIcon(Icons.delete_outline));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Profile'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Alarm System'));
    await tester.pumpAndSettle();
    expect(find.text('No alarms set'), findsOneWidget);

    // Restore from Recently Deleted -> alarm reappears in Alarm System.
    await tester.pageBack();
    await tester.pumpAndSettle();
    await tester.tap(find.text('Recently Deleted'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Restore'));
    await tester.pumpAndSettle();
    await tester.pageBack();
    await tester.pumpAndSettle();
    await tester.tap(find.text('Alarm System'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Prep'), findsOneWidget);

    // Clean up alarm timer.
    await tester.tap(find.byIcon(Icons.delete_outline));
    await tester.pumpAndSettle();
  });

  test('formatDayLabel handles calendar day boundaries accurately', () {
    final now = DateTime(2026, 3, 9, 10, 0);
    expect(formatDayLabel(DateTime(2026, 3, 9, 23, 59), now: now), 'Today');
    expect(formatDayLabel(DateTime(2026, 3, 8, 10, 0), now: now), 'Yesterday');
    expect(formatDayLabel(DateTime(2026, 3, 10, 0, 1), now: now), 'Tomorrow');
  });
}
