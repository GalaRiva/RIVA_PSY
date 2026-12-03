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

  test('nothing is said before enough marks, and never from a thin sample', () {
    final marks = [m('breath', 2, 20), m('breath', 2, 20), m('audio', 0, 20), m('audio', 0, 20)];
    expect(PracticeInsights.build(marks), isEmpty); // 2 marks each: too few
    expect(PracticeInsights.smoothed([m('breath', 2, 20)]), lessThan(0.8)); // one mark does not look like a trend
  });

  test('evening: breathing helps clearly more than audio', () {
    final marks = [
      for (var i = 0; i < 3; i++) m('breath', 2, 20),
      m('audio', 0, 20), m('audio', 1, 20), m('audio', 0, 20),
      // a morning with no clear difference
      for (var i = 0; i < 3; i++) m('breath', 1, 8),
      for (var i = 0; i < 3; i++) m('audio', 1, 8),
    ];
    final r = PracticeInsights.build(marks);
    expect(r.where((i) => i.type == 'kind_in_part').length, 1);
    final i = r.firstWhere((i) => i.type == 'kind_in_part');
    expect(i.part, PartOfDay.evening);
    expect(i.what, PracticeKind.breath);
  });

  test('a group that keeps helping is named, one that does not is not', () {
    final marks = [
      for (var i = 0; i < 4; i++) m('audio', 2, 12, group: 'panic'),
      for (var i = 0; i < 4; i++) m('audio', 0, 12, group: 'wrath'),
    ];
    final r = PracticeInsights.build(marks).where((i) => i.type == 'group_overall').toList();
    expect(r.map((i) => i.what), ['panic']);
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

  test('what helps when it is one of the person\'s own words', () {
    PracticeMark w(String kind, int v, String word, {String group = ''}) => PracticeMark(
        key: 'k', kind: kind, group: group, verdict: v, at: DateTime(2026, 12, 2, 20), word: word);
    final marks = [
      for (var i = 0; i < 3; i++) w('audio', 2, 'туман', group: 'lostness'),
      w('audio', 0, 'буря', group: 'wrath'), // too little for «буря»
      for (var i = 0; i < 3; i++) w('breath', 2, 'ватные ноги'),
      for (var i = 0; i < 3; i++) w('audio', 0, 'ватные ноги', group: 'panic'),
    ];
    final r = PracticeInsights.build(marks);
    final g = r.firstWhere((i) => i.type == 'word_group');
    expect([g.word, g.what], ['туман', 'lostness']);
    final k = r.firstWhere((i) => i.type == 'word_kind');
    expect([k.word, k.what], ['ватные ноги', PracticeKind.breath]);
    expect(r.where((i) => i.word == 'буря'), isEmpty);
    // the word survives storage
    expect(PracticeMark.fromJson(marks.first.toJson())!.word, 'туман');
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
