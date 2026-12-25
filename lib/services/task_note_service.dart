import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:hive/hive.dart';
import 'package:path_provider/path_provider.dart';
import 'package:uuid/uuid.dart';

import '../models/learning_note.dart';
import '../utils/app_clock.dart';
import 'hive_service.dart';

/// One note plus the quest it came from, for the notes timeline.
typedef TaskNoteEntry = ({
  String questId,
  String title,
  String emoji,
  LearningNote note,
});

/// Notes written when a quest is finished ("what did you do?"). They live in
/// their own Hive box so the Quest model does not need a schema change: each
/// quest id maps to `{title, emoji, notes: List<LearningNote>}`.
///
/// This is a singleton rather than a Provider because the note sheet is opened
/// from several places (quest detail, notes timeline) and nothing else in the
/// app needs to inject it.
class TaskNoteService extends ChangeNotifier {
  TaskNoteService._();

  static final TaskNoteService instance = TaskNoteService._();

  final _uuid = const Uuid();

  /// Null when the box has not been opened yet, so callers degrade to "no
  /// notes" instead of throwing.
  Box? get _box {
    try {
      return HiveService.taskNotesBox;
    } catch (_) {
      return null;
    }
  }

  /// The stored entry for [questId], or null when it has no notes yet.
  ({String title, String emoji, List<LearningNote> notes})? _entry(
      String questId) {
    final box = _box;
    if (box == null) return null;
    final raw = box.get(questId);
    if (raw is! Map) return null;
    final rawNotes = raw['notes'];
    final notes = <LearningNote>[];
    if (rawNotes is List) {
      for (final n in rawNotes) {
        if (n is LearningNote) notes.add(n);
      }
    }
    return (
      title: (raw['title'] as String?) ?? 'Quest',
      emoji: (raw['emoji'] as String?) ?? '',
      notes: notes,
    );
  }

  /// Notes for one quest, newest first.
  List<LearningNote> notesFor(String questId) {
    final entry = _entry(questId);
    if (entry == null) return const [];
    final notes = [...entry.notes]
      ..sort((a, b) => b.date.compareTo(a.date));
    return notes;
  }

  bool hasNotes(String questId) => notesFor(questId).isNotEmpty;

  /// Every quest note in the app, newest first.
  List<TaskNoteEntry> allNotes() {
    final out = <TaskNoteEntry>[];
    final box = _box;
    if (box == null) return out;
    for (final key in box.keys) {
      final questId = key.toString();
      final entry = _entry(questId);
      if (entry == null) continue;
      for (final note in entry.notes) {
        out.add((
          questId: questId,
          title: entry.title,
          emoji: entry.emoji,
          note: note,
        ));
      }
    }
    out.sort((a, b) => b.note.date.compareTo(a.note.date));
    return out;
  }

  /// Saves a new note for [questId]. Returns null when there is nothing to
  /// save (no text, no photo and no link).
  Future<LearningNote?> add({
    required String questId,
    required String title,
    required String emoji,
    required String text,
    String? pickedImagePath,
    String? linkUrl,
  }) async {
    final trimmed = text.trim();
    final link = _normalizeLink(linkUrl);
    if (trimmed.isEmpty && pickedImagePath == null && link == null) {
      return null;
    }
    final note = LearningNote(
      text: trimmed,
      date: AppClock.now(),
      id: _uuid.v4(),
      imagePath: pickedImagePath == null
          ? null
          : await _copyImageToPermanentStorage(pickedImagePath),
      linkUrl: link,
    );
    final box = _box;
    if (box == null) return null;
    final existing = _entry(questId);
    await box.put(questId, {
      'title': title,
      'emoji': emoji,
      'notes': [...?existing?.notes, note],
    });
    notifyListeners();
    return note;
  }

  /// Edits a note's text, link and photo in place. Passing [removeImage] or
  /// [removeLink] clears that attachment.
  Future<void> update(
    String questId,
    String noteId, {
    required String text,
    String? pickedImagePath,
    bool removeImage = false,
    String? linkUrl,
    bool removeLink = false,
  }) async {
    final box = _box;
    if (box == null) return;
    final entry = _entry(questId);
    if (entry == null) return;
    final index = entry.notes.indexWhere((n) => n.id == noteId);
    if (index == -1) return;
    final note = entry.notes[index];

    note.text = text.trim();
    if (removeImage) {
      note.imagePath = null;
    } else if (pickedImagePath != null) {
      final permanentPath = await _copyImageToPermanentStorage(pickedImagePath);
      if (permanentPath != null) note.imagePath = permanentPath;
    }
    if (removeLink) {
      note.linkUrl = null;
    } else {
      note.linkUrl = _normalizeLink(linkUrl);
    }

    await box.put(questId, {
      'title': entry.title,
      'emoji': entry.emoji,
      'notes': entry.notes,
    });
    notifyListeners();
  }

  Future<void> delete(String questId, String noteId) async {
    final box = _box;
    if (box == null) return;
    final entry = _entry(questId);
    if (entry == null) return;
    final remaining =
        entry.notes.where((n) => n.id != noteId).toList(growable: false);
    if (remaining.isEmpty) {
      await box.delete(questId);
    } else {
      await box.put(questId, {
        'title': entry.title,
        'emoji': entry.emoji,
        'notes': remaining,
      });
    }
    notifyListeners();
  }

  /// Called when a quest is deleted, so its notes do not linger.
  Future<void> deleteAllFor(String questId) async {
    final box = _box;
    if (box == null || !box.containsKey(questId)) return;
    await box.delete(questId);
    notifyListeners();
  }

  /// How many notes were written in the current calendar month.
  int countThisMonth() {
    final now = AppClock.now();
    return allNotes()
        .where((e) => e.note.date.year == now.year && e.note.date.month == now.month)
        .length;
  }

  Future<String?> _copyImageToPermanentStorage(String sourcePath) async {
    try {
      final sourceFile = File(sourcePath);
      if (!await sourceFile.exists()) return null;
      final docsDir = await getApplicationDocumentsDirectory();
      final notesDir = Directory('${docsDir.path}/note_images');
      if (!await notesDir.exists()) {
        await notesDir.create(recursive: true);
      }
      final ext = sourcePath.contains('.') ? sourcePath.split('.').last : 'jpg';
      final destPath = '${notesDir.path}/${_uuid.v4()}.$ext';
      await sourceFile.copy(destPath);
      return destPath;
    } catch (_) {
      return null;
    }
  }

  String? _normalizeLink(String? raw) {
    final trimmed = raw?.trim();
    if (trimmed == null || trimmed.isEmpty) return null;
    if (trimmed.startsWith('http://') || trimmed.startsWith('https://')) {
      return trimmed;
    }
    return 'https://$trimmed';
  }
}
