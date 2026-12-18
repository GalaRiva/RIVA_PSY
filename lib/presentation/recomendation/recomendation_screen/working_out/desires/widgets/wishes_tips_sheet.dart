import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:riva_psy/core/app_export.dart';
import 'package:riva_psy/theme/app_colors.dart';
import 'package:riva_psy/presentation/recomendation/recomendation_screen/working_out/programs/widgets/course_ui.dart';

import 'package:riva_psy/widgets/calm_ui.dart';

/// "How it works": five short tips, one at a time, swiped or stepped through.
/// Opens from the bottom, so the exercise page itself stays short.
Future<void> showWishesTips(BuildContext context, {required VoidCallback onStart}) {
  final page = context;
  return showDesireSheet<void>(
    context,
    maxHeight: 0.86,
    builder: (sheet) => _WishesTips(
      onStart: () {
        Navigator.pop(sheet);
        onStart();
      },
      onReminders: () {
        Navigator.pop(sheet);
        Navigator.pushNamed(page, AppRoutes.reminders);
      },
    ),
  );
}

// The pictures keep their own proportions (they used to be shown whole too).
const _ratios = [1 / 1, 3 / 2, 1 / 1, 1 / 1, 290 / 180];
const _images = [
  'assets/images/desires/desires_detail_1.png',
  'assets/images/desires/desires_detail_2.png',
  'assets/images/desires/desires_detail_3.png',
  'assets/images/desires/desires_detail_4.png',
  'assets/images/desires/desires_detail_5.png',
];

class _WishesTips extends StatefulWidget {
  final VoidCallback onStart;
  final VoidCallback onReminders;
  const _WishesTips({required this.onStart, required this.onReminders});

  @override
  State<_WishesTips> createState() => _WishesTipsState();
}

class _WishesTipsState extends State<_WishesTips> {
  final _pages = PageController();
  int _index = 0;

  @override
  void dispose() {
    _pages.dispose();
    super.dispose();
  }

  Widget _tip(int i) {
    switch (i) {
      case 0:
        return Text('get_start_with_simple_things'.tr().trim(), style: deBody());
      case 1:
        return Text('what_concrete'.tr().trim(), style: deBody());
      case 2:
        return Text('tastes_and_preferences'.tr().trim(), style: deBody());
      case 3:
        return Text('if_difficult'.tr().trim(), style: deBody());
      default:
        return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text('recommendation_for_efficiency'.tr(), style: deLabel()),
          const SizedBox(height: 8),
          Text('set_timer'.tr().trim(), style: deBody()),
          const SizedBox(height: 10),
          Wrap(crossAxisAlignment: WrapCrossAlignment.center, children: [
            Text('or'.tr(), style: deBody()),
            const SizedBox(width: 5),
            InkWell(
              onTap: widget.onReminders,
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 6),
                child: Text('reminders_in_app'.tr().trim(),
                    style: deBody().copyWith(color: AppColors.primary, fontWeight: FontWeight.w600)),
              ),
            ),
          ]),
          const SizedBox(height: 6),
          Text('in_order_to_pay_attention'.tr().trim(), style: deBody()),
        ]);
    }
  }

  @override
  Widget build(BuildContext context) {
    final last = _index == _images.length - 1;
    return Padding(
      padding: EdgeInsets.only(bottom: sheetBottomInset(context)),
      child: Column(children: [
      const SizedBox(height: 10),
      Container(
          width: 42,
          height: 4,
          decoration: BoxDecoration(color: AppColors.divider, borderRadius: BorderRadius.circular(2))),
      Padding(
        padding: const EdgeInsets.fromLTRB(24, 18, 24, 0),
        child: Row(children: [
          Expanded(child: Text('desire_how_it_works'.tr(), style: deTitle().copyWith(fontSize: 21))),
          Text('desire_tip_of'.tr(args: ['${_index + 1}', '${_images.length}']), style: deQuiet()),
        ]),
      ),
      Expanded(
        child: PageView.builder(
          key: const Key('tips_pages'),
          controller: _pages,
          itemCount: _images.length,
          onPageChanged: (i) => setState(() => _index = i),
          itemBuilder: (_, i) => SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(24, 20, 24, 8),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              DesireHero(asset: _images[i], aspect: _ratios[i], maxHeight: 300),
              const SizedBox(height: 16),
              _tip(i),
            ]),
          ),
        ),
      ),
      Row(mainAxisAlignment: MainAxisAlignment.center, children: [
        for (var i = 0; i < _images.length; i++)
          AnimatedContainer(
            duration: const Duration(milliseconds: 200),
            margin: const EdgeInsets.symmetric(horizontal: 3),
            width: i == _index ? 20 : 7,
            height: 7,
            decoration: BoxDecoration(
                color: i == _index ? AppColors.primary : AppColors.divider, borderRadius: BorderRadius.circular(4)),
          ),
      ]),
      Padding(
        padding: const EdgeInsets.fromLTRB(24, 14, 24, 18),
        child: Row(children: [
          Expanded(child: CapsuleButton(label: 'start'.tr(), outlined: !last, onTap: widget.onStart)),
          if (!last) ...[
            const SizedBox(width: 10),
            Expanded(
              child: CapsuleButton(
                label: 'continue'.tr(),
                onTap: () => _pages.nextPage(duration: const Duration(milliseconds: 280), curve: Curves.easeOutCubic),
              ),
            ),
          ],
        ]),
      ),
    ]),
    );
  }
}
