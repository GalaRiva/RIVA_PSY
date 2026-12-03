import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:path_provider/path_provider.dart';

import '../../models/audio/audio.dart';
import '../datasource_service.dart';

/// One audio of the catalog as the daily set needs it: where it plays from,
/// how long it is, which emotion group (Firestore `tab`) it belongs to.
class CatalogAudio {
  final String docId;
  final String group;
  final String title;
  final String ruTitle;
  final String url;
  final int durationMs;

  const CatalogAudio({
    required this.docId,
    required this.group,
    required this.title,
    required this.ruTitle,
    required this.url,
    required this.durationMs,
  });

  /// Whole minutes, rounded up, at least 1.
  int get minutes => (durationMs / 60000).ceil().clamp(1, 999);
}

/// Loads the audio catalog once per language and keeps it in memory. Firestore
/// answers from its own cache when the phone is offline. Only the catalog
/// (public content) is read; nothing about the person is sent.
class AudioCatalog {
  static final Map<String, List<CatalogAudio>> _cache = {};
  static const _base = 'https://pub-cd14ca249f1e4d4fbfb07ca99a7efe6d.r2.dev/audio/';

  static Future<List<CatalogAudio>> load(String langCode) async {
    final cached = _cache[langCode];
    if (cached != null && cached.isNotEmpty) return cached;
    final out = <CatalogAudio>[];
    try {
      final snap = await FirebaseFirestore.instance.collection('Audio').get();
      final docs = (await getApplicationDocumentsDirectory()).path;
      for (final d in snap.docs) {
        try {
          final a = Audio.fromJson(d.data());
          final dur = a.localizedDuration(langCode);
          if (dur == null || dur.inSeconds < 20) continue;
          final file = a.localizedFileName(langCode);
          final url = DataSourceService.dataSourceIsRemote()
              ? '$_base$file.${a.format}'
              : '$docs/${a.folder}/$file.${a.format}';
          out.add(CatalogAudio(
            docId: d.id,
            group: a.tab,
            title: a.localizedName(langCode),
            ruTitle: a.name,
            url: url,
            durationMs: dur.inMilliseconds,
          ));
        } catch (_) {}
      }
    } catch (_) {}
    if (out.isNotEmpty) _cache[langCode] = out;
    return out;
  }
}
