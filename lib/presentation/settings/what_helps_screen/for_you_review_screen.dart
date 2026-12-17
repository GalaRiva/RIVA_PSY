import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:riva_psy/core/app_export.dart';
import 'package:riva_psy/core/services/personalization/audio_catalog.dart';
import 'package:riva_psy/core/services/personalization/for_you_actions.dart';
import 'package:riva_psy/core/services/personalization/for_you_engine.dart';
import 'package:riva_psy/core/services/personalization/for_you_samples.dart';
import 'package:riva_psy/theme/app_colors.dart';
import 'package:riva_psy/widgets/for_you_card.dart';

import '../../recomendation/recomendation_screen/working_out/programs/widgets/course_ui.dart';

/// Debug only: every «Для вас» card on made-up histories, with the rule that
/// fires it. Answers are not saved and nothing is opened or played; the screen
/// only says what would open.
class ForYouReviewScreen extends StatefulWidget {
  const ForYouReviewScreen({Key? key}) : super(key: key);

  @override
  State<ForYouReviewScreen> createState() => _ForYouReviewScreenState();
}

class _PreviewDelegate extends ForYouDelegate {
  final void Function(String) say;
  final bool freePlan;
  const _PreviewDelegate(this.say, this.freePlan);

  @override
  Future<void> answer(ForYouCard card, String answer) async {}

  @override
  bool get free => freePlan;

  @override
  Future<CatalogAudio?> audio(String group, String excludeKey) async {
    final catalog = await AudioCatalog.load('ru');
    for (final a in catalog) {
      if (a.group == group) return a;
    }
    return CatalogAudio(docId: group, group: group, title: 'Аудио «${group.tr()}»', ruTitle: '', url: '', durationMs: 240000);
  }

  @override
  Future<void> perform(BuildContext context, FyAction action, ForYouCard card, CatalogAudio? audio) async {
    final what = {
      FyActionType.breath: 'дыхание',
      FyActionType.audio: 'аудио «${audio?.title ?? action.group}»',
      FyActionType.journal: '«Хлебные крошки»: ${action.topic}',
      FyActionType.diary: 'запись в «Путь»',
      FyActionType.course: 'программа ${card.courseId}',
      FyActionType.helpline: 'страница помощи',
    }[action.type];
    say('В приложении откроется: $what');
  }
}

class _ForYouReviewScreenState extends State<ForYouReviewScreen> {
  bool _free = false;

  @override
  Widget build(BuildContext context) {
    final muted = courseCaption().copyWith(color: AppColors.textSecondary, height: 1.45);
    final samples = ForYouSamples.all(DateTime.now());
    final messenger = ScaffoldMessenger.of(context);
    final delegate = _PreviewDelegate((m) => messenger.showSnackBar(SnackBar(content: Text(m))), _free);
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.background,
        elevation: 0,
        iconTheme: IconThemeData(color: AppColors.textPrimary),
        title: Text('Проверка карточек', style: TextStyle(color: AppColors.textPrimary, fontSize: getFontSize(17))),
      ),
      body: SafeArea(
        child: ListView(
          padding: getPadding(left: 16, right: 16, bottom: 28),
          children: [
            Text('Выдуманные данные. Ответы не сохраняются, ничего не открывается.', style: muted),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: Text('Как в бесплатном тарифе', style: muted.copyWith(color: AppColors.textPrimary)),
              value: _free,
              activeColor: AppColors.primary,
              onChanged: (v) => setState(() => _free = v),
            ),
            for (final s in samples) _sample(s, delegate, muted),
          ],
        ),
      ),
    );
  }

  Widget _sample(ForYouSample s, ForYouDelegate delegate, TextStyle muted) {
    // The sample's own card, even when another rule would be offered first.
    ForYouCard? card = ForYouEngine.pick(s.input);
    if (card?.type != s.expected) {
      for (final c in ForYouEngine.observations(s.input)) {
        if (c.type == s.expected) {
          card = c;
          break;
        }
      }
    }
    return Padding(
      padding: getPadding(top: 18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(s.title, style: muted.copyWith(color: AppColors.textPrimary, fontWeight: FontWeight.w600)),
          Text('Правило: ${s.rule}', style: muted),
          if (card == null || card.type != s.expected)
            Text('Карточка не появилась', style: muted.copyWith(color: Colors.red))
          else
            Builder(builder: (context) {
              final text = forYouText(card!,
                  courseTitle: card.courseId.isEmpty ? '' : 'После расставания. Вернуться к себе');
              return ForYouCardTile(
                  text: text, onTap: () => ForYouSheet.show(context, card!, text, delegate: delegate));
            }),
        ],
      ),
    );
  }
}
