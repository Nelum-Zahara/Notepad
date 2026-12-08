import 'dart:collection';

import 'package:flutter/foundation.dart';

import '../models/note.dart';

/// Manages active and recently deleted notes, notifying listeners on changes.
class NoteService extends ChangeNotifier {
  final List<Note> _notes = [];
  final List<Note> _deletedNotes = [];
  int _nextId = 1;

  /// Active notes ordered from most recently updated to oldest.
  UnmodifiableListView<Note> get notes => UnmodifiableListView(_notes);

  /// Recently deleted notes ordered from most recently deleted to oldest.
  UnmodifiableListView<Note> get deletedNotes =>
      UnmodifiableListView(_deletedNotes);

  /// Creates a new note if either [title] or [content] is non-empty.
  Note? addNote({required String title, required String content}) {
    final trimmedTitle = title.trim();
    final trimmedContent = content.trim();
    if (trimmedTitle.isEmpty && trimmedContent.isEmpty) {
      return null;
    }

    final now = DateTime.now();
    final note = Note(
      id: '${_nextId++}',
      title: trimmedTitle,
      content: trimmedContent,
      createdAt: now,
      updatedAt: now,
    );

    _notes.insert(0, note);
    notifyListeners();
    return note;
  }

  /// Updates an existing note by [id], or moves it to recently deleted if empty.
  void updateNote({
    required String id,
    required String title,
    required String content,
  }) {
    final index = _notes.indexWhere((note) => note.id == id);
    if (index == -1) return;

    final trimmedTitle = title.trim();
    final trimmedContent = content.trim();
    if (trimmedTitle.isEmpty && trimmedContent.isEmpty) {
      deleteNote(id);
      return;
    }

    final updated = _notes[index].copyWith(
      title: trimmedTitle,
      content: trimmedContent,
      updatedAt: DateTime.now(),
    );

    // Move the updated note to the top so the list stays sorted by updatedAt.
    _notes.removeAt(index);
    _notes.insert(0, updated);
    notifyListeners();
  }

  /// Moves the note with [id] to the recently deleted list.
  void deleteNote(String id) {
    final index = _notes.indexWhere((note) => note.id == id);
    if (index == -1) return;

    final removed = _notes.removeAt(index);
    _deletedNotes.insert(0, removed.copyWith(deletedAt: DateTime.now()));
    notifyListeners();
  }

  /// Restores a recently deleted note back to active notes.
  void restoreNote(String id) {
    final index = _deletedNotes.indexWhere((note) => note.id == id);
    if (index == -1) return;

    final restored = _deletedNotes.removeAt(index).copyWith(
          clearDeletedAt: true,
        );
    _notes.add(restored);
    _notes.sort((a, b) => b.updatedAt.compareTo(a.updatedAt));
    notifyListeners();
  }

  /// Permanently removes a note from the recently deleted list.
  void permanentlyDeleteNote(String id) {
    final removedCount = _deletedNotes.length;
    _deletedNotes.removeWhere((note) => note.id == id);
    if (_deletedNotes.length != removedCount) {
      notifyListeners();
    }
  }

  /// Permanently removes all notes from the recently deleted list.
  void emptyTrash() {
    if (_deletedNotes.isEmpty) return;
    _deletedNotes.clear();
    notifyListeners();
  }
}
