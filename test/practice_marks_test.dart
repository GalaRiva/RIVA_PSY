import 'package:flutter_test/flutter_test.dart';
import 'package:riva_psy/core/services/personalization/my_words.dart';
import 'package:riva_psy/core/services/personalization/practice_insights.dart';
import 'package:riva_psy/core/services/personalization/practice_marks.dart';
import 'package:shared_preferences/shared_preferences.dart';

PracticeMark m(String kind, int v, int hour, {String group = '', String key = 'k'}) =>
    PracticeMark(key: key, kind: kind, group: group, minutes: 5, verdict: v, at: DateTime(2026, 12, 2, hour));

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('part of the day', () {
    expect(PartOfDay.of(DateTime(2026, 1, 1, 4, 59)), PartOfDay.night);
    expect(PartOfDay.of(DateTime(2026, 1, 1, 5)), PartOfDay.morning);
    expect(PartOfDay.of(DateTime(2026, 1, 1, 10, 59)), PartOfDay.morning);
    expect(PartOfDay.of(DateTime(2026, 1, 1, 11)), PartOfDay.day);
    expect(PartOfDay.of(DateTime(2026, 1, 1, 17)), PartOfDay.evening);
    expect(PartOfDay.of(DateTime(2026, 1, 1, 23)), PartOfDay.night);
  });

  test('audio key and group come from the url, whatever the language', () {
    final ru = PracticeKeys.fromAudioUrl('https://x.r2.dev/audio/panic/dyhanie.mp3')!;
    final es = PracticeKeys.fromAudioUrl('https://x.r2.dev/audio/es/panic/respiracion.mp3')!;
    expect(ru.group, 'panic');
    expect(es.group, 'panic');
    expect(ru.key, 'panic/dyhanie');
    expect(es.key, 'panic/respiracion');
    expect(PracticeKeys.fromAudioUrl('/data/user/0/app/files/audio/wrath/x.mp3')!.group, 'wrath');
    expect(PracticeKeys.fromAudioUrl('https://x.r2.dev/other/file.mp3'), isNull);
  });

  test('a small sample stays near the middle and old marks weigh less', () {
    expect(PracticeInsights.smoothed([m('breath', 2, 20)]), lessThan(0.8)); // one mark does not look like a trend
    final fresh = [for (var i = 0; i < 3; i++) m('breath', 2, 20)];
    final today = DateTime(2026, 12, 2, 21);
    final later = DateTime(2027, 3, 2);
    expect(PracticeInsights.smoothed(fresh, now: later), lessThan(PracticeInsights.smoothed(fresh, now: today)));
    expect(PracticeInsights.smoothed(fresh, now: later), greaterThan(0.5));
  });

  test('marks are stored on the phone, capped, and can be erased', () async {
    SharedPreferences.setMockInitialValues({});
    await PracticeMarks.add(m('breath', 2, 20));
    await PracticeMarks.add(m('audio', 1, 9, group: 'panic', key: 'panic/a'));
    final all = await PracticeMarks.all();
    expect(all.length, 2);
    expect(all.last.group, 'panic');
    expect(all.last.part, PartOfDay.morning);
    for (var i = 0; i < PracticeMarks.maxMarks + 5; i++) {
      await PracticeMarks.add(m('breath', 2, 20));
    }
    expect((await PracticeMarks.all()).length, PracticeMarks.maxMarks);
    await PracticeMarks.clear();
    expect(await PracticeMarks.all(), isEmpty);
    expect(await PracticeMarks.askEnabled(), isTrue);
    await PracticeMarks.setAskEnabled(false);
    expect(await PracticeMarks.askEnabled(), isFalse);
  });

  test('the word and the state survive storage', () {
    final mark = PracticeMark(
        key: 'k', kind: PracticeKind.audio, verdict: 2, at: DateTime(2026, 12, 2, 20), word: 'туман', hard: 3, energy: 4);
    final back = PracticeMark.fromJson(mark.toJson())!;
    expect([back.word, back.hard, back.energy], ['туман', 3, 4]);
  });

  test('my words: saved on the phone, no duplicates, limits, erase all', () async {
    SharedPreferences.setMockInitialValues({});
    expect(await MyWords.save(' туман ', group: 'lostness'), isNull);
    expect(await MyWords.save('ТУМАН'), WordProblem.exists);
    expect(await MyWords.save('я'), WordProblem.tooShort);
    final list = await MyWords.all();
    expect(list.length, 1);
    expect(list.first.word, 'туман');
    expect(list.first.group, 'lostness');
    // edit keeps the id
    expect(await MyWords.save('густой туман', id: list.first.id), isNull);
    expect((await MyWords.all()).single.word, 'густой туман');
    for (var i = 0; i < MyWords.maxWords + 3; i++) {
      await MyWords.save('слово номер $i');
    }
    expect((await MyWords.all()).length, MyWords.maxWords);
    expect(await MyWords.save('ещё одно слово'), WordProblem.limit);
    expect(MyWords.clean('x' * 40).length, MyWords.maxLength);
    // the context word expires
    PersonalizationContext.setWord('туман', now: DateTime(2026, 12, 2, 10));
    expect(PersonalizationContext.word(now: DateTime(2026, 12, 2, 12)), 'туман');
    expect(PersonalizationContext.word(now: DateTime(2026, 12, 2, 14)), isNull);
    await PracticeMarks.add(PracticeMark(key: 'k', kind: 'audio', verdict: 2, at: DateTime.now()));
    await PersonalizationData.eraseAll();
    expect(await MyWords.all(), isEmpty);
    expect(await PracticeMarks.all(), isEmpty);
  });
}
