import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:riva_psy/presentation/recomendation/recomendation_screen/working_out/happiness_in_focus/super_quest/cubit/cubit.dart';
import 'package:riva_psy/presentation/recomendation/recomendation_screen/working_out/happiness_in_focus/super_quest/cubit/state.dart';
import 'package:riva_psy/presentation/recomendation/recomendation_screen/working_out/programs/widgets/course_ui.dart';
import 'package:riva_psy/theme/app_colors.dart';
import 'package:riva_psy/widgets/calm_ui.dart';

import '../../../../../../../core/utils/image_constant.dart';

/// "Three days without complaints": one calm card with three circles for the
/// days, one button for today, and the rules under "Rules".
class SuperQuestPage extends StatelessWidget {
  final SuperQuestCubit? cubit;
  const SuperQuestPage({Key? key, this.cubit}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    final card = BlocBuilder<SuperQuestCubit, SuperQuestState>(
      builder: (context, state) => CalmDialogCard(
        child: state.loaded ? (state.completed ? _Finished(state: state) : _Today(state: state)) : const SizedBox(height: 120),
      ),
    );
    if (cubit != null) return BlocProvider.value(value: cubit!, child: card);
    return BlocProvider(create: (_) => SuperQuestCubit(), child: card);
  }
}

class _Header extends StatelessWidget {
  final String title;
  const _Header({required this.title});

  @override
  Widget build(BuildContext context) => Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Expanded(child: Padding(padding: const EdgeInsets.only(top: 6), child: Text(title, style: deTitle().copyWith(fontSize: 23)))),
        IconButton(
          key: const Key('quest_close'),
          tooltip: 'close'.tr(),
          onPressed: () => Navigator.pop(context),
          icon: const Icon(Icons.close_rounded, color: AppColors.textSecondary),
        ),
      ]);
}

/// Three circles: the days done are filled, the day on hand is outlined.
class DayDots extends StatelessWidget {
  final int streak;
  final bool doneToday;
  const DayDots({Key? key, required this.streak, required this.doneToday}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Row(mainAxisAlignment: MainAxisAlignment.center, children: [
      for (var i = 0; i < SuperQuestState.days; i++) ...[
        if (i > 0) const SizedBox(width: 16),
        _dot(i),
      ],
    ]);
  }

  Widget _dot(int i) {
    final done = i < streak;
    final current = i == streak && !doneToday;
    return AnimatedContainer(
      key: Key(done ? 'dot_done_$i' : 'dot_open_$i'),
      duration: const Duration(milliseconds: 300),
      curve: Curves.easeOutBack,
      width: 58,
      height: 58,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: done ? AppColors.primary : (current ? Colors.white : AppColors.divider.withOpacity(0.7)),
        border: current ? Border.all(color: AppColors.primary, width: 2) : null,
        boxShadow: done ? [BoxShadow(color: AppColors.primary.withOpacity(0.25), blurRadius: 12, offset: const Offset(0, 4))] : null,
      ),
      alignment: Alignment.center,
      child: done
          ? const Icon(Icons.check_rounded, color: Colors.white, size: 28)
          : Text('${i + 1}',
              style: deTitle().copyWith(fontSize: 20, color: current ? AppColors.primary : AppColors.textSecondary)),
    );
  }
}

class _Today extends StatelessWidget {
  final SuperQuestState state;
  const _Today({required this.state});

  String get _image => [
        ImageConstant.superQuestMiddle1,
        ImageConstant.superQuestMiddle2,
        ImageConstant.superQuestMiddle3,
      ][state.currentDay - 1];

  String get _quote => ['you_will_pride', 'in_principe_we_should', 'i_cant_anticipate'][state.currentDay - 1].tr();

  @override
  Widget build(BuildContext context) {
    final cubit = context.read<SuperQuestCubit>();
    return Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
      _Header(title: 'three_days_without_complaints'.tr()),
      const SizedBox(height: 6),
      Text('without_complaints'.tr().replaceAll(RegExp(r'\s*\n\s*'), ' ').trim(), style: deLead()),
      if (state.brokeOff) ...[
        const SizedBox(height: 14),
        Container(
          key: const Key('quest_gap'),
          width: double.infinity,
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(color: AppColors.primaryLight.withOpacity(0.6), borderRadius: BorderRadius.circular(18)),
          child: Text('quest_gap'.tr(), style: deQuiet().copyWith(fontSize: 14.5)),
        ),
      ],
      const SizedBox(height: 18),
      DesireHero(asset: _image, aspect: 230 / 105, maxHeight: 220),
      const SizedBox(height: 22),
      DayDots(streak: state.streak, doneToday: state.doneToday),
      const SizedBox(height: 10),
      Center(child: Text('quest_day_of'.tr(args: ['${state.currentDay}']), style: deQuiet())),
      const SizedBox(height: 18),
      if (state.doneToday) ...[
        Center(child: Text('quest_today_done'.tr(), style: deLabel(), textAlign: TextAlign.center)),
        Center(
          child: TextButton(
            key: const Key('quest_undo'),
            onPressed: cubit.unmarkToday,
            child: Text('cancel_result'.tr(), style: deQuiet()),
          ),
        ),
      ] else
        CapsuleButton(label: 'quest_today_ok'.tr(), onTap: cubit.markToday),
      const SizedBox(height: 4),
      Reveal(
        label: 'quest_rules'.tr(),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text('three_days_without_one_complaints'.tr().trim(), style: deBody()),
          const SizedBox(height: 12),
          Text('during_the_first_attempts'.tr().trim(), style: deBody()),
          const SizedBox(height: 12),
          Text('quest_very_difficult'.tr().trim(), style: deBody()),
          const SizedBox(height: 12),
          Text(_quote.trim(), style: deQuiet().copyWith(fontStyle: FontStyle.italic)),
        ]),
      ),
      if (state.streak > 0)
        Align(
          alignment: Alignment.centerLeft,
          child: TextButton(
            key: const Key('quest_restart'),
            onPressed: cubit.restart,
            child: Text('quest_restart'.tr(), style: deQuiet()),
          ),
        ),
    ]);
  }
}

class _Finished extends StatelessWidget {
  final SuperQuestState state;
  const _Finished({required this.state});

  @override
  Widget build(BuildContext context) {
    final cubit = context.read<SuperQuestCubit>();
    return Column(mainAxisSize: MainAxisSize.min, children: [
      _Header(title: 'three_days_without_complaints'.tr()),
      const SizedBox(height: 4),
      Text('best_praise'.tr(), style: deLead(), textAlign: TextAlign.center),
      const SizedBox(height: 18),
      const DesireHero(asset: ImageConstant.superQuestComplete, aspect: 1, maxHeight: 240),
      const SizedBox(height: 20),
      DayDots(streak: state.streak, doneToday: true),
      const SizedBox(height: 22),
      CapsuleButton(
        label: 'done'.tr().toUpperCase(),
        onTap: () async {
          await cubit.complete();
          if (context.mounted) Navigator.pop(context);
        },
      ),
    ]);
  }
}
