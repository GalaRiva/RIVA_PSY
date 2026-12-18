/// Where the "three days without complaints" challenge stands today.
class SuperQuestState {
  /// Days in a row that are marked (today included if it is marked).
  final int streak;
  final bool doneToday;

  /// A gap was found when the card opened, so the count started over.
  final bool brokeOff;
  final bool loaded;

  const SuperQuestState({this.streak = 0, this.doneToday = false, this.brokeOff = false, this.loaded = false});

  static const days = 3;
  bool get completed => streak >= days;

  /// The day the person is on now, 1..3.
  int get currentDay => (doneToday ? streak : streak + 1).clamp(1, days);
}
