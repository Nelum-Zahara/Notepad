# Notepad

A clean, modern Notepad application built with Flutter and Material 3.

## Features
- **3-Tab Navigation Footer**: Bottom `NavigationBar` with **Notes**, **To Do**, and **Profile** tabs, live badge counts, and preserved tab state.
- **Notes Management**: Create, view, edit (via card tap or **Edit** button), and delete notes with separate title/body cards, live word & character counts, and bottom-right **Save** button.
- **Timestamps**: Automatic `createdAt`, `updatedAt`, and `deletedAt` tracking with readable relative dates (`Today`, `Yesterday`, `Tomorrow`, or calendar date).
- **Material 3 UI**: Warm paper-inspired light and dark themes (`ThemeMode.system`), note count badges, and a **List / Grid** view toggle.
- **To Do Tab**: Track tasks to be done, automatically view alarm-linked notes with their scheduled times, and manage completed items with **Clear Done** support.
- **Profile Tab**: Workspace overview cards (**Saved Notes**, **Pending**, **Done**) plus quick access to **Recently Deleted**, **Alarm System**, and **Task Records**.
- **Recently Deleted**: Soft-delete notes into trash (with Undo snackbar), restore them back to Notes, permanently delete individual notes, or empty the trash.
- **Alarm System**: New-note alarm prompt (`Set an Alarm?`), create/edit alarms from **Alarm System** or inside **Edit Note**, schedule reminders (date/time pickers or quick presets), link notes, preview ring, and snooze (5 min) or dismiss ringing alarms.

## Project Structure
```text
lib/
├── main.dart                           # App entry point, themes, and ringing alarm dialog
├── models/
│   ├── note.dart                       # Note data model with timestamps
│   ├── note_alarm.dart                 # Alarm/reminder model
│   └── task_record.dart                # Task record model (to-do & completed)
├── screens/
│   ├── notepad_home_screen.dart        # Notes list/grid, empty state, and FAB
│   ├── note_editor_screen.dart         # Note title/body editor and character count
│   ├── recently_deleted_screen.dart    # Trash screen with restore & permanent delete
│   ├── alarms_screen.dart              # Alarm list and new alarm bottom sheet
│   └── task_records_screen.dart        # To-do and completed tasks tracker
├── services/
│   ├── note_service.dart               # In-memory active & deleted notes state
│   ├── alarm_service.dart              # In-app alarm scheduling, ring, snooze, dismiss
│   └── task_service.dart               # In-memory task records state
├── theme/
│   └── app_theme.dart                  # Light & dark Material 3 themes
├── utils/
│   └── date_formatter.dart             # Clock time, day label, and timestamp formatting
└── widgets/
    └── profile_menu_sheet.dart         # Profile menu modal bottom sheet
test/
└── widget_test.dart                    # Widget tests for notes, trash, alarms, and tasks
```

## Getting Started
1. Install dependencies:
   ```bash
   flutter pub get
   ```
2. Run static analysis and tests:
   ```bash
   flutter analyze
   flutter test
   ```
3. Run the app:
   ```bash
   flutter run
   ```

## Project Progress
See [TASKS.md](TASKS.md) for a full record of completed tasks and upcoming work.
