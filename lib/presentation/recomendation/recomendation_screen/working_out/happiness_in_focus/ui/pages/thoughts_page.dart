import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:get/get.dart' hide Trans;
import 'package:intl/intl.dart';
import 'package:riva_psy/core/app_export.dart';
import 'package:riva_psy/core/models/day_event_model.dart';
import 'package:riva_psy/presentation/main/path/additional_emotions_screen/k31_screen.dart';
import 'package:riva_psy/presentation/main/path/what_body_parts_screen/k32_screen.dart';
import 'package:riva_psy/presentation/main/path/what_emotion_screen/k27_screen.dart';
import 'package:riva_psy/presentation/main/path/what_happened_screen/k22_screen.dart';
import 'package:riva_psy/presentation/main/path/what_i_do_screen/k37_screen.dart';
import 'package:riva_psy/presentation/main/path/with_who_happened_screen/k26_screen.dart';
import 'package:riva_psy/presentation/recomendation/recomendation_screen/working_out/happiness_in_focus/bloc/happiness_in_focus_state.dart';
import 'package:riva_psy/presentation/recomendation/recomendation_screen/working_out/happiness_in_focus/ui/pages/after_working_out_page.dart';
import 'package:riva_psy/core/utils/image_constant.dart';

import '../../../../../../../main.dart';
import 'package:riva_psy/widgets/calm_ui.dart';
import 'package:riva_psy/presentation/recomendation/recomendation_screen/working_out/programs/widgets/course_ui.dart';
import '../../../../../../charts/charts_screen/controller.dart';
import '../../../../../../main/path/add_emotion_screen/controller.dart';
import '../../../../../../main/path/additional_emotions_screen/controller.dart';
import '../../../../../../main/path/first_thougths_screen/controller.dart';
import '../../../../../../main/path/what_body_parts_screen/controller.dart';
import '../../../../../../main/path/what_emotion_screen/controller.dart';
import '../../../../../../main/path/what_happened_screen/controller.dart';
import '../../../../../../main/path/where_happened_screen/controller.dart';
import '../../../../../../main/path/where_happened_screen/k25_screen.dart';
import '../../../../../../main/path/with_who_happened_screen/controller.dart';
import '../../../../../../records/records_screen/controller.dart';
import '../../bloc/happiness_in_focus_bloc.dart';

class HappinessInFocusThoughtsPage extends StatelessWidget {
  const HappinessInFocusThoughtsPage({Key? key}) : super(key: key);

  /// "Continue": the whole path of the moment (what, where, with whom, emotion,
  /// body, what I did), then back to this exercise.
  void _startPath(BuildContext context, HappinessInFocusCubit cubit) {
    // The exercise page itself is the way back. Its route has no name, so the
    // old "pop until the same name" matched the top screen at once, nothing
    // was closed, and the last step of the path stayed on the screen for good.
    final home = ModalRoute.of(context);
    final navigator = Navigator.of(context);
    cubit.setDayEventModel = DayEventModel.defaultModel
        .copyWith(howDoYouFeel: 10, showInCharts: true, firstThoughts: cubit.thoughtController.text);
    navigator.push(MaterialPageRoute(
        builder: (_) => K22Screen(
            dayEvent: cubit.dayEventModel,
            onSave: (event) {
              navigator.push(MaterialPageRoute(
                  builder: (_) => K25Screen(
                      dayEvent: event,
                      onSave: (event) {
                        navigator.push(MaterialPageRoute(
                            builder: (_) => K26Screen(
                                dayEvent: event,
                                onSave: (event) {
                                  navigator.push(MaterialPageRoute(
                                      builder: (_) => K27Screen(
                                          dayEvent: event.copyWith(date: DateTime.now()),
                                          emotionsTypes: [EmotionInDayEvent.POSITIVE, EmotionInDayEvent.NEUTRAL],
                                          onSave: (event, emotions, category) {
                                            navigator.push(MaterialPageRoute(
                                                builder: (_) => K31Screen(
                                                    dayEvent: event,
                                                    category: category,
                                                    someEmotions: emotions,
                                                    onSave: (event) {
                                                      navigator.push(MaterialPageRoute(
                                                          builder: (_) => K32Screen(
                                                              dayEvent: event,
                                                              onSave: (event) {
                                                                navigator.push(MaterialPageRoute(
                                                                    builder: (_) => K37Screen(
                                                                        dayEvent: event,
                                                                        onSave: (event) {
                                                                          finishPath(navigator, home, cubit, event);
                                                                        })));
                                                              })));
                                                    })));
                                          })));
                                })));
                      })));
            })));
  }

  /// The end of the path: close every step down to the exercise page, save the
  /// moment, and show the thanks.
  @visibleForTesting
  static void finishPath(NavigatorState navigator, Route? home, HappinessInFocusCubit cubit, DayEventModel event) {
    navigator.popUntil((route) => route == home);
    cubit.setDayEventModel = event;
    cubit.thoughtController.text = '';
    cubit.saveDayEventModel(whenSave: () {
      showDialog(
          context: MyApp.navigatorKey.currentContext!,
          builder: (_) => HappinessInFocusAfterWorkingOutPage(cubit: cubit));
    });
    cubit.goToNextState(HappinessInFocusStage.StartHappinessInFocusState);
    Get.delete<K22Controller>();
    Get.delete<K24Controller>();
    Get.delete<K25Controller>();
    Get.delete<K26Controller>();
    Get.delete<K27Controller>();
    Get.delete<K31Controller>();
    Get.delete<K32Controller>();
    Get.delete<K38Controller>();
    Get.delete<K49Controller>();
    Get.delete<K61Controller>();
  }

  @override
  Widget build(BuildContext context) {
    final cubit = context.read<HappinessInFocusCubit>();
    // The examples are a list of ideas: they open from below on request.
    final examples = 'for_example'
        .tr()
        .split('\n')
        .map((e) => e.trim())
        .where((e) => e.isNotEmpty)
        .join('\n');
    return DesireFrame(
      body: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Text('happiness_in_focus'.tr().toUpperCase(), style: deLabel()),
          const Spacer(),
          Text(DateFormat('dd.MM.yy').format(DateTime.now()), style: deQuiet()),
        ]),
        const SizedBox(height: 18),
        Text('write_what_today_gave_pleasant_emotions'.tr().trim(), style: deTitle().copyWith(fontSize: 21, height: 1.3)),
        const SizedBox(height: 16),
        const DesireHero(asset: ImageConstant.happinessInFocusThoughts, aspect: 230 / 190, maxHeight: 360),
        const SizedBox(height: 14),
        Align(
          alignment: Alignment.centerLeft,
          child: DesireChip(
            label: 'desire_example'.tr(),
            icon: Icons.local_florist_outlined,
            onTap: () => showDesireHint(context, title: 'desire_example'.tr(), text: examples),
          ),
        ),
        const SizedBox(height: 16),
        DesireField(controller: cubit.thoughtController, fieldKey: const Key('happy_text'), minLines: 5),
      ]),
      actions: Row(children: [
        Expanded(
          child: CapsuleButton(
            label: 'back'.tr().toUpperCase(),
            outlined: true,
            onTap: () => cubit.goToPrevState(context),
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: CapsuleButton(label: 'continue'.tr().toUpperCase(), onTap: () => _startPath(context, cubit)),
        ),
      ]),
    );
  }
}
