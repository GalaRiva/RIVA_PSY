import 'package:easy_localization/easy_localization.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:riva_psy/core/app_export.dart';

import '../data/course_progress_store.dart';
import '../data/course_records.dart';
import '../models/course.dart';
import '../widgets/course_ui.dart';

// "Моя динамика": three quiet, purely descriptive views of the person's own
// entries — a weekly check-in with a small chart, the things that repeat in
// their chains, and how the strength of an urge changed during a pause. No
// goals, no thresholds, no scores; everything stays on the phone.
class CourseInsightsScreen extends StatefulWidget {
  final Course course;
  const CourseInsightsScreen({Key? key, required this.course}) : super(key: key);

  @override
  State<CourseInsightsScreen> createState() => _CourseInsightsScreenState();
}

class _CourseInsightsScreenState extends State<CourseInsightsScreen> {
  List<CourseCard> _cards = [];
  final Map<String, double> _weekly = {};
  bool _saving = false;
  bool _saved = false; // this week's marks are stored and not changed since

  // Dark glass over the course picture (see CourseBackdrop).
  bool get _d => widget.course.glass;

  @override
  void initState() {
    super.initState();
    for (final q in widget.course.weekly) {
      _weekly[q.id] = 5;
    }
    _reload();
  }

  Future<void> _reload() async {
    final c = await CourseProgressStore.cards(widget.course.id);
    if (mounted) setState(() => _cards = c);
  }

  List<CourseCard> _of(String type) => _cards.where((c) => c.cardType == type).toList();

  Future<void> _saveWeekly() async {
    setState(() => _saving = true);
    await CourseProgressStore.addCard(
      widget.course.id,
      CourseCard(
        id: DateTime.now().microsecondsSinceEpoch.toString(),
        cardType: 'weekly',
        round: 0,
        createdAt: DateTime.now(),
        values: {for (final q in widget.course.weekly) q.id: (_weekly[q.id] ?? 5).round().toString()},
      ),
    );
    for (final q in widget.course.weekly) {
      final rec = q.record;
      if (rec == null) continue;
      await CourseRecords.scale(
        course: widget.course,
        context: 'course_dynamics'.tr(),
        record: rec,
        value: (_weekly[q.id] ?? 5).round(),
        note: 'course_note_weekly'.tr(),
      );
    }
    await _reload();
    if (mounted) {
      setState(() {
        _saving = false;
        _saved = true;
      });
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('course_saved'.tr())));
    }
  }

  static const _seriesColors = [Color(0xFF1499A1), Color(0xFFC9A227), Color(0xFF7B6FA8), Color(0xFFC46B5A)];

  Widget _heading(String text) => Padding(
        padding: getPadding(top: 26, bottom: 10, left: 4),
        child: Text(text, style: AppStyle.txtH2.copyWith(color: courseText(_d), fontWeight: FontWeight.w600)),
      );

  List<CourseCard> get _history => _of('weekly').reversed.toList(); // oldest first

  // One card for the whole week: a short name, the number, a thin slider.
  Widget _weekCard() {
    final qs = widget.course.weekly;
    if (qs.isEmpty) return const SizedBox.shrink();
    final history = _history;
    final lastAt = history.isEmpty ? null : history.last.createdAt;
    String two(int n) => n.toString().padLeft(2, '0');
    return Padding(
      padding: getPadding(top: 18),
      child: SoftCard(
        radius: 26,
        padding: getPadding(left: 18, top: 16, right: 18, bottom: 16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.baseline,
              textBaseline: TextBaseline.alphabetic,
              children: [
                Expanded(
                  child: Text('course_dyn_this_week'.tr(),
                      style: AppStyle.txtH2.copyWith(color: courseText(_d), fontWeight: FontWeight.w600)),
                ),
                Text('course_dyn_scale'.tr(), style: courseCaption().copyWith(color: courseMuted(_d))),
              ],
            ),
            for (final q in qs) ...[
              SizedBox(height: getVerticalSize(14)),
              Row(
                children: [
                  Expanded(
                    child: Text(q.short, style: courseBody().copyWith(color: courseSoft(_d), height: 1.3)),
                  ),
                  SizedBox(width: getHorizontalSize(10)),
                  Text('${(_weekly[q.id] ?? 5).round()}',
                      style: AppStyle.txtH2.copyWith(color: courseAccent(_d), fontWeight: FontWeight.w600)),
                ],
              ),
              Semantics(
                label: q.label,
                child: SliderTheme(
                  data: SliderTheme.of(context).copyWith(
                      trackHeight: 4,
                      thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 9),
                      overlayShape: const RoundSliderOverlayShape(overlayRadius: 16),
                      tickMarkShape: SliderTickMarkShape.noTickMark),
                  child: SizedBox(
                    height: getVerticalSize(34),
                    child: Slider(
                      value: _weekly[q.id] ?? 5,
                      min: 0,
                      max: 10,
                      divisions: 10,
                      activeColor: courseAccent(_d),
                      inactiveColor: courseAccent(_d).withOpacity(0.18),
                      onChanged: (v) => setState(() {
                        _weekly[q.id] = v;
                        _saved = false;
                      }),
                    ),
                  ),
                ),
              ),
            ],
            SizedBox(height: getVerticalSize(16)),
            CapsuleButton(
                label: (_saved ? 'course_dyn_marked' : 'course_dyn_mark').tr(),
                icon: _saved ? Icons.check_rounded : null,
                onTap: _saving || _saved ? null : _saveWeekly),
            if (lastAt != null && !_saved) ...[
              SizedBox(height: getVerticalSize(8)),
              Center(
                child: Text(
                    'course_dyn_last_mark'.tr(namedArgs: {'date': '${two(lastAt.day)}.${two(lastAt.month)}'}),
                    style: courseCaption().copyWith(color: courseMuted(_d))),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _historySection() {
    final qs = widget.course.weekly;
    final history = _history;
    if (qs.isEmpty || history.length < 2) return const SizedBox.shrink();
    final last = history.length > 12 ? history.sublist(history.length - 12) : history;
    final small = courseCaption().copyWith(color: courseMuted(_d));
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _heading('course_dyn_history'.tr()),
        SoftCard(
          radius: 26,
          padding: getPadding(left: 16, top: 18, right: 16, bottom: 14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SizedBox(
                height: getVerticalSize(150),
                child: LineChart(
                  LineChartData(
                    minY: 0,
                    maxY: 10,
                    gridData: FlGridData(
                        show: true,
                        drawVerticalLine: false,
                        horizontalInterval: 5,
                        getDrawingHorizontalLine: (_) => FlLine(color: courseLine(_d), strokeWidth: 1)),
                    titlesData: const FlTitlesData(show: false),
                    borderData: FlBorderData(show: false),
                    lineTouchData: const LineTouchData(enabled: false),
                    lineBarsData: [
                      for (var qi = 0; qi < qs.length; qi++)
                        LineChartBarData(
                          spots: [
                            for (var i = 0; i < last.length; i++)
                              FlSpot(i.toDouble(), double.tryParse(last[i].values[qs[qi].id] ?? '') ?? 0),
                          ],
                          isCurved: true,
                          preventCurveOverShooting: true,
                          color: _seriesColors[qi % _seriesColors.length],
                          barWidth: 2.5,
                          dotData: const FlDotData(show: true),
                        ),
                    ],
                  ),
                ),
              ),
              SizedBox(height: getVerticalSize(14)),
              for (var qi = 0; qi < qs.length; qi++)
                Padding(
                  padding: getPadding(bottom: 6),
                  child: Row(
                    children: [
                      Container(
                          width: 10,
                          height: 10,
                          decoration: BoxDecoration(
                              shape: BoxShape.circle, color: _seriesColors[qi % _seriesColors.length])),
                      SizedBox(width: getHorizontalSize(8)),
                      Expanded(child: Text(qs[qi].short, style: small)),
                    ],
                  ),
                ),
              SizedBox(height: getVerticalSize(4)),
              Text('course_dyn_not_score'.tr(), style: small),
            ],
          ),
        ),
      ],
    );
  }

  bool get _hasChains => _of('chain').isNotEmpty || widget.course.steps.any((s) => s.task.cardType == 'chain');

  bool get _hasWaves =>
      _of('wave').isNotEmpty ||
      widget.course.tools.any((t) =>
          t.pages.any((p) => p.scaleId == 'before') && t.pages.any((p) => p.scaleId == 'after'));

  // What is not there yet, together in one quiet card with how far along it is,
  // instead of a heading and a grey sentence for each.
  Widget _laterCard() {
    final rows = <Widget>[];
    void add(IconData icon, String title, String how, int done, int total) {
      if (done >= total) return;
      rows.add(Padding(
        padding: getPadding(top: 14),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: getSize(38),
              height: getSize(38),
              decoration: BoxDecoration(shape: BoxShape.circle, color: courseTint(_d)),
              child: Icon(icon, size: getSize(19), color: courseAccent(_d)),
            ),
            SizedBox(width: getHorizontalSize(12)),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: courseBody().copyWith(color: courseText(_d), fontWeight: FontWeight.w600)),
                  SizedBox(height: getVerticalSize(2)),
                  Text(how, style: courseCaption().copyWith(color: courseMuted(_d))),
                ],
              ),
            ),
            SizedBox(width: getHorizontalSize(8)),
            Text('course_dyn_progress'.tr(namedArgs: {'done': '$done', 'total': '$total'}),
                style: courseCaption().copyWith(color: courseMuted(_d))),
          ],
        ),
      ));
    }

    if (widget.course.weekly.isNotEmpty) {
      add(Icons.show_chart_rounded, 'course_dyn_chart_title'.tr(), 'course_dyn_chart_how'.tr(), _history.length, 2);
    }
    if (_hasChains) {
      add(Icons.link_rounded, 'course_dyn_triggers'.tr(), 'course_dyn_triggers_how'.tr(), _of('chain').length, 3);
    }
    if (_hasWaves) {
      add(Icons.waves_rounded, 'course_dyn_wave'.tr(), 'course_dyn_wave_how'.tr(), _of('wave').length, 3);
    }
    if (rows.isEmpty) return const SizedBox.shrink();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _heading('course_dyn_later'.tr()),
        SoftCard(
          radius: 26,
          padding: getPadding(left: 16, top: 2, right: 16, bottom: 16),
          child: Column(children: rows),
        ),
      ],
    );
  }

  // Counts how many saved chains mention each word/phrase (split on commas),
  // per field, and lists what repeats.
  Widget _triggersSection() {
    final chains = _of('chain');
    if (chains.length < 3) return const SizedBox.shrink();
    final small = courseCaption().copyWith(color: courseMuted(_d));
    CourseTask? task;
    for (final s in widget.course.steps) {
      if (s.task.cardType == 'chain') task = s.task;
    }
    final fields = [
      for (final f in (task?.fields ?? <CourseField>[]))
        if (['situation', 'emotions', 'body'].contains(f.id)) f
    ];
    final blocks = <Widget>[];
    for (final f in fields) {
      final counts = <String, int>{};
      final display = <String, String>{};
      for (final c in chains) {
        final seen = <String>{};
        for (final raw in (c.values[f.id] ?? '').split(RegExp(r'[,;]'))) {
          final t = raw.trim();
          if (t.isEmpty) continue;
          final k = t.toLowerCase();
          if (seen.add(k)) {
            counts[k] = (counts[k] ?? 0) + 1;
            display.putIfAbsent(k, () => t);
          }
        }
      }
      final top = counts.entries.where((e) => e.value >= 2).toList()
        ..sort((a, b) => b.value.compareTo(a.value));
      if (top.isEmpty) continue;
      blocks.add(Padding(
        padding: getPadding(bottom: 12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(f.label, style: small),
            for (final e in top.take(3))
              Padding(
                padding: getPadding(top: 6),
                child: Row(
                  children: [
                    SizedBox(
                      width: getHorizontalSize(140),
                      child: Text(display[e.key]!,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: courseBody().copyWith(color: courseText(_d))),
                    ),
                    Expanded(
                      child: Stack(
                        children: [
                          Container(height: 8, decoration: BoxDecoration(color: courseLine(_d), borderRadius: BorderRadius.circular(4))),
                          FractionallySizedBox(
                            widthFactor: (e.value / chains.length).clamp(0.05, 1.0),
                            child: Container(
                                height: 8,
                                decoration: BoxDecoration(
                                    color: courseAccent(_d).withOpacity(0.7),
                                    borderRadius: BorderRadius.circular(4))),
                          ),
                        ],
                      ),
                    ),
                    SizedBox(width: getHorizontalSize(8)),
                    Text('${e.value}/${chains.length}', style: small),
                  ],
                ),
              ),
          ],
        ),
      ));
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _heading('course_dyn_triggers'.tr()),
        SoftCard(
          radius: 26,
          padding: getPadding(left: 16, top: 16, right: 16, bottom: 14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (blocks.isEmpty) Text('course_dyn_nothing_repeats'.tr(), style: small) else ...blocks,
              Text('course_dyn_descr_only'.tr(), style: small),
            ],
          ),
        ),
      ],
    );
  }

  Widget _waveSection() {
    final waves = _of('wave');
    if (waves.length < 3) return const SizedBox.shrink();
    final small = courseCaption().copyWith(color: courseMuted(_d));
    double avg(String k) =>
        waves.map((w) => double.tryParse(w.values[k] ?? '') ?? 0).reduce((a, b) => a + b) / waves.length;
    final b = avg('before');
    final a = avg('after');
    final lower = waves.where((w) => (double.tryParse(w.values['after'] ?? '') ?? 0) < (double.tryParse(w.values['before'] ?? '') ?? 0)).length;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _heading('course_dyn_wave'.tr()),
        SoftCard(
          radius: 26,
          padding: getPadding(left: 16, top: 16, right: 16, bottom: 14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                  'course_dyn_wave_text'.tr(namedArgs: {
                    'before': b.toStringAsFixed(1),
                    'after': a.toStringAsFixed(1),
                    'n': '${waves.length}',
                    'lower': '$lower',
                  }),
                  style: AppStyle.txtSFProDisplayLight16.copyWith(color: courseText(_d), height: 1.5)),
              SizedBox(height: getVerticalSize(6)),
              Text('course_dyn_wave_note'.tr(), style: small),
            ],
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) =>
      courseShell(_d, widget.course.cover, CourseTextScale(child: _buildBody(context)));

  Widget _buildBody(BuildContext context) {
    return Scaffold(
      backgroundColor: courseBg(_d),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: getPadding(left: 20, right: 20, top: 10, bottom: 32),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              RoundIconButton(
                  icon: Icons.arrow_back_rounded,
                  onTap: () => Navigator.pop(context),
                  tooltip: 'back'.tr(),
                  onImage: false),
              SizedBox(height: getVerticalSize(18)),
              Text('course_dynamics'.tr(),
                  style: AppStyle.txtH1.copyWith(color: courseText(_d), fontSize: getFontSize(27))),
              SizedBox(height: getVerticalSize(6)),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Padding(
                    padding: getPadding(top: 2),
                    child: Icon(Icons.lock_outline_rounded, size: getSize(16), color: courseMuted(_d)),
                  ),
                  SizedBox(width: getHorizontalSize(6)),
                  Expanded(
                    child: Text('course_dyn_private'.tr(), style: courseCaption().copyWith(color: courseMuted(_d))),
                  ),
                ],
              ),
              _weekCard(),
              _historySection(),
              _triggersSection(),
              _waveSection(),
              _laterCard(),
            ],
          ),
        ),
      ),
    );
  }
}
