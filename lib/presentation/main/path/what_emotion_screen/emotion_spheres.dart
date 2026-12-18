import 'package:flutter/material.dart';
import 'package:riva_psy/core/models/event_model.dart';
import 'package:riva_psy/widgets/emotion_color_blob.dart';
import 'package:riva_psy/widgets/sphere_defs.dart';
import 'package:riva_psy/widgets/sphere_picker.dart';
import 'package:easy_localization/easy_localization.dart';

/// Id of the group that holds the emotions the person added themselves.
const emotionMineGroup = mineSphere;

// The page wash of a family is its own colour, thinned out.
Color _wash(Color c) => Color.lerp(const Color(0xFFF9FAFA), c, 0.26)!;

/// Representative emotion of each family: its colour names the family.
const _negativeHeads = ['anger_rage', 'disgust', 'fear', 'shame', 'suspicion', 'sadness', 'apathy'];
const _positiveHeads = ['joy', 'love', 'harmony', 'trust', 'respect', 'anticipation2', 'pride'];

SphereGroup _group(String id, String title, Color colour, List<EventModel> items) =>
    SphereGroup(id: id, title: title, tint: _wash(colour), dot: colour, items: items);

/// Negative (number 1) and positive (number 2) emotions in the 7 colour
/// families they already had; whatever the person added goes to «Мои эмоции».
List<SphereGroup> emotionFamilies(List<EventModel> items, int number) {
  final negative = number == 1;
  final heads = negative ? _negativeHeads : _positiveHeads;
  final byFamily = List.generate(7, (_) => <EventModel>[]);
  final mine = <EventModel>[];
  for (final e in items) {
    final i = negative ? negativeEmotionFamilyIndex(e.key ?? '') : positiveEmotionFamilyIndex(e.key ?? '');
    (i == null ? mine : byFamily[i]).add(e);
  }
  final out = <SphereGroup>[];
  for (var i = 0; i < 7; i++) {
    if (byFamily[i].isEmpty) continue;
    final head = heads[i];
    final colour = emotionBlobColor(head, negative ? EmotionMood.negative : EmotionMood.positive);
    out.add(_group('fam$i', '${negative ? 'emo_neg_' : 'emo_pos_'}${i + 1}'.tr(), colour, byFamily[i]));
  }
  if (mine.isNotEmpty) out.add(_mineGroup(mine, negative ? EmotionMood.negative : EmotionMood.positive));
  return out;
}

SphereGroup _mineGroup(List<EventModel> mine, EmotionMood mood) => SphereGroup(
    id: emotionMineGroup,
    title: 'emo_mine'.tr(),
    tint: const Color(0xFFEFF0F0),
    dot: const Color(0xFFA0A7AB),
    items: mine);

// The neutral emotions come in pairs (a concept with a «+» and a «-» side).
// Concept numbers are those of neutralConceptSortKey.
const _neutralGroups = <List<int>>[
  [0, 1, 2, 10, 9], // doubt, surprise, indifference, curiosity, nostalgia
  [3, 4, 5, 6, 7, 8], // thrill, euphoria, agitation, nervousness, excitement, impatience
  [11, 12, 13, 14, 15], // embarrassment, adoration, compassion, empathy, sympathy
];
const _neutralHeads = ['surprise_positive', 'impatience_positive', 'sympathy_+'];

/// Neutral emotions (number 3) in three groups of pairs, «+» before «-».
List<SphereGroup> neutralFamilies(List<EventModel> items) {
  final byGroup = List.generate(3, (_) => <EventModel>[]);
  final mine = <EventModel>[];
  for (final e in items) {
    final concept = neutralConceptSortKey(e.key ?? '');
    final g = _neutralGroups.indexWhere((l) => l.contains(concept));
    (e.key == null || g < 0 ? mine : byGroup[g]).add(e);
  }
  final out = <SphereGroup>[];
  for (var g = 0; g < 3; g++) {
    final list = byGroup[g];
    if (list.isEmpty) continue;
    list.sort((a, b) {
      final ca = _neutralGroups[g].indexOf(neutralConceptSortKey(a.key!));
      final cb = _neutralGroups[g].indexOf(neutralConceptSortKey(b.key!));
      if (ca != cb) return ca.compareTo(cb);
      return (a.isNeutralPositive ? 0 : 1).compareTo(b.isNeutralPositive ? 0 : 1);
    });
    out.add(_group('neu$g', 'emo_neu_${g + 1}'.tr(), emotionBlobColor(_neutralHeads[g], EmotionMood.positive), list));
  }
  if (mine.isNotEmpty) out.add(_mineGroup(mine, EmotionMood.positive));
  return out;
}

/// Groups for the given tab number (1 negative, 2 positive, 3 neutral).
List<SphereGroup> emotionSpheres(List<EventModel> items, int number) =>
    number == 3 ? neutralFamilies(items) : emotionFamilies(items, number);

/// The emotion's own colour for its capsule.
Color emotionCapsuleColor(EventModel e, int number) {
  if (number == 3) {
    return emotionBlobColor(e.identity, e.isNeutralPositive ? EmotionMood.positive : EmotionMood.negative);
  }
  return emotionBlobColor(e.identity, number == 1 ? EmotionMood.negative : EmotionMood.positive);
}
