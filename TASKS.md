# Project Tasks & Progress Record

## Completed Tasks
- [x] **Clean Starter Setup**: Replaced default Flutter counter template in `lib/main.dart` with a clean Notepad foundation.
- [x] **Multi-File Architecture**: Organized the codebase into `models/`, `screens/`, `services/`, `theme/`, `utils/`, and `widgets/`.
- [x] **Notes with Title, Content & Timestamps**:
  - Created `Note` model (`createdAt`, `updatedAt`, `deletedAt`) in `lib/models/note.dart`.
  - Created `NoteService` (`ChangeNotifier`) in `lib/services/note_service.dart` for creating, updating, and sorting notes.
  - Built `NoteEditorScreen` with separate title and body fields, `Edited ...` timestamp, and live character count.
  - Added readable date/time helpers in `lib/utils/date_formatter.dart`.
- [x] **Material 3 UI & Layout**:
  - Added light and dark themes (`AppTheme.light`, `AppTheme.dark`) in `lib/theme/app_theme.dart`, including `navigationBarTheme`.
  - Styled `NotepadHomeScreen` with empty state, note cards (with Edit, Delete, and linked alarm indicators), note count badge, and List/Grid view toggle.
  - Updated `NoteEditorScreen` with separate header & writing sheet cards, word/char/edited chips, and bottom-right **Save** FAB.
- [x] **3-Tab Footer Navigation (`Notes`, `To Do`, `Profile`)**:
  - Added Material 3 `NavigationBar` footer in `NotepadHomeScreen` with `IndexedStack` state preservation and live pending-task & active-alarm badges.
  - Integrated `TaskRecordsView` in the **To Do** tab and `ProfileMenuView` in the **Profile** tab with workspace overview cards (`Saved Notes`, `Pending`, `Done`).
- [x] **Recently Deleted (Trash)**:
  - Updated `NoteService` to move deleted notes to `deletedNotes` instead of discarding immediately, with Undo snackbar support.
  - Built `RecentlyDeletedScreen` (`lib/screens/recently_deleted_screen.dart`) with Restore, Delete Forever, and Empty Trash confirmation.
- [x] **Alarm System & Alarm Editing**:
  - Created `NoteAlarm` model (`lib/models/note_alarm.dart`) and `AlarmService` (`lib/services/alarm_service.dart`) with in-app timer scheduling, editing (`updateAlarm`), toggle, test ring, snooze (5 min), and dismiss.
  - Built `AlarmsScreen` (`lib/screens/alarms_screen.dart`) with create/edit alarm sheet (`showAlarmFormSheet`), new-note `"Set an Alarm?"` confirmation prompt, and inline alarm editing inside `NoteEditorScreen`.
  - Wired global ringing alarm `AlertDialog` in `lib/main.dart`.
- [x] **Task Records & Alarm-Linked Notes in To Do**:
  - Created `TaskRecord` model (`lib/models/task_record.dart`) and `TaskService` (`lib/services/task_service.dart`).
  - Built `TaskRecordsView` / `TaskRecordsScreen` (`lib/screens/task_records_screen.dart`) to add tasks, automatically show alarm-linked notes in both **Notes** and **To Do** tabs, mark tasks/note-alarms complete, and clear completed items.
- [x] **Automated Tests & Analysis**:
  - Added widget tests in `test/widget_test.dart` covering note CRUD + Edit button + view toggle, Recently Deleted restore/delete, Alarm System schedule/edit/ring/dismiss/delete, footer tab navigation, editor delete + Undo, new-note alarm prompt, and inline alarm editing inside Edit Note.

---

## Tasks To Be Done (Upcoming)
- [ ] **Local Persistent Storage**: Save active notes, recently deleted notes, and alarms locally (e.g., `shared_preferences` or `sqflite` / `hive`) so data persists after app restart.
- [ ] **Search & Filter Notes**: Add a search bar on `NotepadHomeScreen` to search notes by title or content.
- [ ] **Background OS Notifications for Alarms**: Integrate platform local notifications (e.g., `flutter_local_notifications`) so alarms fire even when the app is closed or backgrounded.
- [ ] **Auto-Purge for Recently Deleted**: Automatically remove deleted notes older than 30 days and display remaining retention days in `RecentlyDeletedScreen`.
- [ ] **Note Organization**: Add pin/favorite notes, color labels, or folders/tags.
- [ ] **Repeating Alarms & Custom Snooze**: Support daily/weekly repeating alarms and configurable snooze duration.
- [ ] **Backup, Export & Share**: Export notes as `.txt` / `.md` or share via OS share sheet.
- [ ] **Profile Customization**: Allow editing profile name/avatar and selecting light/dark/system theme manually from the Profile menu.
