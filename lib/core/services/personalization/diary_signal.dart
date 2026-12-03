import '../../models/day_event_model.dart';

/// What the person's own diary says about the last days, turned into audio
/// groups. It is read from this phone's diary only, never sent anywhere, and
/// used only to order the daily set when the person did not name an emotion.
class DiarySignal {
  /// diary emotion key -> audio group (Firestore `tab`).
  static const Map<String, String> groupOf = {
    // wrath
    'anger_rage': 'wrath', 'hate': 'wrath', 'wrath': 'wrath', 'irritation': 'wrath', 'annoyance': 'wrath',
    'outrage': 'wrath', 'outrage2': 'wrath', 'contempt': 'wrath', 'cruelty': 'wrath',
    // resentment
    'resentment': 'resentment', 'bitterness': 'resentment', 'jealousy': 'resentment',
    // panic
    'horror': 'panic', 'desperation': 'panic', 'agitation': 'panic',
    // fear
    'fear': 'fear2', 'fear2': 'fear2', 'anxiety': 'fear2', 'worry': 'fear2', 'suspicion': 'fear2',
    'apprehension': 'fear2', 'doom': 'fear2',
    // sorrow
    'sadness': 'sorrow', 'sorrow': 'sorrow', 'melancholy': 'sorrow', 'melancholia': 'sorrow', 'grief': 'sorrow',
    'regret': 'sorrow', 'regret2': 'sorrow', 'desolation': 'sorrow', 'disheartenment': 'sorrow',
    'disappointment': 'sorrow', 'pity': 'sorrow',
    // guilt and shame
    'guilt': 'guilt', 'shame': 'guilt', 'shame2': 'guilt', 'unworthiness': 'guilt', 'humiliation': 'guilt',
    'shyness': 'guilt',
    // loneliness
    'loneliness': 'loneliness', 'abandonment': 'loneliness', 'detachment': 'loneliness',
    // lostness
    'lostness': 'lostness', 'confusion': 'lostness', 'confusion2': 'lostness', 'bewilderment': 'lostness',
    'bewilderment2': 'lostness', 'helplessness': 'lostness', 'powerlessness': 'lostness',
    // uncertainty
    'uncertainty': 'uncertainty', 'distrust': 'uncertainty', 'envy': 'uncertainty', 'vulnerability': 'uncertainty',
    // laziness and apathy
    'laziness': 'laziness', 'apathy': 'laziness', 'prostration': 'laziness',
    // disgust
    'disgust': 'disgust', 'repulsion': 'disgust', 'antipathy': 'disgust', 'disgust_disappointment': 'disgust',
  };

  /// Weight per audio group from the negative diary entries of the last
  /// [days] days: stronger and more recent entries count more. Values are
  /// scaled so the strongest group is 1.0; an empty map when there is nothing.
  static Map<String, double> recentGroups(List<DayEventModel> events, DateTime now, {int days = 7}) {
    final raw = <String, double>{};
    for (final e in events) {
      final at = e.date;
      if (at == null || e.emotionInDayEvent != EmotionInDayEvent.NEGATIVE) continue;
      final age = now.difference(at);
      if (age.isNegative || age > Duration(days: days)) continue;
      final decay = 1.0 / (1 + age.inHours / 24.0); // today 1.0, yesterday 0.5, ...
      final intensity = (e.emotionIntensity.clamp(1, 10)) / 10.0;
      for (final em in e.whatEmotion ?? const []) {
        final g = groupOf[em.identity];
        if (g == null) continue;
        raw[g] = (raw[g] ?? 0) + decay * intensity;
      }
    }
    if (raw.isEmpty) return {};
    final top = raw.values.reduce((a, b) => a > b ? a : b);
    return raw.map((k, v) => MapEntry(k, v / top));
  }
}
