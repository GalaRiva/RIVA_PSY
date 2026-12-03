import 'package:awesome_notifications/awesome_notifications.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/material.dart';
import 'package:riva_psy/core/app_export.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../core/services/notifications/flutter_local_notification_service.dart';
import '../../../core/utils/shared_prefs.dart';
import '../../recomendation/recomendation_screen/working_out/programs/widgets/course_ui.dart';
import '../../../theme/app_colors.dart';

/// "Allow notifications?": a large calm card with the logo breathing in the
/// middle and the two answers at the bottom, within reach of the thumb.
class SendPushesScreen extends StatelessWidget {
  const SendPushesScreen({Key? key}) : super(key: key);

  void _no(BuildContext context) {
    SharedPrefs.sharedPreferences.setBool('send_pushes', true);
    Navigator.pop(context);
  }

  Future<void> _yes(BuildContext context) async {
    AwesomeNotifications().isNotificationAllowed().then((isAllowed) {
      if (!isAllowed) {
        // The package's default permission list (Alert,
        // Sound, Badge, Vibration, Light) does NOT include
        // PreciseAlarms — without it, Android 12+ can
        // silently downgrade every scheduled reminder to
        // an inexact alarm, which is exactly why Pills
        // and diary reminders kept not firing even after
        // the cancelAllSchedules() race was fixed and
        // POST_NOTIFICATIONS was declared. Requesting it
        // explicitly here is what actually triggers
        // Android's "Alarms & reminders" settings prompt.
        AwesomeNotifications().requestPermissionToSendNotifications(
          permissions: [
            NotificationPermission.Alert,
            NotificationPermission.Sound,
            NotificationPermission.Badge,
            NotificationPermission.Vibration,
            NotificationPermission.Light,
            NotificationPermission.PreciseAlarms,
          ],
        );
      }
    });

    FirebaseMessaging.instance.requestPermission().then((value) {
      FirebaseMessaging.onBackgroundMessage(_messageHandler);
      FirebaseMessaging.instance.setAutoInitEnabled(true);
      FirebaseMessaging.onMessage.listen((event) {
        FlutterLocalNotificationService().showFlutterNotificationFromFirebase(event);
      });

    });
    FirebaseMessaging.onBackgroundMessage(_messageHandler);
    SharedPrefs.sharedPreferences.setBool('send_pushes', true);
    Navigator.pop(context);
    // PillRemindersScreen popup removed from this chain by request.
  }

  @override
  Widget build(BuildContext context) {
    final media = MediaQuery.of(context);
    final width = (media.size.width - 32).clamp(240.0, 360.0);
    final height = media.size.height * 0.84;
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        top: false,
        child: Container(
          decoration: AppDecoration.txt,
          child: Center(
            child: Material(
              color: Colors.transparent,
              child: Container(
                width: width,
                height: height,
                decoration: BoxDecoration(
                  color: AppColors.background,
                  borderRadius: BorderRadius.circular(28),
                  boxShadow: [
                    BoxShadow(color: Colors.black.withOpacity(0.16), blurRadius: 30, offset: const Offset(0, 12))
                  ],
                ),
                padding: const EdgeInsets.fromLTRB(22, 18, 22, 20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text('notifications'.tr(),
                        style: const TextStyle(
                            color: AppColors.textPrimary,
                            fontSize: 18,
                            height: 1.25,
                            fontWeight: FontWeight.w600,
                            fontFamily: 'Manrope')),
                    Expanded(
                      child: LayoutBuilder(
                        builder: (context, box) => SingleChildScrollView(
                          child: ConstrainedBox(
                            constraints: BoxConstraints(minHeight: box.maxHeight),
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                const BreathingLogo(),
                                SizedBox(height: getVerticalSize(28)),
                                Text('allow_for_app'.tr(),
                                    textAlign: TextAlign.center,
                                    style: AppStyle.txtSFProDisplayLight16
                                        .copyWith(color: AppColors.textPrimary, height: 1.45)),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                    Row(children: [
                      Expanded(
                          child: CapsuleButton(
                              outlined: true, label: 'no'.tr().toUpperCase(), onTap: () => _no(context))),
                      const SizedBox(width: 10),
                      Expanded(child: CapsuleButton(label: 'yes'.tr().toUpperCase(), onTap: () => _yes(context))),
                    ]),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// The app's mark (used as it is, white on the brand green) slowly breathing
/// inside two soft rings. Stands still when the system asks to reduce motion.
class BreathingLogo extends StatefulWidget {
  const BreathingLogo({Key? key}) : super(key: key);

  @override
  State<BreathingLogo> createState() => _BreathingLogoState();
}

class _BreathingLogoState extends State<BreathingLogo> with SingleTickerProviderStateMixin {
  late final AnimationController _c =
      AnimationController(vsync: this, duration: const Duration(milliseconds: 4200));

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.of(context).disableAnimations) {
      _c.stop();
      _c.value = 0.5;
    } else if (!_c.isAnimating) {
      _c.repeat(reverse: true);
    }
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  Widget _ring(double size, double opacity) => Container(
        width: size,
        height: size,
        decoration: BoxDecoration(shape: BoxShape.circle, color: AppColors.primary.withOpacity(opacity)),
      );

  @override
  Widget build(BuildContext context) {
    final base = getSize(190);
    return SizedBox(
      width: base,
      height: base,
      child: AnimatedBuilder(
        animation: _c,
        builder: (context, _) {
          final t = Curves.easeInOut.transform(_c.value);
          return Stack(
            alignment: Alignment.center,
            children: [
              _ring(base * (0.84 + 0.16 * t), 0.07),
              _ring(base * (0.68 + 0.12 * t), 0.11),
              Transform.scale(
                scale: 0.95 + 0.07 * t,
                child: Container(
                  width: base * 0.56,
                  height: base * 0.56,
                  decoration: const BoxDecoration(shape: BoxShape.circle, color: AppColors.primary),
                  child: ClipOval(child: Image.asset('assets/images/riva_logo_mark_white.png')),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

@pragma('vm:entry-point')
Future<void> _messageHandler(RemoteMessage message) async {
  print('background message ${message.notification!.body}');
}