import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/foundation.dart' show kDebugMode;
import 'package:flutter/material.dart';
import 'package:riva_psy/core/app_export.dart';
import 'package:riva_psy/core/services/personalization/for_you_store.dart';
import 'package:riva_psy/core/services/personalization/helpful_time.dart';
import 'package:riva_psy/core/services/personalization/my_words.dart';
import 'package:riva_psy/core/services/personalization/practice_marks.dart';
import 'package:riva_psy/theme/app_colors.dart';

import '../../recomendation/recomendation_screen/working_out/programs/widgets/course_ui.dart';
import '../my_words_screen/my_words_screen.dart';
import 'for_you_review_screen.dart';

/// Settings of «Для вас»: what it uses, that it stays on the phone, the two
/// switches, «Мои слова» and "erase everything". The selection itself shows up
/// where it is needed (main screen card, today's set, «Мне тяжело сейчас»),
/// not as one more list here.
class WhatHelpsScreen extends StatefulWidget {
  const WhatHelpsScreen({Key? key}) : super(key: key);

  @override
  State<WhatHelpsScreen> createState() => _WhatHelpsScreenState();
}

class _WhatHelpsScreenState extends State<WhatHelpsScreen> {
  bool _questions = true;
  bool _ask = true;
  bool _loaded = false;

  /// The reminder the person switched on (if any) and the time of day their own
  /// marks point to (null until they say something).
  HelpfulReminder _reminder = const HelpfulReminder();
  HelpfulTime? _suggested;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final questions = await ForYouStore.questionsOn();
    final ask = await PracticeMarks.askEnabled();
    final reminder = await HelpfulReminder.load();
    final suggested = HelpfulTime.find(await PracticeMarks.all(), now: DateTime.now());
    if (!mounted) return;
    setState(() {
      _questions = questions;
      _ask = ask;
      _reminder = reminder;
      _suggested = suggested;
      _loaded = true;
    });
  }

  static String _time(int h, int m) => '${h.toString().padLeft(2, '0')}:${m.toString().padLeft(2, '0')}';

  Future<bool> _enableReminder(int hour, int minute, String part) async {
    final ok = await HelpfulReminder.enable(
        hour: hour, minute: minute, part: part, title: 'RIVA PSY', body: 'ht_notif_body'.tr());
    if (!mounted) return ok;
    if (!ok) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('ht_denied'.tr())));
      return false;
    }
    _reminder = await HelpfulReminder.load();
    if (mounted) setState(() {});
    return true;
  }

  Future<void> _pickTime() async {
    final picked = await showTimePicker(
        context: context, initialTime: TimeOfDay(hour: _reminder.hour, minute: _reminder.minute));
    if (picked == null) return;
    await _enableReminder(picked.hour, picked.minute, _reminder.part);
  }

  Future<void> _confirmClear() async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('wh_clear_title'.tr()),
        content: Text('wh_clear_body'.tr()),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: Text('cancel'.tr())),
          TextButton(onPressed: () => Navigator.pop(ctx, true), child: Text('delete'.tr())),
        ],
      ),
    );
    if (ok != true) return;
    await PersonalizationData.eraseAll();
    await _load();
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('wh_cleared'.tr())));
    }
  }

  @override
  Widget build(BuildContext context) {
    final body = AppStyle.txtSFProDisplayLight16.copyWith(color: AppColors.textPrimary, height: 1.5);
    final muted = courseCaption().copyWith(color: AppColors.textSecondary, height: 1.5);
    Widget link(String label, VoidCallback onTap, {Color? color, bool underline = false}) => TextButton(
          onPressed: onTap,
          style: TextButton.styleFrom(padding: EdgeInsets.zero, alignment: Alignment.centerLeft),
          child: Text(label,
              style: body.copyWith(
                  color: color ?? AppColors.primary,
                  decoration: underline ? TextDecoration.underline : null,
                  fontSize: getFontSize(15))),
        );
    Widget toggle(String title, String sub, bool value, ValueChanged<bool> onChanged) => SwitchListTile(
          contentPadding: EdgeInsets.zero,
          title: Text(title, style: body),
          subtitle: Text(sub, style: muted),
          value: value,
          activeColor: AppColors.primary,
          onChanged: onChanged,
        );
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.background,
        elevation: 0,
        iconTheme: IconThemeData(color: AppColors.textPrimary),
      ),
      body: SafeArea(
        child: !_loaded
            ? const SizedBox.shrink()
            : SingleChildScrollView(
                padding: getPadding(left: 20, right: 20, top: 4, bottom: 28),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('fy_title'.tr(),
                        style: AppStyle.txtH1.copyWith(color: AppColors.textPrimary, height: 1.15)),
                    SizedBox(height: getVerticalSize(12)),
                    Text('fy_intro'.tr(), style: body),
                    SizedBox(height: getVerticalSize(10)),
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Icon(Icons.lock_outline_rounded, size: getSize(16), color: AppColors.primary),
                        SizedBox(width: getHorizontalSize(8)),
                        Expanded(child: Text('fy_privacy'.tr(), style: muted)),
                      ],
                    ),
                    SizedBox(height: getVerticalSize(10)),
                    Text('fy_not_medical'.tr(), style: muted),
                    SizedBox(height: getVerticalSize(20)),
                    toggle('fy_questions_switch'.tr(), 'fy_questions_sub'.tr(), _questions, (v) async {
                      await ForYouStore.setQuestionsOn(v);
                      setState(() => _questions = v);
                    }),
                    toggle('wh_ask_switch'.tr(), 'fy_ask_sub'.tr(), _ask, (v) async {
                      await PracticeMarks.setAskEnabled(v);
                      setState(() => _ask = v);
                    }),
                    // Only when the person's own marks point to a time of day, or
                    // when they have already switched it on.
                    if (_reminder.on || _suggested != null) ...[
                      toggle(
                          'ht_title'.tr(),
                          _reminder.on
                              ? 'ht_on_sub'.tr(namedArgs: {'time': _time(_reminder.hour, _reminder.minute)})
                              : 'ht_suggest_${_suggested!.part}'.tr() +
                                  ' ' +
                                  'ht_ask'.tr(namedArgs: {'time': _time(_suggested!.hour, _suggested!.minute)}),
                          _reminder.on, (v) async {
                        if (v) {
                          final t = _suggested!;
                          await _enableReminder(t.hour, t.minute, t.part);
                        } else {
                          await HelpfulReminder.disable();
                          _reminder = const HelpfulReminder();
                          if (mounted) setState(() {});
                        }
                      }),
                      if (_reminder.on) link('ht_change'.tr(), _pickTime),
                    ],
                    SizedBox(height: getVerticalSize(6)),
                    link('mw_title'.tr(),
                        () => Navigator.push(context, MaterialPageRoute(builder: (_) => const MyWordsScreen()))),
                    link('wh_clear'.tr(), _confirmClear, color: AppColors.textSecondary, underline: true),
                    // Debug builds only: every card on made-up data.
                    if (kDebugMode)
                      link(
                          'Проверка карточек (только дебаг)',
                          () => Navigator.push(
                              context, MaterialPageRoute(builder: (_) => const ForYouReviewScreen()))),
                  ],
                ),
              ),
      ),
    );
  }
}
