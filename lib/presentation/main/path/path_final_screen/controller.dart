import 'dart:async';

import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart' hide Trans;

import 'package:flutter_sound/flutter_sound.dart';
import 'package:record/record.dart';

import 'package:permission_handler/permission_handler.dart';

import '../../../../core/models/day_event_model.dart';
import '../../../../core/utils/color_constant.dart';
import '../../../../core/utils/image_constant.dart';
import '../../../../core/utils/size_utils.dart';
import 'repository.dart';
import 'widgets/voice_button.dart';
import '../../../../core/services/voice_note_storage.dart';

class K39Controller extends GetxController {
  final DayEventModel dayEventModel;
  final List<String> svgPaths = [
    ImageConstant.imgGlobe,
    ImageConstant.eventFaceTwo,
    ImageConstant.eventFaceThree
  ];
  final List<String> titles = [
    'live_through_wrath'.tr(),
    'live_through_resentment'.tr(),
    'live_through_sorrow'.tr()
  ];

  bool _canPop = false;
  final _repo = K39Repo();
  late String timerText = _formatTime(_stopwatch.elapsedMilliseconds);
  ButtonState currentState = ButtonState.BeforeRecording;
  late OverlayEntry _overlay;

  K39Controller(this.dayEventModel);

  String _formatTime(int milliseconds) {
    var secs = milliseconds ~/ 1000;
    var minutes = ((secs % 3600) ~/ 60).toString().padLeft(2, '0');
    var seconds = (secs % 60).toString().padLeft(2, '0');

    return "$minutes.$seconds";
  }

  late Timer _timer;
  Stopwatch _stopwatch = Stopwatch();

  void voiceButtonOnTap(K39Controller controller, BuildContext context) {
    switch (currentState) {
      case ButtonState.BeforeRecording:
        _overlay = _overlayEntry(controller);
        currentState = ButtonState.Recording;
        _startRecording(controller, context);
        break;
      case ButtonState.Recording:
        currentState = ButtonState.AfterRecording;
        _stopRecording(controller, context);
        break;
    }
  }
  final record = AudioRecorder();
  void initRecorder() async {
    try {

      await Permission.microphone.request();
      await Permission.storage.request();
      await Permission.manageExternalStorage.request();
    } catch (_) {

    }
  }

  @override
  void dispose() async {
    // TODO: implement dispose
    super.dispose();
  }

  void _startRecording(K39Controller controller, BuildContext context) async {
    bool started = false;
    if (await record.hasPermission()) {
      try {
        final rec = await VoiceNoteStorage.newRecording();
        await record.start(const RecordConfig(
          encoder: AudioEncoder.aacLc, // by default
          bitRate: 128000,
        ),
          path: rec.fullPath,
        );
        started = true;
      } catch (_) {
        started = false;
      }
    }

    if (!started) {
      currentState = ButtonState.BeforeRecording;
      controller.update();
      ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('microphone_access_error'.tr())));
      return;
    }

    _stopwatch.start();
    _timer = Timer.periodic(const Duration(milliseconds: 1000), (timer) {
      timerText=  _formatTime(_stopwatch.elapsedMilliseconds);
      controller.update();
    });
    Overlay.of(context).insert(_overlay);
  }

  Future<String?> _stopRecording(
      K39Controller controller, BuildContext context) async {
    _canPop = true;
    _overlay.remove();
    final savedPath = await record.stop();
    _stopwatch.stop();
    _stopwatch.reset();
    _timer.cancel();
    if (savedPath == null) {
      currentState = ButtonState.BeforeRecording;
      controller.update();
      return null;
    }
    final events = await _repo.getEvent();
    events.removeLast();
    dayEventModel.pathToAudio = savedPath.split('/').last;
    events.add(dayEventModel);
    await _repo.updateEvent(events);
    controller.update();
    return savedPath;
  }

  /// Called by the inline player after the user confirmed deletion.
  Future<void> deleteVoiceRecording() async {
    await VoiceNoteStorage.deleteForEvent(dayEventModel);
    currentState = ButtonState.BeforeRecording;
    update();
  }

  void deleteAllController() {
    Get.delete<K39Controller>();
  }

  OverlayEntry _overlayEntry(K39Controller controller) => OverlayEntry(
        builder: (context) => GetBuilder(
          builder: (K39Controller _c) => WillPopScope(
            onWillPop: () async {
              _stopRecording(controller, context);
              return true;
            },
            child: Container(
                color: ColorConstant.fromHex('#3B3B4A').withOpacity(0.44),
                width: size.width,
                height: size.height,
                padding: getPadding(
                  left: 10,
                  right: 10,
                ),
                child: Stack(
                  children: [
                    Padding(
                      padding: getPadding(top: 140),
                      child: Align(
                        alignment: Alignment.topCenter,
                        child: VoiceButton(
                          currentState: _c.currentState,
                          controller: _c,
                        ),
                      ),
                    ),
                    // This full-screen scrim has no other dismiss affordance
                    // besides tapping the small VoiceButton card above — on
                    // iOS there's no system back gesture to fall back on
                    // (WillPopScope only catches an *underlying route's*
                    // pop, which doesn't apply here since this Overlay isn't
                    // itself a route), so a mistap anywhere else looked like
                    // there was no way out at all. An explicit close button
                    // makes that always possible regardless of platform.
                    Positioned(
                      top: getVerticalSize(50),
                      right: getHorizontalSize(10),
                      child: GestureDetector(
                        onTap: () => _stopRecording(controller, context),
                        child: Container(
                          padding: getPadding(all: 8),
                          decoration: BoxDecoration(
                            color: Colors.white.withOpacity(0.15),
                            shape: BoxShape.circle,
                          ),
                          child: Icon(Icons.close_rounded,
                              color: Colors.white, size: getSize(22)),
                        ),
                      ),
                    ),
                  ],
                )),
          ),
        ),
      );
}
