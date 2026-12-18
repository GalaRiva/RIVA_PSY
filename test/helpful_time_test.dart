import 'package:flutter_test/flutter_test.dart';
import 'package:riva_psy/core/services/personalization/helpful_time.dart';
import 'package:riva_psy/core/services/personalization/practice_marks.dart';
import 'package:shared_preferences/shared_preferences.dart';

// "A reminder at a time that works": only from the person's own marks, only
// when one time of day is clearly ahead, never at night, never without a tap.

final _now = DateTime(2026, 12, 20, 12);

PracticeMark _m(int hour, int verdict, {int daysAgo = 1}) => PracticeMark(
    key: 'k$hour$verdict$daysAgo',
    kind: PracticeKind.audio,
    verdict: verdict,
    at: DateTime(2026, 12, 20 - daysAgo, hour, 15));

List<PracticeMark> _many(int hour, int verdict, int n) => [for (var i = 0; i < n; i++) _m(hour, verdict, daysAgo: 1 + i)];

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('which time of day', () {
    test('nothing without marks, or with marks from one part of the day only', () {
      expect(HelpfulTime.find([], now: _now), isNull);
      expect(HelpfulTime.find(_many(20, PracticeVerdict.helped, 9), now: _now), isNull);
    });

    test('too few marks in a part do not count for or against it', () {
      final marks = [..._many(20, PracticeVerdict.helped, 4), ..._many(9, PracticeVerdict.no, 2)];
      expect(HelpfulTime.find(marks, now: _now), isNull);
    });

    test('evening that helps clearly more than the morning: the evening, 19:30', () {
      final marks = [..._many(20, PracticeVerdict.helped, 5), ..._many(9, PracticeVerdict.no, 4)];
      final t = HelpfulTime.find(marks, now: _now)!;
      expect([t.part, t.hour, t.minute], [PartOfDay.evening, 19, 30]);
    });

    test('morning and day get their own times', () {
      final m = HelpfulTime.find([..._many(8, PracticeVerdict.helped, 5), ..._many(20, PracticeVerdict.no, 4)], now: _now)!;
      expect([m.part, m.hour, m.minute], [PartOfDay.morning, 8, 30]);
      final d = HelpfulTime.find([..._many(14, PracticeVerdict.helped, 5), ..._many(20, PracticeVerdict.no, 4)], now: _now)!;
      expect([d.part, d.hour, d.minute], [PartOfDay.day, 13, 30]);
    });

    test('no clear lead, no offer', () {
      final marks = [..._many(20, PracticeVerdict.helped, 5), ..._many(9, PracticeVerdict.helped, 5)];
      expect(HelpfulTime.find(marks, now: _now), isNull);
      // both parts meh: the best is still not good enough
      final meh = [..._many(20, PracticeVerdict.some, 5), ..._many(9, PracticeVerdict.no, 5)];
      expect(HelpfulTime.find(meh, now: _now), isNull);
    });

    test('the night is a comparison only: it is never the time offered', () {
      final marks = [..._many(1, PracticeVerdict.helped, 6), ..._many(20, PracticeVerdict.no, 4)];
      expect(HelpfulTime.find(marks, now: _now), isNull);
      // but a night that does badly lets a good evening stand out
      final other = [..._many(1, PracticeVerdict.no, 5), ..._many(20, PracticeVerdict.helped, 5)];
      expect(HelpfulTime.find(other, now: _now)!.part, PartOfDay.evening);
    });
  });

  group('the reminder', () {
    setUp(() => SharedPreferences.setMockInitialValues({}));

    test('off until the person switches it on', () async {
      final r = await HelpfulReminder.load();
      expect(r.on, isFalse);
      expect(HelpfulReminder.isOnIn(await SharedPreferences.getInstance()), isFalse);
    });

    test('on: scheduled with the given time and text, then remembered', () async {
      int? h, m;
      String? title, body;
      final ok = await HelpfulReminder.enable(
          hour: 19,
          minute: 30,
          part: PartOfDay.evening,
          title: 'T',
          body: 'B',
          scheduler: (hh, mm, t, b) async {
            h = hh;
            m = mm;
            title = t;
            body = b;
            return true;
          });
      expect(ok, isTrue);
      expect([h, m, title, body], [19, 30, 'T', 'B']);
      final r = await HelpfulReminder.load();
      expect([r.on, r.hour, r.minute, r.part], [true, 19, 30, PartOfDay.evening]);
      expect(HelpfulReminder.isOnIn(await SharedPreferences.getInstance()), isTrue);
    });

    test('not allowed by the phone: nothing is saved', () async {
      final ok = await HelpfulReminder.enable(
          hour: 19, minute: 30, part: PartOfDay.evening, title: 'T', body: 'B', scheduler: (a, b, c, d) async => false);
      expect(ok, isFalse);
      expect((await HelpfulReminder.load()).on, isFalse);
    });

    test('off: cancelled and forgotten, even when the plugin is missing', () async {
      await HelpfulReminder.enable(
          hour: 8, minute: 0, part: PartOfDay.morning, title: 'T', body: 'B', scheduler: (a, b, c, d) async => true);
      var cancelled = false;
      await HelpfulReminder.disable(canceller: () async => cancelled = true);
      expect(cancelled, isTrue);
      expect((await HelpfulReminder.load()).on, isFalse);
      await HelpfulReminder.enable(
          hour: 8, minute: 0, part: PartOfDay.morning, title: 'T', body: 'B', scheduler: (a, b, c, d) async => true);
      await HelpfulReminder.disable(canceller: () async => throw StateError('no plugin'));
      expect((await HelpfulReminder.load()).on, isFalse);
    });

    test('a broken saved value reads as off', () async {
      SharedPreferences.setMockInitialValues({'pers_time_reminder_v1': '{"on":true,"h":99,"m":1}'});
      expect((await HelpfulReminder.load()).on, isFalse);
      SharedPreferences.setMockInitialValues({'pers_time_reminder_v1': 'not json'});
      expect((await HelpfulReminder.load()).on, isFalse);
    });
  });
}
