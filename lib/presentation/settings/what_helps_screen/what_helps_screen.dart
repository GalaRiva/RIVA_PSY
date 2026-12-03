import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:riva_psy/core/app_export.dart';
import 'package:riva_psy/core/services/personalization/my_words.dart';
import 'package:riva_psy/core/services/personalization/practice_insights.dart';
import 'package:riva_psy/core/services/personalization/practice_marks.dart';
import 'package:riva_psy/theme/app_colors.dart';

import '../../recomendation/recomendation_screen/working_out/programs/widgets/course_ui.dart';
import '../my_words_screen/my_words_screen.dart';

/// "Что помогает мне": what the person's own «помогло / немного / нет» marks
/// say so far. Everything is computed and kept on this phone; the person can
/// switch the question off or erase every mark here.
class WhatHelpsScreen extends StatefulWidget {
  const WhatHelpsScreen({Key? key}) : super(key: key);

  @override
  State<WhatHelpsScreen> createState() => _WhatHelpsScreenState();
}

class _WhatHelpsScreenState extends State<WhatHelpsScreen> {
  List<PracticeMark> _marks = [];
  bool _ask = true;
  bool _loaded = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final marks = await PracticeMarks.all();
    final ask = await PracticeMarks.askEnabled();
    if (!mounted) return;
    setState(() {
      _marks = marks;
      _ask = ask;
      _loaded = true;
    });
  }

  String _what(PracticeInsight i) => 'wh_kind_${i.what}'.tr();

  String _groupName(String group) => wordGroupName(group);

  String _line(PracticeInsight i) {
    if (i.type == 'word_group') {
      return 'wh_word_group'.tr(namedArgs: {'word': i.word ?? '', 'group': _groupName(i.what)});
    }
    if (i.type == 'word_kind') {
      return 'wh_word_kind'.tr(namedArgs: {'word': i.word ?? '', 'what': _what(i)});
    }
    if (i.type == 'kind_in_part') {
      return 'wh_kind_in_part'.tr(namedArgs: {'part': 'wh_part_${i.part}'.tr(), 'what': _what(i)});
    }
    return 'wh_group_overall'.tr(namedArgs: {'group': _groupName(i.what)});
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
    final insights = PracticeInsights.build(_marks);
    final body = AppStyle.txtSFProDisplayLight16.copyWith(color: AppColors.textPrimary, height: 1.5);
    final muted = courseCaption().copyWith(color: AppColors.textSecondary, height: 1.5);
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
                    Text('wh_title'.tr(),
                        style: AppStyle.txtH1.copyWith(color: AppColors.textPrimary, height: 1.15)),
                    SizedBox(height: getVerticalSize(12)),
                    Text('wh_intro'.tr(), style: body),
                    SizedBox(height: getVerticalSize(10)),
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Icon(Icons.lock_outline_rounded, size: getSize(16), color: AppColors.primary),
                        SizedBox(width: getHorizontalSize(8)),
                        Expanded(child: Text('wh_privacy'.tr(), style: muted)),
                      ],
                    ),
                    SizedBox(height: getVerticalSize(22)),
                    Text('wh_count'.tr(namedArgs: {'n': '${_marks.length}'}),
                        style: muted.copyWith(letterSpacing: 0.4)),
                    SizedBox(height: getVerticalSize(8)),
                    if (insights.isEmpty)
                      Text('wh_empty'.tr(), style: body.copyWith(color: AppColors.textSecondary))
                    else
                      for (final i in insights)
                        Padding(
                          padding: getPadding(bottom: 10),
                          child: Container(
                            width: double.infinity,
                            padding: getPadding(left: 16, right: 16, top: 14, bottom: 14),
                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(18),
                              border: Border.all(color: AppColors.primary.withOpacity(0.18)),
                            ),
                            child: Text(_line(i), style: body),
                          ),
                        ),
                    if (insights.isNotEmpty) ...[
                      SizedBox(height: getVerticalSize(4)),
                      Text('wh_basis'.tr(), style: muted),
                    ],
                    SizedBox(height: getVerticalSize(26)),
                    SwitchListTile(
                      contentPadding: EdgeInsets.zero,
                      title: Text('wh_ask_switch'.tr(), style: body),
                      value: _ask,
                      activeColor: AppColors.primary,
                      onChanged: (v) async {
                        await PracticeMarks.setAskEnabled(v);
                        setState(() => _ask = v);
                      },
                    ),
                    SizedBox(height: getVerticalSize(6)),
                    TextButton(
                      onPressed: () => Navigator.push(
                          context, MaterialPageRoute(builder: (_) => const MyWordsScreen())),
                      style: TextButton.styleFrom(padding: EdgeInsets.zero, alignment: Alignment.centerLeft),
                      child: Text('mw_title'.tr(),
                          style: body.copyWith(color: AppColors.primary, fontSize: getFontSize(15))),
                    ),
                    TextButton(
                        onPressed: _confirmClear,
                        style: TextButton.styleFrom(padding: EdgeInsets.zero, alignment: Alignment.centerLeft),
                        child: Text('wh_clear'.tr(),
                            style: body.copyWith(
                                color: AppColors.textSecondary,
                                decoration: TextDecoration.underline,
                                fontSize: getFontSize(15))),
                      ),
                  ],
                ),
              ),
      ),
    );
  }
}
