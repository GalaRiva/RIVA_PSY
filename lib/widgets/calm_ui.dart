import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:riva_psy/theme/app_colors.dart';
import 'package:riva_psy/theme/app_style.dart';

// A small kit for the calm look of the written exercises (Желания, Счастье в фокусе): the same quiet look as the rest of
// the app (soft surfaces, capsules), and one rule for long text: the first line
// of thought stays on the screen, the rest folds away or opens from the bottom.

const Color _muted = Color(0xFF4A545A);

TextStyle deTitle() => AppStyle.txtSFProDisplayLight16
    .copyWith(fontSize: 25, fontWeight: FontWeight.w600, height: 1.2, color: AppColors.textPrimary);
TextStyle deLead() => AppStyle.txtSFProDisplayLight16
    .copyWith(fontSize: 17, height: 1.42, color: AppColors.textPrimary.withOpacity(0.9));
TextStyle deBody() => AppStyle.txtSFProDisplayLight16
    .copyWith(fontSize: 15.5, height: 1.45, color: AppColors.textPrimary.withOpacity(0.88));
TextStyle deQuiet() => AppStyle.txtSFProDisplayLight16.copyWith(fontSize: 14, height: 1.4, color: _muted);
TextStyle deLabel() => AppStyle.txtSFProDisplayLight16
    .copyWith(fontSize: 13.5, fontWeight: FontWeight.w600, letterSpacing: 0.2, color: AppColors.primary);

/// A picture of the exercise, shown whole (never cropped) with soft corners.
/// [aspect] is the picture's own width/height; [maxHeight] keeps tall pictures
/// from taking the screen, by making them narrower instead of cutting them.
class DesireHero extends StatelessWidget {
  final String asset;
  final double aspect;
  final double maxHeight;
  const DesireHero({Key? key, required this.asset, required this.aspect, this.maxHeight = 360}) : super(key: key);

  @override
  Widget build(BuildContext context) => LayoutBuilder(builder: (context, box) {
        final width = box.maxWidth.isFinite ? (maxHeight * aspect).clamp(0.0, box.maxWidth) : maxHeight * aspect;
        return Center(
          child: SizedBox(
            width: width,
            child: ClipRRect(
              borderRadius: BorderRadius.circular(22),
              child: AspectRatio(aspectRatio: aspect, child: Image.asset(asset, fit: BoxFit.fill)),
            ),
          ),
        );
      });
}

/// "Step 2/3" with three small bars and today's date.
class DesireStepHeader extends StatelessWidget {
  final int step;
  const DesireStepHeader({Key? key, required this.step}) : super(key: key);

  @override
  Widget build(BuildContext context) => Column(children: [
        Row(children: [
          Text('desires_stage'.tr(args: ['$step']), style: deLabel()),
          const Spacer(),
          Text(DateFormat('dd.MM.yy').format(DateTime.now()), style: deQuiet()),
        ]),
        const SizedBox(height: 10),
        Row(children: [
          for (var i = 1; i <= 3; i++) ...[
            if (i > 1) const SizedBox(width: 6),
            Expanded(
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 250),
                height: 5,
                decoration: BoxDecoration(
                  color: i <= step ? AppColors.primary : AppColors.divider,
                  borderRadius: BorderRadius.circular(3),
                ),
              ),
            ),
          ],
        ]),
      ]);
}

/// A small capsule that opens a hint from the bottom.
class DesireChip extends StatelessWidget {
  final String label;
  final IconData icon;
  final VoidCallback onTap;
  const DesireChip({Key? key, required this.label, required this.onTap, this.icon = Icons.lightbulb_outline_rounded})
      : super(key: key);

  @override
  Widget build(BuildContext context) => Semantics(
        button: true,
        label: label,
        excludeSemantics: true,
        // The pill looks as before; the target around it is a full 48 dp tall.
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            customBorder: const StadiumBorder(),
            onTap: onTap,
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 48),
              child: Center(
                widthFactor: 1,
                child: DecoratedBox(
                  decoration: const ShapeDecoration(color: AppColors.primaryLight, shape: StadiumBorder()),
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(14, 10, 18, 10),
                    child: Row(mainAxisSize: MainAxisSize.min, children: [
                      Icon(icon, size: 19, color: AppColors.primary),
                      const SizedBox(width: 7),
                      Flexible(child: Text(label, style: deLabel().copyWith(fontSize: 14.5))),
                    ]),
                  ),
                ),
              ),
            ),
          ),
        ),
      );
}

/// Long text cut to a few lines, with "Show all" / "Show less" only when it
/// really is cut.
class FoldText extends StatefulWidget {
  final String text;
  final int maxLines;
  final TextStyle? style;
  const FoldText({Key? key, required this.text, this.maxLines = 3, this.style}) : super(key: key);

  @override
  State<FoldText> createState() => _FoldTextState();
}

class _FoldTextState extends State<FoldText> {
  bool _open = false;

  @override
  Widget build(BuildContext context) {
    final style = widget.style ?? deBody();
    return LayoutBuilder(builder: (context, box) {
      final painter = TextPainter(
        text: TextSpan(text: widget.text, style: style),
        maxLines: widget.maxLines,
        textDirection: Directionality.of(context),
        textScaler: MediaQuery.textScalerOf(context),
      )..layout(maxWidth: box.maxWidth);
      final cut = painter.didExceedMaxLines;
      return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        AnimatedSize(
          duration: const Duration(milliseconds: 220),
          curve: Curves.easeOutCubic,
          alignment: Alignment.topCenter,
          child: SizedBox(
            width: double.infinity,
            child: Text(widget.text,
                maxLines: _open ? null : widget.maxLines,
                overflow: _open ? TextOverflow.visible : TextOverflow.ellipsis,
                style: style),
          ),
        ),
        if (cut) _FoldToggle(open: _open, onTap: () => setState(() => _open = !_open)),
      ]);
    });
  }
}

/// A block of text that is hidden until the person asks for it.
class Reveal extends StatefulWidget {
  final Widget child;

  /// The word on the toggle while closed (default: "Show all").
  final String? label;
  const Reveal({Key? key, required this.child, this.label}) : super(key: key);

  @override
  State<Reveal> createState() => _RevealState();
}

class _RevealState extends State<Reveal> {
  bool _open = false;

  @override
  Widget build(BuildContext context) => Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        AnimatedSize(
          duration: const Duration(milliseconds: 240),
          curve: Curves.easeOutCubic,
          alignment: Alignment.topCenter,
          child: SizedBox(
            width: double.infinity,
            child: _open ? Padding(padding: const EdgeInsets.only(top: 6), child: widget.child) : const SizedBox(width: double.infinity),
          ),
        ),
        _FoldToggle(open: _open, label: widget.label, onTap: () => setState(() => _open = !_open)),
      ]);
}

class _FoldToggle extends StatelessWidget {
  final bool open;
  final String? label;
  final VoidCallback onTap;
  const _FoldToggle({required this.open, required this.onTap, this.label});

  @override
  Widget build(BuildContext context) => InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        // At least 48 dp tall: the smallest comfortable thing to hit.
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 48),
          child: Row(mainAxisSize: MainAxisSize.min, children: [
            Text(open ? 'show_less'.tr() : (label ?? 'show_more'.tr()), style: deLabel()),
            const SizedBox(width: 2),
            Icon(open ? Icons.keyboard_arrow_up_rounded : Icons.keyboard_arrow_down_rounded,
                size: 20, color: AppColors.primary),
          ]),
        ),
      );
}

/// Splits a block of questions into the first one and the rest ("" if there is
/// no more): the first stays in sight, the rest can fold away.
List<String> splitFirstQuestion(String raw) {
  final full = raw.replaceAll('\u2028', '\n').replaceAll('\u00a0', ' ').trim();
  final cut = full.indexOf('?');
  if (cut < 0) return [full, ''];
  final rest = full
      .substring(cut + 1)
      .split('\n')
      .map((e) => e.trim())
      .where((e) => e.isNotEmpty)
      .join('\n');
  return [full.substring(0, cut + 1).replaceAll(RegExp(r'\s*\n\s*'), ' ').trim(), rest];
}

/// A multi-line field for the person's own words.
class DesireField extends StatelessWidget {
  final TextEditingController controller;
  final int minLines;
  final Key? fieldKey;
  final ValueChanged<String>? onChanged;
  const DesireField({Key? key, required this.controller, this.minLines = 6, this.fieldKey, this.onChanged})
      : super(key: key);

  @override
  Widget build(BuildContext context) => TextField(
        key: fieldKey,
        controller: controller,
        onChanged: onChanged,
        minLines: minLines,
        maxLines: 14,
        keyboardType: TextInputType.multiline,
        textCapitalization: TextCapitalization.sentences,
        cursorColor: AppColors.primary,
        style: deBody().copyWith(color: AppColors.textPrimary),
        decoration: InputDecoration(
          filled: true,
          fillColor: Colors.white,
          contentPadding: const EdgeInsets.all(18),
          enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(22), borderSide: const BorderSide(color: AppColors.divider)),
          focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(22), borderSide: const BorderSide(color: AppColors.primary, width: 1.6)),
        ),
      );
}

/// The page frame: content scrolls, the buttons stay at the bottom.
class DesireFrame extends StatelessWidget {
  final Widget body;
  final Widget actions;
  const DesireFrame({Key? key, required this.body, required this.actions}) : super(key: key);

  @override
  Widget build(BuildContext context) => Column(children: [
        Expanded(
          child: SingleChildScrollView(
            keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
            padding: const EdgeInsets.fromLTRB(20, 6, 20, 20),
            child: body,
          ),
        ),
        Padding(padding: const EdgeInsets.fromLTRB(20, 6, 20, 16), child: actions),
      ]);
}

/// The space a bottom sheet must keep free at its foot: the keyboard when it is
/// up, otherwise the system navigation bar.
double sheetBottomInset(BuildContext context) {
  final m = MediaQuery.of(context);
  return m.viewInsets.bottom > m.viewPadding.bottom ? m.viewInsets.bottom : m.viewPadding.bottom;
}

/// Opens [builder] from the bottom, in the quiet style of the app.
Future<T?> showDesireSheet<T>(BuildContext context, {required WidgetBuilder builder, double maxHeight = 0.88}) {
  return showModalBottomSheet<T>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    showDragHandle: false, // the sheet draws its own
    backgroundColor: AppColors.background,
    constraints: BoxConstraints(maxHeight: MediaQuery.of(context).size.height * maxHeight),
    shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(28))),
    builder: builder,
  );
}

/// The inside of such a sheet: a grabber, an optional title, scrolling content
/// and the buttons.
class DesireSheetBody extends StatelessWidget {
  final String? title;
  final Widget child;
  final Widget? actions;
  const DesireSheetBody({Key? key, this.title, required this.child, this.actions}) : super(key: key);

  @override
  Widget build(BuildContext context) => Padding(
        // Above the keyboard, or above the system buttons at the bottom.
        padding: EdgeInsets.only(bottom: sheetBottomInset(context)),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          const SizedBox(height: 10),
          Container(
              width: 42,
              height: 4,
              decoration: BoxDecoration(color: AppColors.divider, borderRadius: BorderRadius.circular(2))),
          if (title != null)
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 18, 24, 0),
              child: Align(alignment: Alignment.centerLeft, child: Text(title!, style: deTitle().copyWith(fontSize: 21))),
            ),
          Flexible(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(24, 16, 24, 12),
              child: child,
            ),
          ),
          if (actions != null) Padding(padding: const EdgeInsets.fromLTRB(24, 4, 24, 18), child: actions),
        ]),
      );
}

/// A hint opened from a chip.
Future<void> showDesireHint(BuildContext context, {required String title, required String text}) {
  return showDesireSheet<void>(
    context,
    builder: (_) => DesireSheetBody(
      title: title,
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(text.trim(), style: deBody()),
        const SizedBox(height: 8),
      ]),
    ),
  );
}

/// A calm card in the middle of the screen, for dialogs (rounded, scrolls if it
/// does not fit).
class CalmDialogCard extends StatelessWidget {
  final Widget child;
  const CalmDialogCard({Key? key, required this.child}) : super(key: key);

  @override
  Widget build(BuildContext context) => Center(
        child: Padding(
          padding: const EdgeInsets.all(18),
          child: ConstrainedBox(
            constraints: BoxConstraints(maxHeight: MediaQuery.of(context).size.height * 0.9),
            child: Material(
              color: AppColors.background,
              borderRadius: BorderRadius.circular(28),
              clipBehavior: Clip.antiAlias,
              child: SingleChildScrollView(padding: const EdgeInsets.fromLTRB(22, 14, 22, 20), child: child),
            ),
          ),
        ),
      );
}
