import '../../models/body_parts_model.dart';
import '../../models/day_event_model.dart';
import '../../models/event_model.dart';
import '../../../presentation/main/path/what_body_parts_screen/k32_model.dart';
import 'for_you_engine.dart';
import 'practice_log.dart';

// Made-up histories, one per rule, for the review screen (debug) and the
// tests. Nothing here touches the person's data.

class ForYouSample {
  /// What this history is, for the reviewer.
  final String title;

  /// The rule it is meant to trigger, in plain words.
  final String rule;
  final ForYouType expected;
  final ForYouInput input;
  const ForYouSample(this.title, this.rule, this.expected, this.input);
}

class ForYouSamples {
  /// A negative entry [ago] days before [now].
  static DayEventModel entry(
    DateTime now,
    int ago, {
    String emotion = 'resentment',
    int hour = 14,
    int feel = 5,
    int intensity = 5,
    bool negative = true,
    String? happened,
    String? body,
    bool workedOut = false,
  }) {
    final day = DateTime(now.year, now.month, now.day - ago, hour, 10);
    return DayEventModel(
      date: day,
      howDoYouFeel: feel,
      emotionIntensity: intensity,
      workingOut: workedOut,
      emotionInDayEvent: negative ? EmotionInDayEvent.NEGATIVE : EmotionInDayEvent.POSITIVE,
      whatEmotion: [EventModel(emotion, '', emotion)],
      whatHappened: happened == null ? null : EventModel(happened, '', happened),
      whatBodyParts: body == null
          ? null
          : [
              K32Model(
                  BodyPartsModel(bodyPart: 'throat', whatHurts: [body], key: 'throat', whatHurtsKeys: [body]), body)
            ],
    );
  }

  /// Quiet filler entries so that a history has other things in it too.
  static List<DayEventModel> filler(DateTime now, List<int> agos) =>
      [for (final a in agos) entry(now, a, emotion: 'joy', negative: false, hour: 9)];

  static PracticeEvent audio(DateTime now, int ago, String group) => PracticeEvent(
      key: '$group/sample', kind: 'audio', group: group, completed: true, at: DateTime(now.year, now.month, now.day - ago, 19));

  static List<ForYouSample> all(DateTime now) {
    ForYouInput input({
      List<DayEventModel> events = const [],
      List<PracticeEvent> log = const [],
      OpenStep? step,
    }) =>
        ForYouInput(now: now, events: events, log: log, openStep: step);

    return [
      ForYouSample('Вчера практика про обиду', '1-2 дня после практики с темой', ForYouType.practiceFollow,
          input(log: [audio(now, 1, 'resentment')])),
      ForYouSample(
          'Позавчера очень тяжёлая запись',
          'Общее состояние 3 и ниже или сила 8-9, без разбора, 1-2 дня назад',
          ForYouType.entryFollow,
          input(events: [entry(now, 2, emotion: 'anxiety', feel: 2)])),
      ForYouSample('Начатый шаг программы', 'Открыт 1-7 дней назад и не закончен', ForYouType.unfinished,
          input(step: OpenStep('return_to_self', 'step_1', DateTime(now.year, now.month, now.day - 3)))),
      ForYouSample(
          'Тяжёлые две недели',
          '8 и больше тяжёлых дней из 14: упоминание специалиста',
          ForYouType.safety,
          input(events: [for (var i = 0; i < 9; i++) entry(now, i, emotion: 'sadness', feel: 2)])),
      ForYouSample(
          'Повтор темы за две недели',
          'С 8-го дня: 4 разных дня за 14, хотя бы по одному в каждой неделе',
          ForYouType.obsRepeat,
          input(events: [for (final a in [0, 4, 8, 11]) entry(now, a)])),
      ForYouSample(
          'Тема и время суток',
          '4 дня, большинство записей темы в это время и заметно чаще обычного',
          ForYouType.obsPart,
          input(events: [
            for (final a in [1, 4, 8, 11]) entry(now, a, emotion: 'anxiety', hour: 20),
            ...filler(now, [0, 2, 3, 5, 9, 10]),
          ])),
      ForYouSample(
          'Тема и событие',
          '4 дня рядом с одним и тем же «что случилось» (людей не берём)',
          ForYouType.obsContext,
          input(events: [
            for (final a in [1, 4, 8, 11]) entry(now, a, emotion: 'irritation', happened: 'work'),
            ...filler(now, [0, 2, 3, 5, 9, 10]),
          ])),
      ForYouSample(
          'Тема и ощущение в теле',
          '4 дня с одним и тем же выбранным ощущением',
          ForYouType.obsBody,
          input(events: [
            for (final a in [1, 4, 8, 11]) entry(now, a, emotion: 'fear', body: 'lump_in_throat'),
            ...filler(now, [0, 2, 3, 5, 9, 10]),
          ])),
      ForYouSample(
          'Тема и день недели',
          'С 22-го дня: 4 раза в один день недели, и это заметно чаще обычного',
          ForYouType.obsWeekday,
          input(events: [
            for (final a in [1, 8, 15, 22]) entry(now, a, emotion: 'loneliness'),
            ...filler(now, [2, 3, 4, 5, 6, 9, 10, 11, 12, 16, 18, 24]),
          ])),
      ForYouSample(
          'Стало реже',
          'С 42-го дня: сравниваем две части по 21 дню',
          ForYouType.obsRarer,
          input(events: [
            for (var a = 22; a < 42; a += 2) entry(now, a),
            ...filler(now, [for (var a = 0; a < 20; a += 2) a]),
            entry(now, 41, emotion: 'joy', negative: false),
          ])),
      ForYouSample(
          'Стало чаще',
          'С 42-го дня: тема стала заметно чаще, чем в прошлые 3 недели',
          ForYouType.obsMore,
          input(events: [
            // Spread over different weekdays so the weekday rule stays quiet.
            for (final a in [3, 5, 13, 15, 17, 19]) entry(now, a),
            ...filler(now, [1, 7, 9, 11]),
            ...filler(now, [for (var a = 23; a < 42; a += 2) a]),
            entry(now, 41, emotion: 'joy', negative: false),
          ])),
    ];
  }
}
