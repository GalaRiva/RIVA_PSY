import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart' hide Trans;
import 'package:riva_psy/core/app_export.dart';
import 'package:riva_psy/widgets/family_picker.dart';
import 'package:riva_psy/widgets/path_sphere_page.dart';

import '../../../../core/models/day_event_model.dart';
import '../../../../core/models/event_model.dart';
import '../../../../theme/app_colors.dart';
import 'controller.dart';
import 'emotion_spheres.dart';

/// Which emotion was felt: first the palette (negative / positive / neutral,
/// never mixed), then, inside it, the colour families as pages of capsules.
class K27Screen extends GetWidget {
  final DayEventModel? dayEvent;
  final List<EmotionInDayEvent>? emotionsTypes;
  final Function(DayEventModel dayEvent, List<EventModel> events, EmotionInDayEvent emotionCategory)? onSave;

  K27Screen({this.emotionsTypes, this.dayEvent, this.onSave});

  static int _numberOf(EmotionInDayEvent t) =>
      t == EmotionInDayEvent.NEGATIVE ? 1 : (t == EmotionInDayEvent.POSITIVE ? 2 : 3);

  /// The palettes on offer, as tab numbers (1 negative, 2 positive, 3 neutral).
  List<int> get _numbers => emotionsTypes == null ? const [1, 2, 3] : emotionsTypes!.map(_numberOf).toList();

  String _label(int number) => (number == 1 ? 'negative' : number == 2 ? 'positive' : 'neutral').tr();

  List<EventModel> _listFor(K27Controller c, int number) {
    final list = c.getCurrentListByNumber(number);
    // Where only the positive side of neutral is wanted.
    if (number == 3 && emotionsTypes != null) return list.where((e) => e.isNeutralPositive).toList();
    return list;
  }

  Future<void> _addOwn(BuildContext context, K27Controller c) async {
    final tab = c.currentTab;
    final result = await Navigator.pushNamed(context, AppRoutes.addEmotion,
        arguments: {'initialValue': '', 'title': 'add_emotion'.tr()});
    if (result is! EventModel) return;
    await c.updateCurrentEventList(result, tab);
    await c.changeCurrentEventList('');
    if (tab != 3) {
      c.emotion = c.getCurrentListByNumber(tab).firstWhereOrNull((e) => e.identity == result.identity);
    }
    c.update();
  }

  Future<void> _continue(BuildContext context, K27Controller c, DayEventModel dayEventModel) async {
    if (c.emotion == null) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('choose_emotion_or_create_new'.tr())));
      return;
    }
    final list = await c.initCurrentEventList(c.currentTab);
    list.removeWhere((e) => e.identity == c.emotion!.identity);
    final category = c.currentTab == 1
        ? EmotionInDayEvent.NEGATIVE
        : c.currentTab == 2
            ? EmotionInDayEvent.POSITIVE
            : EmotionInDayEvent.NEUTRAL;
    final saved = dayEventModel.copyWith(whatEmotion: [c.emotion!], date: DateTime.now(), emotionInDayEvent: category);
    if (onSave != null) {
      onSave!(saved, list, category);
    } else {
      Navigator.pushNamed(context, AppRoutes.additionalEmotions,
          arguments: {'emotionCategory': category, 'dayEventModel': saved, 'someEmotions': list});
    }
  }

  @override
  Widget build(BuildContext context) {
    DayEventModel? dayEventModel = dayEvent ??
        (ModalRoute.of(context)?.settings.arguments ?? DayEventModel())
            as DayEventModel;

    final controller = Get.put(K27Controller());
    if (!_numbers.contains(controller.currentTab)) controller.currentTab = _numbers.first;
    for (final n in const [1, 2, 3]) {
      final shown = n == 1 ? controller.currentEventListOne : n == 2 ? controller.currentEventListTwo : controller.currentEventListThree;
      final done = n == 1 ? controller.currentEventListOneAfterInit : n == 2 ? controller.currentEventListTwoAfterInit : controller.currentEventListThreeAfterInit;
      if (shown != done) {
        controller.initCurrentEventList(n).then((value) {
          if (n == 1) {
            controller.currentEventListOne = value;
            controller.currentEventListOneAfterInit = value;
          } else if (n == 2) {
            controller.currentEventListTwo = value;
            controller.currentEventListTwoAfterInit = value;
          } else {
            controller.currentEventListThree = value;
            controller.currentEventListThreeAfterInit = value;
          }
          controller.update();
        });
      }
    }

    return GetBuilder(
      builder: (K27Controller c) {
        final number = c.currentTab;
        return PathSpherePage(
          // A new palette starts again from its first family.
          key: ValueKey('palette_$number'),
          titleKey: 'which_emotion_felt',
          body: FamilyPicker(
            groups: emotionSpheres(_listFor(c, number), number),
            selectedId: c.emotion?.identity,
            colorOf: (e) => emotionCapsuleColor(e, number),
            onSelect: (e) {
              c.emotion = e;
              c.update();
            },
            onAdd: () => _addOwn(context, c),
            searchHint: 'find_emotion'.tr(),
            addLabel: 'sph_add_own'.tr(),
            emptyText: 'emotion_not_found_add_your_own'.tr(),
          ),
          top: _numbers.length > 1
              ? _PaletteSwitch(
                  numbers: _numbers,
                  current: number,
                  label: _label,
                  onPick: (n) {
                    if (n == c.currentTab) return;
                    c.currentTab = n;
                    // A choice from the other palette must not follow along.
                    c.emotion = null;
                    c.focusGroup = null;
                    c.update();
                  },
                )
              : null,
          onContinue: () => _continue(context, c, dayEventModel),
        );
      },
    );
  }
}

/// «Негативные / Позитивные / Нейтральные»: a quiet pill with the chosen part
/// lifted, one tap to change the palette.
class _PaletteSwitch extends StatelessWidget {
  final List<int> numbers;
  final int current;
  final String Function(int) label;
  final ValueChanged<int> onPick;

  const _PaletteSwitch({required this.numbers, required this.current, required this.label, required this.onPick});

  @override
  Widget build(BuildContext context) {
    final still = MediaQuery.of(context).disableAnimations;
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 6, 16, 8),
      child: Container(
        height: 48,
        decoration: BoxDecoration(color: const Color(0xFFEDEFEF), borderRadius: BorderRadius.circular(24)),
        child: Row(
          children: [
            for (final n in numbers)
              Expanded(
                child: Semantics(
                  button: true,
                  selected: n == current,
                  child: GestureDetector(
                    key: Key('pal_$n'),
                    behavior: HitTestBehavior.opaque,
                    onTap: () => onPick(n),
                    // The whole 48 dp height takes the tap; the lifted part
                    // sits 3 dp inside it.
                    child: AnimatedContainer(
                      duration: still ? Duration.zero : const Duration(milliseconds: 200),
                      alignment: Alignment.center,
                      margin: const EdgeInsets.all(3),
                      padding: const EdgeInsets.symmetric(horizontal: 6),
                      decoration: BoxDecoration(
                        color: n == current ? Colors.white : Colors.transparent,
                        borderRadius: BorderRadius.circular(21),
                        boxShadow: n == current
                            ? [BoxShadow(color: Colors.black.withOpacity(0.07), blurRadius: 6, offset: const Offset(0, 2))]
                            : const [],
                      ),
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Text(
                          label(n),
                          maxLines: 1,
                          style: AppStyle.txtSFProDisplayLight16.copyWith(
                            fontSize: 14.5,
                            fontWeight: n == current ? FontWeight.w600 : FontWeight.w400,
                            color: n == current ? AppColors.primary : AppColors.textSecondary,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
