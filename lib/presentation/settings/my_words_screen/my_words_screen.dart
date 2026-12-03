import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:riva_psy/core/app_export.dart';
import 'package:riva_psy/core/services/personalization/my_words.dart';
import 'package:riva_psy/theme/app_colors.dart';

import '../../recomendation/recomendation_screen/working_out/programs/widgets/course_ui.dart';

/// Audio groups a word can be "closest to" (the audio tabs).
const kWordGroups = [
  'panic', 'fear2', 'wrath', 'sorrow', 'loneliness', 'guilt', 'resentment', 'uncertainty', 'lostness',
  'laziness', 'disgust', 'depression',
];

// The label of an audio group ("meditation" has no translation key of its own).
String wordGroupName(String g) {
  final key = g == 'meditation' ? 'meditations' : g;
  final t = key.tr();
  return t == key ? g : t;
}

/// Asks for a word (and what it is closest to) in a small sheet. Returns true
/// when something was saved.
Future<bool> showWordSheet(BuildContext context, {MyWord? edit}) async {
  final saved = await showModalBottomSheet<bool>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (_) => _WordSheet(edit: edit),
  );
  return saved == true;
}

class _WordSheet extends StatefulWidget {
  final MyWord? edit;
  const _WordSheet({this.edit});

  @override
  State<_WordSheet> createState() => _WordSheetState();
}

class _WordSheetState extends State<_WordSheet> {
  late final TextEditingController _c = TextEditingController(text: widget.edit?.word ?? '');
  String? _group;
  String? _error;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    _group = widget.edit?.group;
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (_busy) return;
    setState(() => _busy = true);
    final problem = await MyWords.save(_c.text, group: _group, id: widget.edit?.id);
    if (!mounted) return;
    if (problem == null) {
      Navigator.pop(context, true);
      return;
    }
    setState(() {
      _busy = false;
      _error = {
        WordProblem.tooShort: 'mw_too_short',
        WordProblem.exists: 'mw_exists',
        WordProblem.limit: 'mw_limit',
      }[problem]!
          .tr();
    });
  }

  Widget _chip(String label, bool on, VoidCallback onTap) => GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: Container(
          constraints: BoxConstraints(minHeight: getVerticalSize(40)),
          padding: EdgeInsets.symmetric(horizontal: getHorizontalSize(12)),
          alignment: Alignment.center,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(20),
            color: on ? AppColors.primary : Colors.white,
            border: Border.all(color: on ? AppColors.primary : AppColors.primary.withOpacity(0.3)),
          ),
          child: Text(label,
              style: AppStyle.txtSFProDisplayLight16
                  .copyWith(color: on ? Colors.white : AppColors.textPrimary, fontSize: getFontSize(14))),
        ),
      );

  @override
  Widget build(BuildContext context) {
    final body = AppStyle.txtSFProDisplayLight16.copyWith(color: AppColors.textPrimary, height: 1.4);
    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom),
      child: Container(
        decoration: const BoxDecoration(
          color: Color(0xFFF7FAF9),
          borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
        ),
        child: SafeArea(
          top: false,
          child: SingleChildScrollView(
            padding: getPadding(left: 20, right: 20, top: 18, bottom: 16),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('mw_add'.tr(), style: AppStyle.txtH2.copyWith(color: AppColors.textPrimary, fontWeight: FontWeight.w600)),
                SizedBox(height: getVerticalSize(12)),
                TextField(
                  controller: _c,
                  autofocus: true,
                  maxLength: MyWords.maxLength,
                  textCapitalization: TextCapitalization.none,
                  decoration: InputDecoration(
                    hintText: 'mw_hint'.tr(),
                    errorText: _error,
                    filled: true,
                    fillColor: Colors.white,
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
                  ),
                  onChanged: (_) => setState(() => _error = null),
                  onSubmitted: (_) => _save(),
                ),
                SizedBox(height: getVerticalSize(6)),
                Text('mw_close_to'.tr(), style: body.copyWith(fontWeight: FontWeight.w600)),
                SizedBox(height: getVerticalSize(8)),
                Wrap(spacing: getHorizontalSize(8), runSpacing: getVerticalSize(8), children: [
                  _chip('ds_emotion_none'.tr(), _group == null, () => setState(() => _group = null)),
                  for (final g in kWordGroups) _chip(wordGroupName(g), _group == g, () => setState(() => _group = g)),
                ]),
                SizedBox(height: getVerticalSize(16)),
                SizedBox(
                  width: double.infinity,
                  child: CapsuleButton(label: 'save'.tr(), onTap: _busy ? null : _save),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// «Мои слова»: the person's own names for their states.
class MyWordsScreen extends StatefulWidget {
  const MyWordsScreen({Key? key}) : super(key: key);

  @override
  State<MyWordsScreen> createState() => _MyWordsScreenState();
}

class _MyWordsScreenState extends State<MyWordsScreen> {
  List<MyWord> _words = [];
  bool _loaded = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final w = await MyWords.all();
    if (!mounted) return;
    setState(() {
      _words = w;
      _loaded = true;
    });
  }

  Future<void> _add() async {
    if (await showWordSheet(context)) _load();
  }

  Future<void> _edit(MyWord w) async {
    if (await showWordSheet(context, edit: w)) _load();
  }

  Future<void> _remove(MyWord w) async {
    await MyWords.remove(w.id);
    _load();
  }

  @override
  Widget build(BuildContext context) {
    final body = AppStyle.txtSFProDisplayLight16.copyWith(color: AppColors.textPrimary, height: 1.5);
    final muted = courseCaption().copyWith(color: AppColors.textSecondary, height: 1.5);
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.background,
        elevation: 0,
        iconTheme: IconThemeData(color: AppColors.textPrimary),
      ),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: getPadding(left: 20, right: 20, top: 8, bottom: 10),
          child: CapsuleButton(label: 'mw_add'.tr(), onTap: _add),
        ),
      ),
      body: SafeArea(
        child: !_loaded
            ? const SizedBox.shrink()
            : SingleChildScrollView(
                padding: getPadding(left: 20, right: 20, top: 4, bottom: 24),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('mw_title'.tr(), style: AppStyle.txtH1.copyWith(color: AppColors.textPrimary, height: 1.15)),
                    SizedBox(height: getVerticalSize(12)),
                    Text('mw_intro'.tr(), style: body),
                    SizedBox(height: getVerticalSize(10)),
                    Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Icon(Icons.lock_outline_rounded, size: getSize(16), color: AppColors.primary),
                      SizedBox(width: getHorizontalSize(8)),
                      Expanded(child: Text('mw_privacy'.tr(), style: muted)),
                    ]),
                    SizedBox(height: getVerticalSize(20)),
                    if (_words.isEmpty) Text('mw_empty'.tr(), style: body.copyWith(color: AppColors.textSecondary)),
                    for (final w in _words)
                      Padding(
                        padding: getPadding(bottom: 10),
                        child: Container(
                          padding: getPadding(left: 16, right: 6, top: 6, bottom: 6),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(18),
                            border: Border.all(color: AppColors.primary.withOpacity(0.18)),
                          ),
                          child: Row(children: [
                            Expanded(
                              child: InkWell(
                                onTap: () => _edit(w),
                                child: Padding(
                                  padding: getPadding(top: 8, bottom: 8),
                                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                                    Text('«${w.word}»', style: body.copyWith(fontWeight: FontWeight.w600)),
                                    if (w.group != null)
                                      Text('${'mw_close_to'.tr().replaceAll('…', '')} ${wordGroupName(w.group!)}'.trim(),
                                          style: muted),
                                  ]),
                                ),
                              ),
                            ),
                            IconButton(
                              tooltip: 'delete'.tr(),
                              onPressed: () => _remove(w),
                              icon: Icon(Icons.close_rounded, color: AppColors.textSecondary),
                            ),
                          ]),
                        ),
                      ),
                  ],
                ),
              ),
      ),
    );
  }
}
