import 'dart:io' show Platform;
  import 'package:easy_localization/easy_localization.dart';
import '../../../../widgets/medical_disclaimer.dart';
import '../../../../widgets/pause_content.dart';
import 'package:get/get.dart' hide Trans;
import 'widgets/screen_body_widget.dart';

import '../../../../core/models/day_event_model.dart';

import 'package:flutter/material.dart';
import 'package:riva_psy/core/app_export.dart';
import 'package:riva_psy/widgets/custom_bottom_bar.dart';
import 'package:riva_psy/widgets/custom_button.dart';

import 'widgets/voice_button.dart';
import '../../../../widgets/voice_note_player.dart';
import 'widgets/exercise_content/controller.dart';
import 'controller.dart';
import '../../../../theme/app_colors.dart';
import '../../../../core/services/rating/rating_request_service.dart';
import '../../../consultation/consultation_prompt_card.dart';

class K39Screen extends GetWidget {

  // ExerciseContentController owns the shared AudioPlayer for this screen's
  // practices carousel. Nothing was ever deleting it on the way out — via
  // either the back button or "Завершить практику" — so a track left
  // playing kept playing indefinitely with no UI left to reach a pause
  // button. Get.delete() runs the controller's onClose(), which disposes
  // the player.
  void _stopExerciseAudio() {
    if (Get.isRegistered<ExerciseContentController>()) {
      Get.delete<ExerciseContentController>();
    }
  }

  @override
  Widget build(BuildContext context) {
    DayEventModel? dayEventModel = (ModalRoute.of(context)?.settings.arguments! ?? DayEventModel()) as DayEventModel;

    final controller = Get.put(K39Controller(dayEventModel));
    controller.currentState = ButtonState.BeforeRecording;
    controller.initRecorder();
    return WillPopScope(
      onWillPop: () async{
        _stopExerciseAudio();
        Navigator.pushNamedAndRemoveUntil(context, AppRoutes.main, (route) => false);
        return false;
      },
      child: Scaffold(
        backgroundColor: AppColors.background,
        body: SafeArea(
          child: SizedBox(
            width: size.width,
            child: Stack(
              children: [
                Positioned.fill(
                  child: SingleChildScrollView(

                   child: Column(
                           crossAxisAlignment: CrossAxisAlignment.start,
                           mainAxisAlignment: MainAxisAlignment.start,
                           children: [
                             Padding(
                               padding: getPadding(
                                 left: 15,
                                 right: 10,
                                 top: 20,
                               ),
                               child: Text(
                                 'current_emotion'.tr(),
                                 overflow: TextOverflow.ellipsis,
                                 textAlign: TextAlign.left,
                                 style: AppStyle.txtSFProDisplayLight10Gray800,
                               ),
                             ),
                             Padding(
                               padding: getPadding(
                                 top: 8,
                                 left: 10,
                                 right: 10,
                               ),
                               child: Divider(
                                 height: getVerticalSize(
                                   1,
                                 ),
                                 thickness: getVerticalSize(
                                   1,
                                 ),
                                 color: ColorConstant.gray50,
                               ),
                             ),
                             Padding(
                               padding: getPadding(
                                 left: 16,
                                 right: 10,
                                 top: 15,
                               ),
                               child: Text(
                                 'how_to_live_through_emotions'.tr(),
                                 maxLines: 2,
                                 overflow: TextOverflow.ellipsis,
                                 textAlign: TextAlign.left,
                                 style: AppStyle.txtH1,
                               ),
                             ),
                             Padding(
                                 padding: getPadding(left: 10, right: 10),
                                 child: GetBuilder(builder: (K39Controller _c) => Column(
                                   crossAxisAlignment: CrossAxisAlignment.start,
                                   children: [
                                     VoiceButton(currentState: controller.currentState, controller: controller,),
                                     if (dayEventModel.pathToAudio != null &&
                                         controller.currentState == ButtonState.AfterRecording)
                                       VoiceNotePlayer(
                                         key: ValueKey(dayEventModel.pathToAudio),
                                         storedPath: dayEventModel.pathToAudio!,
                                         margin: getMargin(left: 4, right: 4),
                                         onDelete: () => controller.deleteVoiceRecording(),
                                       ),
                                   ],
                                 ))),
                             Padding(
                               padding: getPadding(
                                 top: 30,
                               ),
                               child: ScreenBodyWidget(isNegative: dayEventModel.emotionInDayEvent == EmotionInDayEvent.NEGATIVE, dayEventModel: dayEventModel,)
                             ),
                             Padding(
                               padding: getPadding(left: 16, right: 16, top: 24),
                               child: const MedicalDisclaimer(compact: true),
                             ),
                             if (context.locale.languageCode == 'ru' && !Platform.isIOS)
                               // More top clearance than before (20 -> 40) —
                               // enough of a gap that this reads as a
                               // separate, secondary footer nudge, not the
                               // next block in the same "practices" section.
                               Padding(
                                 padding: getPadding(left: 16, right: 16, top: 40),
                                 child: const ConsultationPromptCard(),
                               ),
                             // Was 140, then 220 — still not enough on some
                             // devices: the last emotion card kept ending up
                             // partly underneath the floating "ЗАВЕРШИТЬ
                             // ПРАКТИКУ" button even after scrolling all the
                             // way down.
                             SizedBox(
                               height: getVerticalSize(280),
                             )
                           ],
                         ),
                       ),
                ),
          Align(
            alignment: Alignment.bottomCenter,
            // A solid light strip under the help link and the button: over the
            // pictures the link was nearly unreadable. The page scrolls above.
            child: Container(
              width: double.infinity,
              decoration: BoxDecoration(
                color: AppColors.background,
                boxShadow: [
                  BoxShadow(color: Colors.black.withOpacity(0.07), blurRadius: 18, offset: const Offset(0, -4)),
                ],
              ),
              padding: getPadding(left: 26, top: 8, bottom: 10, right: 26),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  // Quiet text link, not a button: opens the pause sheet
                  // (breathing, grounding, a person, helplines).
                  Semantics(
                    button: true,
                    label: 'helpnow_k39_link'.tr(),
                    excludeSemantics: true,
                    child: GestureDetector(
                      behavior: HitTestBehavior.opaque,
                      onTap: () => showPauseSheet(context),
                      child: Padding(
                        padding: getPadding(top: 4, bottom: 8),
                        child: Text(
                          'helpnow_k39_link'.tr(),
                          style: AppStyle.txtSFProDisplayRegular11.copyWith(
                            fontSize: getFontSize(14),
                            color: ColorConstant.gray800,
                            decoration: TextDecoration.underline,
                            decorationColor: ColorConstant.gray800,
                          ),
                        ),
                      ),
                    ),
                  ),
                  CustomButton(
                height: getVerticalSize(40),
                // 'finish_practice' ("Завершить практику" / "Finish the
                // practice") runs longer than the old "Готово" — a fixed
                // 148 clipped it. Width now tracks the screen instead.
                width: MediaQuery.of(context).size.width - getHorizontalSize(52),
                bgColor: ColorConstant.cyan700,
                showShadow: false,
                textStyle: AppStyle.txtSFProDisplayLight16.copyWith(color: Colors.white, fontWeight: FontWeight.w600),
                textIsFitted: true,
                text: 'finish_practice'.tr().toUpperCase(),
                onTap: () async {
                  _stopExerciseAudio();
                  Navigator.pushNamedAndRemoveUntil(
                      context, AppRoutes.main, (route) => false);
                  controller.deleteAllController();
                  // Fire-and-forget: this is the app's real coping-exercise
                  // completion, not onboarding — see RatingRequestService
                  // for why the old onboarding-quiz call site was rejected
                  // by Apple (Guideline 5.6.3). Not awaited since the user
                  // has already navigated away by this point.
                  RatingRequestService.recordPracticeCompleted();
                },
              ),
                ],
              ),
            ),
          ),
              ],
            ),
          ),
        ),
        bottomNavigationBar: CustomBottomBar(
          onChanged: (BottomBarEnum type) {},
        ),
      ),
    );
  }

  ///Handling page based on route

}
