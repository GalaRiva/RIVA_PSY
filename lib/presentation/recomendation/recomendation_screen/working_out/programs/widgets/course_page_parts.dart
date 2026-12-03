import 'package:riva_psy/widgets/fit_words_text.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:riva_psy/core/app_export.dart';
import 'package:riva_psy/theme/app_colors.dart';

import 'course_ui.dart';

// Parts of the airy program pages: a floating sheet with a picture on top for
// the longer texts, quiet capsules, picture tiles and folding phase blocks.

/// A sheet that slides up over the page, with the page's picture on top and a
/// close button; long texts live here instead of crowding the page.
Future<void> showCourseSheet(
  BuildContext context, {
  String? image,
  String? title,
  bool dark = false,
  required WidgetBuilder builder,
}) {
  return showModalBottomSheet(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (ctx) {
      final sheet = CourseTextScale(
        child: Container(
          constraints: BoxConstraints(maxHeight: MediaQuery.of(ctx).size.height * 0.88),
          decoration: BoxDecoration(
            color: dark ? kNightBg : AppColors.background,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(30)),
          ),
          clipBehavior: Clip.antiAlias,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Stack(
                children: [
                  if (image != null)
                    SizedBox(
                        height: getVerticalSize(150),
                        width: double.infinity,
                        child: Image.asset(image, fit: BoxFit.cover))
                  else
                    SizedBox(height: getVerticalSize(56)),
                  Positioned(
                    right: 12,
                    top: 12,
                    child: IconButton(
                      tooltip: 'close'.tr(),
                      onPressed: () => Navigator.pop(ctx),
                      icon: Container(
                        width: getSize(36),
                        height: getSize(36),
                        decoration: BoxDecoration(shape: BoxShape.circle, color: Colors.black.withOpacity(0.45)),
                        child: Icon(Icons.close_rounded, color: Colors.white, size: getSize(20)),
                      ),
                    ),
                  ),
                ],
              ),
              Flexible(
                child: SingleChildScrollView(
                  padding: getPadding(left: 22, right: 22, top: 20, bottom: 28),
                  child: SafeArea(
                    top: false,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        if (title != null) ...[
                          Text(title,
                              style: AppStyle.txtH2
                                  .copyWith(color: courseText(dark), fontWeight: FontWeight.w600, height: 1.25)),
                          SizedBox(height: getVerticalSize(14)),
                        ],
                        builder(ctx),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      );
      return dark ? CourseGlass(child: sheet) : sheet;
    },
  );
}

/// A soft capsule with an icon ("Сейчас тяжело", "Инструменты").
class CourseCapsule extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback onTap;
  final bool dark;
  const CourseCapsule({Key? key, required this.icon, required this.label, required this.onTap, this.dark = false})
      : super(key: key);

  @override
  Widget build(BuildContext context) {
    final accent = courseAccent(dark);
    return Semantics(
      button: true,
      label: label,
      excludeSemantics: true,
      child: Material(
        color: dark ? Colors.white.withOpacity(0.10) : AppColors.primaryLight,
        shape: const StadiumBorder(),
        child: InkWell(
          customBorder: const StadiumBorder(),
          onTap: onTap,
          child: Container(
            constraints: BoxConstraints(minHeight: getVerticalSize(50)),
            padding: getPadding(left: 8, right: 8, top: 8, bottom: 8),
            alignment: Alignment.center,
            // One line, shrinking a little if need be: a word is never broken.
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(icon, size: getSize(18), color: accent),
                  SizedBox(width: getHorizontalSize(6)),
                  Text(label,
                      maxLines: 1,
                      style: courseCaption().copyWith(
                          color: accent, fontWeight: FontWeight.w600, fontSize: getFontSize(14.5), height: 1.2)),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// A square picture with a short name on it (support steps).
class CoursePictureTile extends StatelessWidget {
  final String? image;
  final String title;
  final bool locked;
  final bool done;
  final VoidCallback onTap;
  const CoursePictureTile(
      {Key? key, required this.image, required this.title, required this.onTap, this.locked = false, this.done = false})
      : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: title,
      excludeSemantics: true,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(22),
          onTap: onTap,
          child: ClipRRect(
            borderRadius: BorderRadius.circular(22),
            child: ConstrainedBox(
              // Square, and taller when a long name needs it.
              constraints: BoxConstraints(minHeight: getVerticalSize(112)),
              child: Stack(
                children: [
                  Positioned.fill(
                    child: image != null
                        ? Image.asset(image!, fit: BoxFit.cover, alignment: Alignment.centerRight)
                        : Container(color: const Color(0xFF16302C)),
                  ),
                  Positioned.fill(
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          colors: [Colors.black.withOpacity(0.05), Colors.black.withOpacity(0.78)],
                          stops: const [0.35, 1.0],
                        ),
                      ),
                    ),
                  ),
                  if (locked || done)
                    Positioned(
                      right: 10,
                      top: 10,
                      child: Icon(done ? Icons.check_circle_rounded : Icons.lock_outline_rounded,
                          color: Colors.white.withOpacity(0.92), size: getSize(20)),
                    ),
                  Padding(
                    padding: getPadding(left: 12, right: 10, top: 56, bottom: 12),
                    child: Align(
                      alignment: Alignment.bottomLeft,
                      child: WholeWords(child: Text(title,
                          style: courseBody()
                              .copyWith(color: Colors.white, fontWeight: FontWeight.w600, height: 1.2))),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Rows of tiles, [perRow] to a row, as tall as their longest name needs.
class CourseTileGrid extends StatelessWidget {
  final List<Widget> tiles;
  final int perRow;
  const CourseTileGrid({Key? key, required this.tiles, required this.perRow}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    final gap = getHorizontalSize(10);
    return Column(
      children: [
        for (var row = 0; row < tiles.length; row += perRow)
          Padding(
            padding: EdgeInsets.only(bottom: row + perRow < tiles.length ? gap : 0),
            child: IntrinsicHeight(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  for (var i = row; i < row + perRow; i++) ...[
                    if (i > row) SizedBox(width: gap),
                    Expanded(child: i < tiles.length ? tiles[i] : const SizedBox.shrink()),
                  ],
                ],
              ),
            ),
          ),
      ],
    );
  }
}

/// One folding part of a lesson ("Послушать", "Сделать", "Закрепить"). The
/// body stays alive while folded, so a playing audio is not lost.
class CoursePhase extends StatelessWidget {
  final String number;
  final String title;
  final String subtitle;
  final bool open;
  final bool done;
  final bool dark;
  final VoidCallback onToggle;
  final Widget child;
  const CoursePhase({
    Key? key,
    required this.number,
    required this.title,
    required this.subtitle,
    required this.open,
    required this.done,
    required this.onToggle,
    required this.child,
    this.dark = false,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    final accent = courseAccent(dark);
    final line = dark ? Colors.white.withOpacity(0.14) : AppColors.primary.withOpacity(0.16);
    return Padding(
      padding: getPadding(bottom: 12),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 220),
        decoration: BoxDecoration(
          color: open ? (dark ? Colors.white.withOpacity(0.07) : Colors.white) : Colors.transparent,
          borderRadius: BorderRadius.circular(24),
          border: Border.all(color: open ? accent.withOpacity(0.45) : line),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Semantics(
              button: true,
              expanded: open,
              label: '$title. $subtitle',
              excludeSemantics: true,
              child: InkWell(
                borderRadius: BorderRadius.circular(24),
                onTap: onToggle,
                child: Padding(
                  padding: getPadding(left: 16, right: 14, top: 14, bottom: 14),
                  child: Row(
                    children: [
                      Container(
                        width: getSize(30),
                        height: getSize(30),
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: done || open ? accent : Colors.transparent,
                          border: Border.all(color: accent.withOpacity(done || open ? 1 : 0.45)),
                        ),
                        child: done
                            ? Icon(Icons.check_rounded, size: getSize(17), color: dark ? kNightBg : Colors.white)
                            : Text(number,
                                style: courseCaption().copyWith(
                                    color: open ? (dark ? kNightBg : Colors.white) : accent,
                                    fontWeight: FontWeight.w700,
                                    fontSize: getFontSize(13),
                                    height: 1)),
                      ),
                      SizedBox(width: getHorizontalSize(12)),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(title,
                                style: AppStyle.txtSFProDisplayLight16
                                    .copyWith(color: courseText(dark), fontWeight: FontWeight.w600, height: 1.25)),
                            if (subtitle.isNotEmpty)
                              Text(subtitle,
                                  style: courseCaption()
                                      .copyWith(color: courseMuted(dark), fontSize: getFontSize(13), height: 1.35)),
                          ],
                        ),
                      ),
                      Icon(open ? Icons.expand_less_rounded : Icons.expand_more_rounded, color: accent),
                    ],
                  ),
                ),
              ),
            ),
            AnimatedSize(
              duration: const Duration(milliseconds: 260),
              curve: Curves.easeInOut,
              alignment: Alignment.topCenter,
              child: Visibility(
                visible: open,
                maintainState: true,
                child: Padding(padding: getPadding(left: 14, right: 14, bottom: 14), child: child),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
