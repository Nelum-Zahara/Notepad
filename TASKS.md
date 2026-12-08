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
  - Added light and dark themes (`AppTheme.light`, `AppTheme.dark`) in `lib/theme/app_theme.dart`.
  - Styled `NotepadHomeScreen` with empty state, note cards, note count badge, and List/Grid view toggle.
- [x] **Profile Menu**:
  - Added profile icon in `NotepadHomeScreen` AppBar opening `showProfileMenuSheet` (`lib/widgets/profile_menu_sheet.dart`) with workspace counts and 3 menu entries: Recently Deleted, Alarm System, and Task Records.
- [x] **Recently Deleted (Trash)**:
  - Updated `NoteService` to move deleted notes to `deletedNotes` instead of discarding immediately.
  - Built `RecentlyDeletedScreen` (`lib/screens/recently_deleted_screen.dart`) with Restore, Delete Forever, and Empty Trash confirmation.
- [x] **Alarm System**:
  - Created `NoteAlarm` model (`lib/models/note_alarm.dart`) and `AlarmService` (`lib/services/alarm_service.dart`) with in-app timer scheduling, toggle, test ring, snooze (5 min), and dismiss.
  - Built `AlarmsScreen` (`lib/screens/alarms_screen.dart`) with add-alarm sheet (date/time pickers, quick presets, and optional note linking).
  - Wired global ringing alarm `AlertDialog` in `lib/main.dart`.
- [x] **Task Records (In-App Completed & To-Do)**:
  - Created `TaskRecord` model (`lib/models/task_record.dart`) and `TaskService` (`lib/services/task_service.dart`).
  - Built `TaskRecordsScreen` (`lib/screens/task_records_screen.dart`) inside the Profile menu to add tasks, view To Be Done vs Completed counts, mark tasks complete with timestamps, and clear completed items.
- [x] **Automated Tests & Analysis**:
  - Added widget tests in `test/widget_test.dart` covering note CRUD + view toggle, Recently Deleted restore/delete, Alarm System schedule/ring/dismiss/delete, and Task Records add/complete/clear.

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
