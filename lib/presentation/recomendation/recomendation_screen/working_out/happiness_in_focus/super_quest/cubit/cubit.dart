import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:riva_psy/presentation/recomendation/recomendation_screen/working_out/happiness_in_focus/super_quest/cubit/state.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// "Three days without complaints". The marked days are kept as dates; the
/// count is worked out from them, so it cannot drift: days in a row ending
/// today (or yesterday, while today is still open). A missed day starts it
/// over, without a word of blame.
class SuperQuestCubit extends Cubit<SuperQuestState> {
  static const _key = 'superQuestDays';

  final Future<SharedPreferences> Function() _prefs;
  final DateTime Function() _now;
  final Set<String> _days = {};

  SuperQuestCubit({Future<SharedPreferences> Function()? prefs, DateTime Function()? now})
      : _prefs = prefs ?? (() => SharedPreferences.getInstance()),
        _now = now ?? (() => DateTime.now()),
        super(const SuperQuestState()) {
    _load();
  }

  static String dayKey(DateTime d) =>
      '${d.year.toString().padLeft(4, '0')}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

  DateTime get _today {
    final n = _now();
    return DateTime(n.year, n.month, n.day);
  }

  SuperQuestState _compute({bool brokeOff = false}) {
    final today = _today;
    final doneToday = _days.contains(dayKey(today));
    var cursor = doneToday ? today : DateTime(today.year, today.month, today.day - 1);
    var streak = 0;
    while (_days.contains(dayKey(cursor))) {
      streak++;
      cursor = DateTime(cursor.year, cursor.month, cursor.day - 1);
    }
    return SuperQuestState(streak: streak, doneToday: doneToday, brokeOff: brokeOff, loaded: true);
  }

  Future<void> _load() async {
    final prefs = await _prefs();
    _days
      ..clear()
      ..addAll(prefs.getStringList(_key) ?? const []);
    final s = _compute();
    if (_days.isNotEmpty && s.streak == 0) {
      // The last marked day is older than yesterday: start over.
      _days.clear();
      await prefs.remove(_key);
      emit(_compute(brokeOff: true));
      return;
    }
    emit(s);
  }

  Future<void> _save() async {
    final prefs = await _prefs();
    await prefs.setStringList(_key, _days.toList()..sort());
  }

  /// "No complaints today".
  Future<void> markToday() async {
    if (state.completed) return;
    _days.add(dayKey(_today));
    emit(_compute());
    await _save();
  }

  /// Takes today's mark back.
  Future<void> unmarkToday() async {
    _days.remove(dayKey(_today));
    emit(_compute());
    await _save();
  }

  Future<void> restart() async {
    _days.clear();
    emit(_compute());
    final prefs = await _prefs();
    await prefs.remove(_key);
  }

  /// The challenge is finished and acknowledged: ready for a new round.
  Future<void> complete() => restart();
}
