import 'daily_set.dart';
import 'for_you_engine.dart';

// What a card asks, which answers it takes, and what is offered after each
// answer. State -> skill, never a diagnosis. Mirrors the table in
// docs/recommendation_map.md.

class FyAnswer {
  static const released = 'released';
  static const holds = 'holds';
  static const back = 'back';
  static const easier = 'easier';
  static const still = 'still';
  static const mute = 'mute';
  static const yes = 'yes';
  static const no = 'no';
  static const dunno = 'dunno';
  static const open = 'open';
  static const help = 'help';
  static const ok = 'ok';
  static const later = 'later';

  static List<String> of(ForYouType type) {
    switch (type) {
      case ForYouType.practiceFollow:
        return const [released, holds, back, mute];
      case ForYouType.entryFollow:
        return const [easier, still, mute];
      case ForYouType.unfinished:
        return const [open, later];
      case ForYouType.safety:
        return const [help, ok];
      default:
        return const [yes, no, dunno];
    }
  }

  /// Answers after which the app asks "what would you like now?".
  static bool asksWant(ForYouType type, String answer) =>
      answer == holds || (answer == yes && type != ForYouType.obsRarer);
}

class FyWant {
  static const support = 'support';
  static const distract = 'distract';
  static const work = 'work';
  static const all = [support, distract, work];
}

enum FyActionType { breath, audio, journal, diary, course, helpline }

class FyAction {
  final FyActionType type;

  /// Audio tab for [FyActionType.audio].
  final String group;

  /// «Хлебные крошки» topic for [FyActionType.journal].
  final String topic;

  /// The key not to offer again (the practice just talked about).
  final String excludeKey;
  const FyAction(this.type, {this.group = '', this.topic = '', this.excludeKey = ''});
}

class ForYouActions {
  /// Offered after [answer] (and [want], when it was asked). [free] keeps the
  /// offer inside what the free plan opens: breathing, panic audio, diary.
  static List<FyAction> after(ForYouCard card, String answer, {String want = '', bool free = false}) {
    const breath = FyAction(FyActionType.breath);
    const diary = FyAction(FyActionType.diary);
    const helpline = FyAction(FyActionType.helpline);

    FyAction themeAudio() {
      final group = card.group.isEmpty || free ? 'panic' : card.group;
      return FyAction(FyActionType.audio, group: group, excludeKey: card.practiceKey);
    }

    FyAction calmAudio() => FyAction(FyActionType.audio, group: free ? 'panic' : 'meditation');

    FyAction? journal() {
      final topic = DailySetBuilder.journalTopics[card.group];
      return topic == null || free ? null : FyAction(FyActionType.journal, topic: topic);
    }

    if (FyAnswer.asksWant(card.type, answer)) {
      switch (want) {
        case FyWant.support:
          // Support is calming first; a theme audio follows.
          return [themeAudio(), breath];
        case FyWant.distract:
          return [breath, calmAudio()];
        case FyWant.work:
          return [journal() ?? diary];
        default:
          return const [];
      }
    }

    switch (answer) {
      case FyAnswer.released:
        // Optional "keep it": the same theme once more, or breathing.
        return [themeAudio(), breath];
      case FyAnswer.easier:
        return [journal() ?? diary];
      case FyAnswer.back:
        // Calm first, writing it down only after; no analysis at the peak.
        return [breath, diary, helpline];
      case FyAnswer.still:
        return [breath, calmAudio(), helpline];
      case FyAnswer.help:
        return const [helpline];
      case FyAnswer.open:
        return const [FyAction(FyActionType.course)];
      default:
        return const [];
    }
  }
}
