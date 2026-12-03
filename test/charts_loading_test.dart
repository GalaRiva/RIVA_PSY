import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:hive/hive.dart';
import 'package:riva_psy/presentation/charts/charts_screen/controller.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  // The charts screen calls init() while building and shows a spinner when
  // `loading` is still true at that moment. Nothing rebuilds the spinner later,
  // so the flag must drop before the first await (it once did not, and every
  // chart stayed blank).
  setUpAll(() => Hive.init(Directory.systemTemp.createTempSync('hive_charts').path));

  test('charts stop "loading" as soon as init() is called, without waiting', () async {
    final c = K61Controller();
    expect(c.loading, isTrue);
    final done = c.init().catchError((_) {});
    expect(c.loading, isFalse);
    await done;
  });
}
