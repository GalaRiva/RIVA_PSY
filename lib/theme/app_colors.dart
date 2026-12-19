import 'package:flutter/material.dart';

/// Premium UI palette. Use these for any new/redesigned component instead
/// of hardcoding Color(0xFF...) or reaching for ColorConstant.
abstract class AppColors {
  static const Color primary = Color(0xFF2A5C55);
  static const Color primaryLight = Color(0xFFE4EFEA);

  static const Color background = Color(0xFFF9FAFA);
  static const Color surface = Color(0xFFFFFFFF);

  /// Slightly warm off-white for lists of practices (white cards sit on it).
  static const Color screenWarm = Color(0xFFF6F4F0);

  static const Color textPrimary = Color(0xFF1A1C1E);
  static const Color textSecondary = Color(0xFF646C71); // 4.5:1 or better on every app background

  /// The app's violet, used sparingly as a second accent for variety (the
  /// "first steps" strip, the "О себе" card) — never for primary actions.
  static const Color violet = Color(0xFF5B4EA8);
  static const Color violetDeep = Color(0xFF3F3585);
  static const Color violetSoft = Color(0xFFEEEBF8);
  static const Color violetLine = Color(0xFFDDD8F0);

  static const Color error = Color(0xFFD94A4A);
  static const Color divider = Color(0xFFEAEEEE);

  // Shared data-viz accent set for the analytics dashboards (Energy Matrix
  // quadrants, Synergy Heatmap gradient, Social Battery split) — narrowed
  // to shades within the teal/emerald family (plus purple as the one
  // deliberate outlier for "depleted") rather than a four-hue traffic-light
  // set. Gold is kept only as a small decorative accent (e.g. the "right
  // now" glow point, popup borders) — it's no longer used to encode data.
  static const Color chartTeal = Color(0xFF0E8F6B); // calm / resourced / alone — deep emerald
  static const Color chartAqua = Color(0xFF1CB8A6); // energized / drive / social — vivid turquoise
  static const Color chartStress = Color(0xFF2E5C63); // stress / tension — cool slate-teal
  static const Color chartPurple = Color(0xFF5A3FC2); // depleted / burnout — rich violet
  static const Color chartGold = Color(0xFFDFA320); // decorative accents only — not a data color
}
