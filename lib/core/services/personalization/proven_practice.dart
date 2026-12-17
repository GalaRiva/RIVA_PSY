import '../../user_data/user.dart';
import 'audio_catalog.dart';
import 'practice_log.dart';
import 'practice_marks.dart';
import 'practice_signals.dart';

/// The one audio shown first in «Мне тяжело сейчас»: something calm that this
/// person marked as helpful, or keeps coming back to. Null when there is none.
class ProvenPractice {
  final CatalogAudio audio;

  /// True: marked «Помогло». False: they come back to it.
  final bool helped;
  const ProvenPractice(this.audio, this.helped);

  /// Only calm sections here: whatever helped with anger some evening is not
  /// what to open when a person says they feel bad right now.
  static const calmGroups = ['panic', 'fear2', 'meditation'];

  static ProvenPractice? pick(List<CatalogAudio> catalog, PracticeSignals signals, {bool free = false}) {
    final groups = free ? const ['panic'] : calmGroups;
    ProvenPractice? returned;
    for (final a in catalog) {
      if (!groups.contains(a.group)) continue;
      final key = PracticeKeys.fromAudioUrl(a.url)?.key;
      if (key == null || signals.rejected.contains(key)) continue;
      if (signals.helped.contains(key)) return ProvenPractice(a, true);
      if (signals.returns.contains(key)) returned ??= ProvenPractice(a, false);
    }
    return returned;
  }

  static bool get isFree {
    try {
      return !CurrentUser.tariffIsOrion();
    } catch (_) {
      return false;
    }
  }

  static Future<ProvenPractice?> load(String lang,
      {Future<List<CatalogAudio>> Function(String lang)? catalogLoader}) async {
    final signals = PracticeSignals.from(await PracticeMarks.all(), await PracticeLog.all(), DateTime.now());
    if (signals.helped.isEmpty && signals.returns.isEmpty) return null;
    final catalog = await (catalogLoader ?? AudioCatalog.load)(lang);
    return pick(catalog, signals, free: isFree);
  }
}
