import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:riva_psy/core/models/day_event_model.dart';
import 'package:riva_psy/core/models/event_model.dart';
import 'package:riva_psy/presentation/charts/charts_screen/models/report_model.dart';

import 'layout_harness.dart';

// The PDF of the SMER records that people print and take to a psychologist:
// long entries must fit into the cells, and the table must reach the page.

DayEventModel _entry(int i, {bool long = false}) {
  final words = 'Я заметила, что после разговора с начальником у меня напряглись плечи и стало трудно дышать, '
      'потом я долго прокручивала в голове, что надо было ответить иначе, и не могла сосредоточиться на работе. ';
  return DayEventModel.defaultModel.copyWith(
    date: DateTime(2026, 12, 1 + i % 28),
    whatHappened: EventModel('Разговор на работе', ''),
    whereHappened: EventModel('Офис', ''),
    whoDidItHappen: EventModel('Начальник', ''),
    whatEmotion: [EventModel('Тревога', ''), EventModel('Раздражение', '')],
    emotionIntensity: 7,
    whatIDo: long ? words * 3 : 'Вышла пройтись, выпила воды.',
    firstThoughts: long ? words * 4 : 'Я не справляюсь.',
  );
}

void main() {
  setUpAll(setUpLayout);

  testWidgets('long entries get a PDF', (tester) async {
    final events = [for (var i = 0; i < 14; i++) _entry(i, long: i % 3 == 0)];
    final bytes = await tester.runAsync(() => ReportModel().makePdf(events));
    expect(bytes, isNotNull);
    expect(bytes!.length, greaterThan(1000));
    final dir = Platform.environment['REPORT_PDF'];
    if (dir != null) File('$dir/report.pdf').writeAsBytesSync(bytes);
  });
}
