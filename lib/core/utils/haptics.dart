import 'package:flutter/services.dart';
import 'package:vibration/vibration.dart';

/// The small, soft "yes" under the finger when something is chosen on the
/// path. It uses the vibration motor directly (like the mood slider does):
/// the system's own touch feedback is silent on many phones when its toggle
/// is off. Two quiet pulses, the second a little fuller, feel like a
/// confirmation rather than a buzz. Never throws: no motor, no sound.
class Haptics {
  static bool? _amplitude;

  /// A single short pulse: something opened.
  static Future<void> light() async {
    try {
      if (await Vibration.hasVibrator() != true) {
        await HapticFeedback.lightImpact();
        return;
      }
      await Vibration.vibrate(duration: 30, amplitude: 140);
    } catch (_) {
      try {
        await HapticFeedback.lightImpact();
      } catch (_) {}
    }
  }

  static Future<void> select() async {
    try {
      if (await Vibration.hasVibrator() != true) {
        await HapticFeedback.selectionClick();
        return;
      }
      _amplitude ??= await Vibration.hasAmplitudeControl() == true;
      if (_amplitude!) {
        await Vibration.vibrate(pattern: [0, 35, 45, 62], intensities: [0, 170, 0, 255]);
      } else {
        await Vibration.vibrate(pattern: [0, 35, 45, 62]);
      }
    } catch (_) {
      try {
        await HapticFeedback.selectionClick();
      } catch (_) {}
    }
  }
}
