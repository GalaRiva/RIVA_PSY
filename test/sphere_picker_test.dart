import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:riva_psy/core/models/event_model.dart';
import 'package:riva_psy/presentation/main/path/where_happened_screen/controller.dart';
import 'package:riva_psy/presentation/main/path/where_happened_screen/k25_screen.dart';
import 'package:riva_psy/presentation/main/path/where_happened_screen/place_spheres.dart';
import 'package:riva_psy/presentation/main/path/where_happened_screen/repository.dart';
import 'package:riva_psy/widgets/sphere_picker.dart';

import 'layout_harness.dart';

// The sphere picker (the new «Где произошло?» screen): spheres swipe sideways,
// a magnifier searches all of them, a dashed capsule adds your own, and a
// chosen item can be told from the strip.

const _langs = ['ru', 'en', 'es'];

Future<List<EventModel>> _standard() async => K25Repo().standartEventList;

Widget _picker({
  required List<SphereGroup> groups,
  String? selected,
  required void Function(EventModel) onSelect,
  VoidCallback? onAdd,
  String? focus,
}) =>
    Scaffold(
      body: SpherePicker(
        groups: groups,
        selectedId: selected,
        onSelect: onSelect,
        onAdd: onAdd,
        focusGroupId: focus,
        searchHint: 'Найти место',
        addLabel: 'Своё',
        emptyText: 'Место не найдено',
      ),
    );

void main() {
  setUpAll(setUpLayout);

  group('placeSpheres', () {
    testWidgets('every standard place lands in exactly one sphere, none in «mine»', (tester) async {
      await show(tester, const SizedBox(), 'ru', 1.0);
      final all = await _standard();
      final spheres = placeSpheres(all);
      final ids = [for (final g in spheres) ...g.items.map((e) => e.identity)];
      expect(ids.length, all.length);
      expect(ids.toSet().length, all.length);
      expect(spheres.any((g) => g.id == placeMineSphere), isFalse);
      expect(spheres.map((g) => g.id), ['home', 'road', 'work', 'leisure', 'shops', 'online', 'health']);
    });

    testWidgets('the order is fixed, whatever the order of the box', (tester) async {
      await show(tester, const SizedBox(), 'ru', 1.0);
      final all = await _standard();
      final a = placeSpheres(all);
      final b = placeSpheres(all.reversed.toList());
      expect([for (final g in a) g.items.map((e) => e.identity).toList()],
          [for (final g in b) g.items.map((e) => e.identity).toList()]);
    });

    testWidgets('own places (no key, or an unknown key) go to the last sphere', (tester) async {
      await show(tester, const SizedBox(), 'ru', 1.0);
      final all = await _standard();
      final own = EventModel('Бабушкин огород', '');
      final odd = EventModel('Старое', '', 'removed_long_ago');
      final spheres = placeSpheres([...all, own, odd]);
      expect(spheres.last.id, placeMineSphere);
      expect(spheres.last.items.map((e) => e.identity), ['Бабушкин огород', 'removed_long_ago']);
    });
  });

  group('SpherePicker', () {
    Future<List<SphereGroup>> groups(WidgetTester tester, [List<EventModel> extra = const []]) async {
      await show(tester, const SizedBox(), 'ru', 1.0);
      return placeSpheres([...await _standard(), ...extra]);
    }

    Future<void> tapItem(WidgetTester tester, String id) async {
      final f = find.byKey(ValueKey('sp_item_$id'), skipOffstage: false);
      await tester.ensureVisible(f);
      await tester.pumpAndSettle();
      await tester.tap(f);
      await tester.pump();
    }

    testWidgets('all spheres are on one page, each under its own name; a tap reports the place', (tester) async {
      final g = await groups(tester);
      EventModel? got;
      await show(tester, _picker(groups: g, onSelect: (e) => got = e), 'ru', 1.0);
      for (final s in g) {
        expect(find.byKey(ValueKey('sp_sec_${s.id}'), skipOffstage: false), findsOneWidget, reason: s.id);
      }
      expect(find.descendant(of: find.byKey(const ValueKey('sp_sec_home')), matching: find.text('Дом')), findsOneWidget);
      await tapItem(tester, 'car');
      expect(got?.identity, 'car');
    });

    testWidgets('a name stays at the top while its block is in view', (tester) async {
      final tall = SphereGroup(
          id: 'tall',
          title: 'Длинная',
          tint: const Color(0xFFEEEEEE),
          dot: Colors.grey,
          items: [for (var i = 0; i < 40; i++) EventModel('Слово номер $i', '', 'w$i')]);
      final short = SphereGroup(
          id: 'short', title: 'Короткая', tint: const Color(0xFFEEEEEE), dot: Colors.grey, items: [EventModel('Раз', '', 'one')]);
      await show(tester, _picker(groups: [tall, short], onSelect: (_) {}), 'ru', 1.0);
      final viewportTop = tester.getTopLeft(find.byType(CustomScrollView)).dy;
      final first = tester.getTopLeft(find.byKey(const ValueKey('sp_item_w0'))).dy;
      await tester.drag(find.byType(CustomScrollView), const Offset(0, -300));
      await tester.pumpAndSettle();
      expect(tester.getTopLeft(find.byKey(const ValueKey('sp_sec_tall'))).dy, closeTo(viewportTop, 1), reason: 'the name stays');
      expect(tester.getTopLeft(find.byKey(const ValueKey('sp_item_w0'), skipOffstage: false)).dy, lessThan(first - 200),
          reason: 'while the capsules move on under it');
    });

    testWidgets('the sphere holding the choice is marked with a check', (tester) async {
      final g = await groups(tester);
      await show(tester, _picker(groups: g, selected: 'car', onSelect: (_) {}), 'ru', 1.0);
      expect(find.descendant(of: find.byKey(const ValueKey('sp_sec_road')), matching: find.byIcon(Icons.check_rounded)), findsOneWidget);
      expect(find.descendant(of: find.byKey(const ValueKey('sp_sec_home')), matching: find.byIcon(Icons.check_rounded)), findsNothing);
    });

    testWidgets('search is always there, looks through all spheres, and is cleared with the cross', (tester) async {
      final g = await groups(tester);
      EventModel? got;
      await show(tester, _picker(groups: g, onSelect: (e) => got = e, onAdd: () {}), 'ru', 1.0);
      await tester.enterText(find.byKey(const ValueKey('sp_query')), 'кафе');
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('sp_item_cafe')), findsOneWidget);
      expect(find.byKey(const ValueKey('sp_item_home')), findsNothing);
      await tester.tap(find.byKey(const ValueKey('sp_item_cafe')));
      expect(got?.identity, 'cafe');
      await tester.enterText(find.byKey(const ValueKey('sp_query')), 'такого места нет');
      await tester.pumpAndSettle();
      expect(find.text('Место не найдено'), findsOneWidget);
      expect(find.byKey(const ValueKey('sp_add')), findsOneWidget, reason: 'the person can add it right there');
      await tester.tap(find.byKey(const ValueKey('sp_search_close')));
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('sp_sec_home')), findsOneWidget);
      expect(find.byKey(const ValueKey('sp_item_home')), findsOneWidget);
    });

    testWidgets('the dashed capsule opens the add flow, and is absent without one', (tester) async {
      final g = await groups(tester);
      var added = 0;
      await show(tester, _picker(groups: g, onSelect: (_) {}, onAdd: () => added++), 'ru', 1.0);
      final f = find.byKey(const ValueKey('sp_add'), skipOffstage: false);
      await tester.ensureVisible(f);
      await tester.pumpAndSettle();
      await tester.tap(f);
      expect(added, 1);
      await show(tester, _picker(groups: g, onSelect: (_) {}), 'ru', 1.0);
      expect(find.byKey(const ValueKey('sp_add')), findsNothing);
    });

    double screenH(WidgetTester tester) => tester.view.physicalSize.height / tester.view.devicePixelRatio;

    testWidgets('opens scrolled to the sphere that holds the choice', (tester) async {
      final own = EventModel('Бабушкин огород', '');
      final g = await groups(tester, [own]);
      await show(tester, _picker(groups: g, selected: 'Бабушкин огород', onSelect: (_) {}), 'ru', 1.0);
      await tester.pumpAndSettle();
      final y = tester.getTopLeft(find.byKey(const ValueKey('sp_item_Бабушкин огород'))).dy;
      expect(y, greaterThan(0));
      expect(y, lessThan(screenH(tester)), reason: 'on the screen at once');
    });

    testWidgets('scrolls to «my places» when told to', (tester) async {
      final own = EventModel('Бабушкин огород', '');
      final g = await groups(tester, [own]);
      await show(tester, _picker(groups: g, onSelect: (_) {}), 'ru', 1.0);
      await show(tester, _picker(groups: g, focus: placeMineSphere, onSelect: (_) {}), 'ru', 1.0);
      await tester.pumpAndSettle();
      final y = tester.getTopLeft(find.byKey(const ValueKey('sp_item_Бабушкин огород'))).dy;
      expect(y, greaterThan(0));
      expect(y, lessThan(screenH(tester)));
    });

    for (final lang in _langs) {
      for (final scale in [1.0, 1.3]) {
        testWidgets('no overflow in every sphere ($lang, x$scale)', (tester) async {
          await show(tester, const SizedBox(), lang, scale);
          final all = await _standard();
          final g = placeSpheres(all);
          await show(tester, _picker(groups: g, selected: 'car', onSelect: (_) {}, onAdd: () {}), lang, scale);
          for (final s in g) {
            await tester.ensureVisible(find.byKey(ValueKey('sp_item_${s.items.last.identity}'), skipOffstage: false));
            await tester.pumpAndSettle();
            expect(tester.takeException(), isNull, reason: s.id);
          }
        });
      }
    }
  });

  group('K25Screen', () {
    tearDown(Get.reset);

    testWidgets('the screen asks for a place, then goes on with the chosen one', (tester) async {
      final c = Get.put(K25Controller(loader: _standard));
      DayEventModelProbe? probe;
      await show(tester, const SizedBox(), 'ru', 1.0);
      await show(
          tester,
          K25Screen(onSave: (e) => probe = DayEventModelProbe(e.whereHappened?.identity)),
          'ru',
          1.0);
      await tester.tap(find.text('ДАЛЕЕ'));
      await tester.pump();
      expect(probe, isNull, reason: 'nothing chosen yet');
      expect(find.text('Выберете место или создайте новое'), findsOneWidget);
      await tester.tap(find.byKey(const ValueKey('sp_item_home')));
      await tester.pump();
      expect(c.whereHappened?.identity, 'home');
      await tester.tap(find.text('ДАЛЕЕ'));
      await tester.pump();
      expect(probe?.where, 'home');
    });

    Future<void> shot(WidgetTester tester, GlobalKey key, String name) async {
      final boundary = key.currentContext!.findRenderObject() as RenderRepaintBoundary;
      final img = await tester.runAsync(() => boundary.toImage(pixelRatio: 1.0));
      final bytes = await tester.runAsync(() => img!.toByteData(format: ui.ImageByteFormat.png));
      final dir = Platform.environment['SPHERE_SHOTS'];
      if (dir != null) File('$dir/$name.png').writeAsBytesSync(bytes!.buffer.asUint8List());
    }

    testWidgets('pictures of the screen (for looking at)', (tester) async {
      Get.put(K25Controller(loader: _standard));
      final key = GlobalKey();
      await show(tester, RepaintBoundary(key: key, child: K25Screen()), 'ru', 1.0);
      await tester.ensureVisible(find.byKey(const ValueKey('sp_item_cafe'), skipOffstage: false));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('sp_item_cafe')));
      await tester.pumpAndSettle();
      await shot(tester, key, 'where_ru_leisure');
      await tester.enterText(find.byKey(const ValueKey('sp_query')), 'об');
      await tester.pumpAndSettle();
      await shot(tester, key, 'where_ru_search');
    });

    testWidgets('picture, Spanish, large text', (tester) async {
      Get.put(K25Controller(loader: _standard));
      final key = GlobalKey();
      await show(tester, RepaintBoundary(key: key, child: K25Screen()), 'es', 1.3);
      await tester.ensureVisible(find.byKey(const ValueKey('sp_item_mall'), skipOffstage: false));
      await tester.pumpAndSettle();
      await shot(tester, key, 'where_es_shops_x13');
    });
  });
}

class DayEventModelProbe {
  final String? where;
  DayEventModelProbe(this.where);
}
