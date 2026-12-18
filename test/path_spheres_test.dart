import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:riva_psy/core/models/day_event_model.dart';
import 'package:riva_psy/core/models/event_model.dart';
import 'package:riva_psy/presentation/main/path/add_emotion_screen/k24_page.dart';
import 'package:riva_psy/presentation/main/path/what_emotion_screen/controller.dart';
import 'package:riva_psy/presentation/main/path/what_emotion_screen/emotion_spheres.dart';
import 'package:riva_psy/presentation/main/path/what_emotion_screen/k27_screen.dart';
import 'package:riva_psy/presentation/main/path/what_emotion_screen/repository.dart';
import 'package:riva_psy/presentation/main/path/what_happened_screen/controller.dart';
import 'package:riva_psy/presentation/main/path/what_happened_screen/event_spheres.dart';
import 'package:riva_psy/presentation/main/path/what_happened_screen/k22_screen.dart';
import 'package:riva_psy/presentation/main/path/what_happened_screen/repository.dart';
import 'package:riva_psy/presentation/main/path/with_who_happened_screen/controller.dart';
import 'package:riva_psy/presentation/main/path/with_who_happened_screen/k26_screen.dart';
import 'package:riva_psy/presentation/main/path/with_who_happened_screen/people_spheres.dart';
import 'package:riva_psy/presentation/main/path/with_who_happened_screen/repository.dart';

import 'layout_harness.dart';

// The same capsule pages for «Что произошло», «С кем», and the emotions
// (palette first, colour families inside), plus the plain «add your own» page.

const _langs = ['ru', 'en', 'es'];

Future<List<EventModel>> _events() async => K22Repo().standartEventList;
Future<List<EventModel>> _people() async => K26Repo().standartEventList;
Future<List<EventModel>> _emotions(int n) async {
  final r = K27Repo();
  return List.of(n == 1 ? r.standardEventListOne : n == 2 ? r.standardEventListTwo : r.standardEventListThree);
}

/// Opens the sheet of a family tile.
Future<void> _openFam(WidgetTester tester, String id) async {
  final f = find.byKey(ValueKey('fam_$id'), skipOffstage: false);
  await tester.ensureVisible(f);
  await tester.pumpAndSettle();
  await tester.tap(f);
  await tester.pumpAndSettle();
}

/// Closes an open sheet with a tap on the dimmed part.
Future<void> _closeSheet(WidgetTester tester) async {
  await tester.tapAt(const Offset(8, 8));
  await tester.pumpAndSettle();
}

void main() {
  setUpAll(setUpLayout);
  tearDown(Get.reset);

  group('grouping', () {
    testWidgets('every standard situation and person lands in exactly one sphere', (tester) async {
      await show(tester, const SizedBox(), 'ru', 1.0);
      for (final c in [
        [await _events(), eventSpheres, eventMineSphere],
        [await _people(), peopleSpheres, peopleMineSphere],
      ]) {
        final all = c[0] as List<EventModel>;
        final groups = (c[1] as Function)(all) as List;
        final ids = [for (final g in groups) ...g.items.map((e) => e.identity)];
        expect(ids.length, all.length);
        expect(ids.toSet().length, all.length);
        expect(groups.any((g) => g.id == c[2]), isFalse);
      }
    });

    testWidgets('the 7 negative and 7 positive families hold every standard emotion', (tester) async {
      await show(tester, const SizedBox(), 'ru', 1.0);
      for (final n in [1, 2]) {
        final all = await _emotions(n);
        final groups = emotionSpheres(all, n);
        expect(groups.length, 7, reason: 'palette $n');
        expect(groups.any((g) => g.id == emotionMineGroup), isFalse);
        expect([for (final g in groups) ...g.items].length, all.length);
      }
    });

    testWidgets('neutral pairs sit together, «+» before «-», nothing is left out', (tester) async {
      await show(tester, const SizedBox(), 'ru', 1.0);
      final all = await _emotions(3);
      final groups = emotionSpheres(all, 3);
      expect(groups.length, 3);
      expect([for (final g in groups) ...g.items].length, all.length);
      for (final g in groups) {
        for (var i = 0; i + 1 < g.items.length; i += 2) {
          expect(g.items[i].isNeutralPositive, isTrue, reason: g.items[i].identity);
          expect(g.items[i + 1].isNeutralNegative, isTrue, reason: g.items[i + 1].identity);
        }
      }
    });

    testWidgets('own emotions, situations and people go to the last group', (tester) async {
      await show(tester, const SizedBox(), 'ru', 1.0);
      final own = EventModel('Моё чувство', '');
      expect(emotionSpheres([...await _emotions(1), own], 1).last.id, emotionMineGroup);
      expect(eventSpheres([...await _events(), own]).last.id, eventMineSphere);
      expect(peopleSpheres([...await _people(), own]).last.id, peopleMineSphere);
    });
  });

  group('situation and person screens', () {
    testWidgets('«Что произошло»: asks for a choice, then goes on with it', (tester) async {
      final c = Get.put(K22Controller(loader: _events));
      String? got;
      await show(tester, K22Screen(onSave: (e) => got = e.whatHappened?.identity), 'ru', 1.0);
      await tester.tap(find.text('ДАЛЕЕ'));
      await tester.pump();
      expect(got, isNull);
      await tester.tap(find.byKey(const ValueKey('sp_item_sleep')));
      await tester.pump();
      expect(c.whatHappened?.identity, 'sleep');
      await tester.tap(find.text('ДАЛЕЕ'));
      await tester.pump();
      expect(got, 'sleep');
    });

    testWidgets('«С кем»: asks for a choice, then goes on with it', (tester) async {
      final c = Get.put(K26Controller(loader: _people));
      String? got;
      await show(tester, K26Screen(onSave: (e) => got = e.whoDidItHappen?.identity), 'ru', 1.0);
      await tester.tap(find.byKey(const ValueKey('sp_item_myself')));
      await tester.pump();
      expect(c.whoDidHappen?.identity, 'myself');
      await tester.tap(find.text('ДАЛЕЕ'));
      await tester.pump();
      expect(got, 'myself');
    });

    for (final lang in _langs) {
      for (final scale in [1.0, 1.3]) {
        testWidgets('no overflow ($lang, x$scale)', (tester) async {
          Get.put(K22Controller(loader: _events));
          await show(tester, K22Screen(), lang, scale);
          for (final g in eventSpheres(await _events())) {
            await tester.ensureVisible(find.byKey(ValueKey('sp_item_${g.items.last.identity}'), skipOffstage: false));
            await tester.pumpAndSettle();
          }
          expect(tester.takeException(), isNull);
          Get.reset();
          Get.put(K26Controller(loader: _people));
          await show(tester, K26Screen(), lang, scale);
          for (final g in peopleSpheres(await _people())) {
            await tester.ensureVisible(find.byKey(ValueKey('sp_item_${g.items.last.identity}'), skipOffstage: false));
            await tester.pumpAndSettle();
          }
          expect(tester.takeException(), isNull);
        });
      }
    }
  });

  group('emotion screen', () {
    Future<void> open(WidgetTester tester, Widget screen, [String lang = 'ru', double scale = 1.0]) async {
      Get.put(K27Controller(loader: _emotions));
      await show(tester, screen, lang, scale);
      await tester.pumpAndSettle();
    }

    testWidgets('three palettes, never mixed: switching clears the choice', (tester) async {
      await open(tester, K27Screen());
      final c = Get.find<K27Controller>();
      expect(find.text('Негативные'), findsOneWidget);
      expect(find.text('Позитивные'), findsOneWidget);
      expect(find.text('Нейтральные'), findsOneWidget);
      await _openFam(tester, 'fam5');
      await tester.tap(find.byKey(const ValueKey('sp_item_sadness')));
      await tester.pumpAndSettle();
      expect(c.emotion?.identity, 'sadness');
      expect(find.byKey(const ValueKey('fam_chosen_fam5')), findsOneWidget, reason: 'the tile shows the chosen word');
      expect(find.byKey(const ValueKey('fam_sheet')), findsNothing, reason: 'the sheet closed itself');
      await tester.tap(find.byKey(const ValueKey('pal_2')));
      await tester.pumpAndSettle();
      expect(c.currentTab, 2);
      expect(c.emotion, isNull, reason: 'a negative choice must not follow into positive');
      expect(find.byKey(const ValueKey('fam_chosen_fam5')), findsNothing);
      expect(find.byKey(const ValueKey('fam_fam0')), findsOneWidget);
    });

    testWidgets('continue gives the category, the chosen emotion and the rest of its palette', (tester) async {
      DayEventModel? saved;
      List<EventModel>? rest;
      EmotionInDayEvent? cat;
      await open(tester, K27Screen(onSave: (e, list, category) {
        saved = e;
        rest = list;
        cat = category;
      }));
      await tester.tap(find.byKey(const ValueKey('pal_2')));
      await tester.pumpAndSettle();
      await _openFam(tester, 'fam0');
      await tester.tap(find.byKey(const ValueKey('sp_item_joy')));
      await tester.pumpAndSettle();
      await tester.tap(find.text('ДАЛЕЕ'));
      await tester.pumpAndSettle();
      expect(cat, EmotionInDayEvent.POSITIVE);
      expect(saved?.whatEmotion?.single.identity, 'joy');
      expect(rest!.any((e) => e.identity == 'joy'), isFalse);
      expect(rest!.length, (await _emotions(2)).length - 1);
    });

    testWidgets('nothing chosen: a hint, no way forward', (tester) async {
      var called = false;
      await open(tester, K27Screen(onSave: (e, l, c) => called = true));
      await tester.tap(find.text('ДАЛЕЕ'));
      await tester.pump();
      expect(called, isFalse);
      expect(find.text('Выберете эмоцию или создайте новую'), findsOneWidget);
    });

    testWidgets('where only positive and neutral are wanted: two palettes, starts at positive', (tester) async {
      EmotionInDayEvent? cat;
      await open(
          tester,
          K27Screen(
              emotionsTypes: [EmotionInDayEvent.POSITIVE, EmotionInDayEvent.NEUTRAL],
              onSave: (e, l, c) => cat = c));
      expect(find.text('Негативные'), findsNothing);
      expect(find.byKey(const ValueKey('fam_fam0')), findsOneWidget);
      await tester.tap(find.byKey(const ValueKey('pal_3')));
      await tester.pumpAndSettle();
      await _openFam(tester, 'neu0');
      expect(find.byKey(const ValueKey('sp_item_doubt_positive')), findsOneWidget);
      expect(find.byKey(const ValueKey('sp_item_doubt_negative')), findsNothing);
      await tester.tap(find.byKey(const ValueKey('sp_item_doubt_positive')));
      await tester.pumpAndSettle();
      await tester.tap(find.text('ДАЛЕЕ'));
      await tester.pumpAndSettle();
      expect(cat, EmotionInDayEvent.NEUTRAL);
    });

    for (final lang in _langs) {
      for (final scale in [1.0, 1.3]) {
        testWidgets('no overflow in every palette and family ($lang, x$scale)', (tester) async {
          await open(tester, K27Screen(), lang, scale);
          for (final n in [1, 2, 3]) {
            await tester.tap(find.byKey(ValueKey('pal_$n')));
            await tester.pumpAndSettle();
            for (final g in emotionSpheres(await _emotions(n), n)) {
              await _openFam(tester, g.id);
              expect(tester.takeException(), isNull, reason: g.id);
              await _closeSheet(tester);
            }
          }
          expect(tester.takeException(), isNull);
        });
      }
    }
  });

  group('add your own', () {
    Widget host(void Function(Object?) got) => Builder(
          builder: (context) => Scaffold(
            body: Center(
              child: TextButton(
                onPressed: () async => got(await Navigator.push(
                    context,
                    MaterialPageRoute(
                        settings: const RouteSettings(arguments: {'initialValue': '', 'title': 'Добавить место'}),
                        builder: (_) => K24Page()))),
                child: const Text('open'),
              ),
            ),
          ),
        );

    testWidgets('no pictures, the button is on the screen at once, and adds a named entry', (tester) async {
      Object? result = 'unset';
      await show(tester, host((r) => result = r), 'ru', 1.0);
      await tester.tap(find.text('open'));
      await tester.pumpAndSettle();
      expect(find.text('Добавить место'), findsOneWidget);
      expect(find.byType(Image), findsNothing);
      final button = find.text('ДОБАВИТЬ');
      expect(button, findsOneWidget);
      final screen = tester.view.physicalSize / tester.view.devicePixelRatio;
      expect(tester.getBottomLeft(button).dy, lessThan(screen.height), reason: 'visible without scrolling');
      // Empty name: stays, with a hint.
      await tester.tap(button);
      await tester.pump();
      expect(result, 'unset');
      expect(find.text('Введите название'), findsWidgets);
      await tester.enterText(find.byKey(const ValueKey('own_name')), '  Бабушкина дача ');
      await tester.tap(button);
      await tester.pumpAndSettle();
      expect(result, isA<EventModel>());
      final made = result as EventModel;
      expect(made.name, 'Бабушкина дача');
      expect(made.svgPath, '');
      expect(made.key, isNull);
    });
  });

  group('pictures (for looking at)', () {
    Future<void> shot(WidgetTester tester, GlobalKey key, String name) async {
      final boundary = key.currentContext!.findRenderObject() as RenderRepaintBoundary;
      final img = await tester.runAsync(() => boundary.toImage(pixelRatio: 1.0));
      final bytes = await tester.runAsync(() => img!.toByteData(format: ui.ImageByteFormat.png));
      final dir = Platform.environment['SPHERE_SHOTS'];
      if (dir != null) File('$dir/$name.png').writeAsBytesSync(bytes!.buffer.asUint8List());
    }

    Future<void> shotAll(WidgetTester tester, String name) async {
      final layer = tester.binding.renderViews.first.debugLayer! as OffsetLayer;
      final img = await tester.runAsync(() => layer.toImage(Offset.zero & const Size(1080, 2400), pixelRatio: 1.0 / 3));
      final bytes = await tester.runAsync(() => img!.toByteData(format: ui.ImageByteFormat.png));
      final dir = Platform.environment['SPHERE_SHOTS'];
      if (dir != null) File('$dir/$name.png').writeAsBytesSync(bytes!.buffer.asUint8List());
    }

    testWidgets('emotions, people, situations, own', (tester) async {
      final key = GlobalKey();
      Get.put(K27Controller(loader: _emotions));
      await show(tester, RepaintBoundary(key: key, child: K27Screen()), 'ru', 1.0);
      await tester.pumpAndSettle();
      await shotAll(tester, 'emo_ru_tiles');
      await _openFam(tester, 'fam2');
      await shotAll(tester, 'emo_ru_sheet');
      await tester.tap(find.byKey(const ValueKey('sp_item_anxiety')));
      await tester.pumpAndSettle();
      await shotAll(tester, 'emo_ru_chosen');
      await tester.tap(find.byKey(const ValueKey('pal_3')));
      await tester.pumpAndSettle();
      await _openFam(tester, 'neu2');
      await shotAll(tester, 'emo_ru_neutral_sheet');
      await _closeSheet(tester);
      Get.reset();
      Get.put(K26Controller(loader: _people));
      await show(tester, RepaintBoundary(key: key, child: K26Screen()), 'ru', 1.0);
      await shot(tester, key, 'who_ru');
      await tester.drag(find.byType(CustomScrollView), const Offset(0, -450));
      await tester.pumpAndSettle();
      await shot(tester, key, 'who_ru_scrolled');
      Get.reset();
      Get.put(K22Controller(loader: _events));
      await show(tester, RepaintBoundary(key: key, child: K22Screen()), 'ru', 1.0);
      await shot(tester, key, 'what_ru');
    }, skip: Platform.environment['SPHERE_SHOTS'] == null);
  });
}
