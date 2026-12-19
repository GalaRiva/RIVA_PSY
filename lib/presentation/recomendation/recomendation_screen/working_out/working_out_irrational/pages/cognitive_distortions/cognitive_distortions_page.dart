import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:riva_psy/core/app_export.dart';
import 'package:riva_psy/presentation/recomendation/recomendation_screen/working_out/working_out_irrational/bloc/cubit.dart';
import 'package:riva_psy/presentation/recomendation/recomendation_screen/working_out/working_out_irrational/bloc/state.dart';
import 'package:riva_psy/presentation/recomendation/recomendation_screen/working_out/programs/widgets/course_ui.dart';
import 'package:riva_psy/theme/app_colors.dart';
import 'package:riva_psy/widgets/calm_ui.dart';

import '../../../guided_journals/widgets/guided_journal_audio_player.dart';
import 'cognitive_distortion_option.dart';
import 'recommended_distortion_audio.dart';

// Optional naming step between "Оспорить мысль" and writing out why —
// lets the user attach standard CBT vocabulary (Beck/Burns) to the
// automatic thought they just confirmed, before explaining it. Entirely
// skippable; nothing here blocks the exercise.
class CognitiveDistortionsPage extends StatefulWidget {
  @override
  State<CognitiveDistortionsPage> createState() =>
      _CognitiveDistortionsPageState();
}

class _CognitiveDistortionsPageState extends State<CognitiveDistortionsPage> {
  late Set<String> _selected;
  // The patterns whose meaning and example are opened.
  final Set<String> _opened = {};

  @override
  void initState() {
    super.initState();
    final cubit = context.read<WorkingOutIrrationalCubit>();
    _selected = Set<String>.from(
        cubit.state.spendRecordModel?.cognitiveDistortions ?? const <String>[]);
  }

  void _continue({required bool skip}) {
    final cubit = context.read<WorkingOutIrrationalCubit>();
    cubit.fillSpendRecordModel(
      cognitiveDistortions: skip ? const <String>[] : _selected.toList(),
    );
    cubit.goToNextState(WorkingOutIrrationalStage.recordThought);
  }

  @override
  Widget build(BuildContext context) {
    return DesireFrame(
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('cognitive_distortions_title'.tr(), style: deTitle().copyWith(fontSize: 23)),
          const SizedBox(height: 8),
          Text('cognitive_distortions_subtitle'.tr(), style: deQuiet()),
          const SizedBox(height: 18),
          ..._buildOptionWidgets(),
        ],
      ),
      actions: Column(mainAxisSize: MainAxisSize.min, children: [
        if (_selected.isNotEmpty)
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: Text('cognitive_distortions_warm_note'.tr(),
                style: deQuiet().copyWith(fontSize: 13, fontStyle: FontStyle.italic)),
          ),
        CapsuleButton(
          key: const Key('distortions_continue'),
          label: 'continue'.tr().toUpperCase(),
          onTap: () => _continue(skip: false),
        ),
        const SizedBox(height: 8),
        CapsuleButton(
          key: const Key('distortions_skip'),
          label: 'cognitive_distortions_skip'.tr(),
          outlined: true,
          onTap: () => _continue(skip: true),
        ),
      ]),
    );
  }

  List<Widget> _buildOptionWidgets() {
    final widgets = <Widget>[];
    String? lastGroup;
    for (final option in CognitiveDistortionOption.all) {
      if (option.groupKey != null && option.groupKey != lastGroup) {
        widgets.add(Padding(
          padding: const EdgeInsets.only(top: 8, bottom: 8),
          child: Text('cognitive_distortion_group_${option.groupKey}'.tr(), style: deLabel()),
        ));
      }
      lastGroup = option.groupKey;
      widgets.add(_buildCard(option));
    }
    return widgets;
  }

  void _toggle(String key) => setState(() {
        if (!_selected.remove(key)) _selected.add(key);
      });

  /// One pattern: its name and a round tick; a small arrow on the right opens
  /// what it means and an example.
  Widget _buildCard(CognitiveDistortionOption option) {
    final selected = _selected.contains(option.key);
    final open = _opened.contains(option.key);
    final title = 'cognitive_distortion_${option.key}_title'.tr();
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Material(
        color: selected ? AppColors.primaryLight : Colors.white,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(22),
          side: BorderSide(color: selected ? AppColors.primary.withOpacity(0.55) : AppColors.divider),
        ),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            Expanded(
              child: Semantics(
                checked: selected,
                child: InkWell(
                  key: Key('distortion_${option.key}'),
                  customBorder: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
                  onTap: () => _toggle(option.key),
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(minHeight: 56),
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(16, 10, 4, 10),
                      child: Row(children: [
                        AnimatedContainer(
                          duration: const Duration(milliseconds: 160),
                          width: 24,
                          height: 24,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: selected ? AppColors.primary : Colors.transparent,
                            border: Border.all(
                                color: selected ? AppColors.primary : AppColors.textSecondary, width: 1.4),
                          ),
                          child: selected ? const Icon(Icons.check_rounded, size: 17, color: Colors.white) : null,
                        ),
                        const SizedBox(width: 14),
                        Expanded(child: Text(title, style: deBody().copyWith(fontWeight: FontWeight.w600))),
                      ]),
                    ),
                  ),
                ),
              ),
            ),
            IconButton(
              key: Key('distortion_more_${option.key}'),
              tooltip: 'distortion_details'.tr(),
              onPressed: () => setState(() {
                if (!_opened.remove(option.key)) _opened.add(option.key);
              }),
              icon: Icon(open ? Icons.keyboard_arrow_up_rounded : Icons.keyboard_arrow_down_rounded,
                  color: AppColors.primary),
            ),
          ]),
          AnimatedSize(
            duration: const Duration(milliseconds: 220),
            curve: Curves.easeOutCubic,
            alignment: Alignment.topCenter,
            child: open
                ? Padding(
                    padding: const EdgeInsets.fromLTRB(54, 0, 18, 14),
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text('cognitive_distortion_${option.key}_definition'.tr(), style: deBody()),
                      const SizedBox(height: 6),
                      Text('«${'cognitive_distortion_${option.key}_example'.tr()}»',
                          style: deQuiet().copyWith(fontStyle: FontStyle.italic)),
                    ]),
                  )
                : const SizedBox(width: double.infinity),
          ),
          if (selected && RecommendedDistortionAudio.hasRecommendation(option.key))
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 14),
              child: _RecommendedAudio(distortionKey: option.key),
            ),
        ]),
      ),
    );
  }
}

// A direct, specific audio recommendation for the one or two distortions
// that have one (currently just catastrophizing -> "Возврат в сейчас") —
// shown once the card is checked, not for every distortion.
class _RecommendedAudio extends StatelessWidget {
  final String distortionKey;
  const _RecommendedAudio({required this.distortionKey});

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<String?>(
      future: RecommendedDistortionAudio.urlFor(distortionKey),
      builder: (context, snapshot) {
        final url = snapshot.data;
        if (url == null || url.isEmpty) return const SizedBox.shrink();
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'cognitive_distortion_recommended_audio'.tr(),
              style: deQuiet(),
            ),
            SizedBox(height: 6),
            GuidedJournalAudioPlayer(url: url),
          ],
        );
      },
    );
  }
}
