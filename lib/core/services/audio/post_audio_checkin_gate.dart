/// Caps the post-meditation mood check-in to once per app session. In-memory
/// only, on purpose — it resets naturally on a cold start, no persistence
/// needed for "once per session" semantics.
class PostAudioCheckinGate {
  static bool _shown = false;

  /// When the check-in last appeared, so the "did it help?" card
  /// (PracticeFeedbackHost) does not appear on top of it.
  static DateTime? lastShownAt;

  static bool get canShow => !_shown;

  static void markShown() {
    _shown = true;
    lastShownAt = DateTime.now();
  }
}
