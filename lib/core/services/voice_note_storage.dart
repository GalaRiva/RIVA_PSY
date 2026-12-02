import 'dart:io';

import 'package:path_provider/path_provider.dart';

import '../models/day_event_model.dart';
import '../../presentation/records/records_screen/repository.dart';

/// Where the user's voice notes live and how a stored reference is turned
/// back into a real file.
///
/// Before: `pathToAudio` held an absolute path built as
/// `<documents dir> + <iso date> + .m4a` (no separator, so the file landed
/// NEXT TO the documents folder). An absolute path breaks when the app
/// container moves (iOS restore / reinstall), and the recording "vanishes".
///
/// Now: new recordings go to `<documents>/voice_notes/<name>.m4a` and the
/// model stores only `<name>.m4a`. [resolve] also understands the old
/// absolute form, including re-locating it by file name.
class NewVoiceRecording {
  final String fullPath;
  final String storedName;
  const NewVoiceRecording(this.fullPath, this.storedName);
}

class VoiceNoteStorage {
  VoiceNoteStorage._();

  static const _folder = 'voice_notes';

  static Future<Directory> _dir() async {
    final docs = await getApplicationDocumentsDirectory();
    final dir = Directory('${docs.path}/$_folder');
    if (!await dir.exists()) await dir.create(recursive: true);
    return dir;
  }

  /// Full path to record into, plus the short name to store in the model.
  static Future<NewVoiceRecording> newRecording() async {
    final dir = await _dir();
    final name = 'voice_${DateTime.now().millisecondsSinceEpoch}.m4a';
    return NewVoiceRecording('${dir.path}/$name', name);
  }

  /// Returns an existing file for [stored] or null when it can't be found.
  static Future<File?> resolve(String? stored) async {
    if (stored == null || stored.isEmpty) return null;
    final docs = await getApplicationDocumentsDirectory();
    final name = stored.split('/').last;
    final candidates = <String>[
      if (stored.startsWith('/')) stored, // old absolute path
      '${docs.path}/$_folder/$name', // new location
      '${docs.parent.path}/$name', // old location, re-based after container move
      '${docs.path}/$name',
    ];
    for (final path in candidates) {
      final file = File(path);
      if (await file.exists()) return file;
    }
    return null;
  }

  /// Best-effort delete of the file behind [stored].
  static Future<void> deleteFile(String? stored) async {
    try {
      final file = await resolve(stored);
      if (file != null) await file.delete();
    } catch (_) {}
  }

  /// Deletes the recording of [model] (file and reference) and saves the
  /// diary entry with the reference cleared.
  static Future<void> deleteForEvent(DayEventModel model) async {
    await deleteFile(model.pathToAudio);
    model.pathToAudio = null;
    try {
      final repo = K49Repo();
      final events = await repo.getEvent();
      for (final e in events) {
        if (e.date == model.date) {
          e.pathToAudio = null;
          break;
        }
      }
      await repo.updateEvent(events);
    } catch (_) {}
  }
}
