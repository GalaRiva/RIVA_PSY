import 'dart:ui' show ImageFilter;

import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:riva_psy/core/app_export.dart';
import 'package:riva_psy/theme/app_colors.dart';

// Small design kit shared by the Programs screens: quiet surfaces, soft
// shadows, capsule buttons, a cover header. Everything takes `dark` so the
// night screens (the night-thoughts audio and its box) use the same pieces.

const Color kNightBg = Color(0xFF0B1917);
const Color kNightAccent = Color(0xFF7FBDBA);

Color courseText(bool dark) => dark ? Colors.white : AppColors.textPrimary;
Color courseSoft(bool dark) => dark ? Colors.white.withOpacity(0.82) : AppColors.textPrimary.withOpacity(0.88);
// Quiet text, but readable: AppColors.textSecondary (#7A8287) is only about 3.7:1
// on the page background; this is about 5.6:1 (the 4.5:1 minimum for small text).
Color courseMuted(bool dark) => dark ? Colors.white70 : const Color(0xFF4A545A);

// The smallest text of the Programs screens. It used to be 11 (hard to read,
// especially in Spanish); then 13; now 14, for people who are tired and low
// (the courses are for them).
TextStyle courseCaption() => AppStyle.txtSFProDisplayRegular11.copyWith(fontSize: getFontSize(14), height: 1.38);
// Body text of the course pages: one step above the app default (14 -> 15).
TextStyle courseBody() => AppStyle.txtSFProDisplayLight14.copyWith(fontSize: getFontSize(15));
Color courseAccent(bool dark) => dark ? kNightAccent : AppColors.primary;

// The rest of the palette, so every course screen reads the same in the light
// and in the dark glass look.
Color courseBg(bool dark) => dark ? Colors.transparent : AppColors.background;
Color courseSheetBg(bool dark) => dark ? const Color(0xFF12241F) : AppColors.background;
Color courseSurface(bool dark) => dark ? Colors.white.withOpacity(0.08) : AppColors.surface;
Color courseLine(bool dark) => dark ? Colors.white.withOpacity(0.16) : AppColors.divider;
Color courseTint(bool dark) => dark ? Colors.white.withOpacity(0.12) : AppColors.primaryLight;
Color courseOnAccent(bool dark) => dark ? kNightBg : Colors.white;

/// Marks the screens of a course drawn as dark glass over its own picture
/// (see [CourseBackdrop]); cards below it turn into frosted glass.
class CourseGlass extends InheritedWidget {
  const CourseGlass({Key? key, required Widget child}) : super(key: key, child: child);

  static bool of(BuildContext context) => context.dependOnInheritedWidgetOfExactType<CourseGlass>() != null;

  @override
  bool updateShouldNotify(CourseGlass oldWidget) => false;
}

/// The picture stays still behind the page while everything on it moves over
/// it, as in «Хлебные крошки»: dark ground, the course art, a veil for
/// reading, then the page.
class CourseBackdrop extends StatelessWidget {
  final String? asset;
  final Widget child;
  // Soft, out of focus: for a screen whose header already shows the picture.
  final bool blur;
  const CourseBackdrop({Key? key, required this.asset, required this.child, this.blur = false}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return CourseGlass(
      child: Stack(
        fit: StackFit.expand,
        children: [
          const ColoredBox(color: kNightBg),
          if (asset != null)
            blur
                ? ImageFiltered(
                    imageFilter: ImageFilter.blur(sigmaX: 28, sigmaY: 28),
                    child: Image.asset(asset!, fit: BoxFit.cover))
                : Image.asset(asset!, fit: BoxFit.cover),
          const DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [Color(0x730B1917), Color(0xA60B1917)],
              ),
            ),
          ),
          child,
        ],
      ),
    );
  }
}

/// A screen of a course: dark glass over the course picture when it asks.
Widget courseShell(bool glass, String? cover, Widget page) =>
    glass ? CourseBackdrop(asset: cover, blur: true, child: page) : page;

/// For sheets, which open in their own route and lose [CourseGlass].
Widget courseSheetShell(bool glass, Widget sheet) => glass ? CourseGlass(child: sheet) : sheet;

/// A translucent blurred pane, the card of the dark glass screens.
class Frosted extends StatelessWidget {
  final Widget child;
  final double radius;
  final Color? tint;
  final EdgeInsetsGeometry? padding;
  const Frosted({Key? key, required this.child, this.radius = 20, this.tint, this.padding}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(radius),
        boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.18), blurRadius: 8, offset: const Offset(0, 3))],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(radius),
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
          child: Container(
            width: double.infinity,
            padding: padding,
            color: tint ?? Colors.white.withOpacity(0.09),
            child: child,
          ),
        ),
      ),
    );
  }
}

class SoftCard extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry? padding;
  final VoidCallback? onTap;
  final bool dark;
  final Color? color;
  final double radius;

  const SoftCard(
      {Key? key, required this.child, this.padding, this.onTap, this.dark = false, this.color, this.radius = 20})
      : super(key: key);

  @override
  Widget build(BuildContext context) {
    if (CourseGlass.of(context)) {
      final pane = Frosted(
          radius: radius,
          padding: padding ?? getPadding(left: 16, top: 14, right: 16, bottom: 14),
          child: child);
      if (onTap == null) return pane;
      return Material(
        color: Colors.transparent,
        child: InkWell(borderRadius: BorderRadius.circular(radius), onTap: onTap, child: pane),
      );
    }
    final box = Container(
      width: double.infinity,
      padding: padding ?? getPadding(left: 16, top: 14, right: 16, bottom: 14),
      decoration: BoxDecoration(
        color: color ?? (dark ? Colors.white.withOpacity(0.06) : AppColors.surface),
        borderRadius: BorderRadius.circular(radius),
        border: Border.all(color: dark ? Colors.white.withOpacity(0.08) : AppColors.divider),
        boxShadow: dark
            ? null
            : [
                BoxShadow(
                  color: AppColors.primary.withOpacity(0.06),
                  blurRadius: 18,
                  offset: const Offset(0, 6),
                ),
              ],
      ),
      child: child,
    );
    if (onTap == null) return box;
    return Material(
      color: Colors.transparent,
      child: InkWell(borderRadius: BorderRadius.circular(radius), onTap: onTap, child: box),
    );
  }
}

class CapsuleButton extends StatelessWidget {
  final String label;
  final VoidCallback? onTap;
  final bool outlined;
  final bool dark;
  final IconData? icon;

  const CapsuleButton(
      {Key? key, required this.label, required this.onTap, this.outlined = false, this.dark = false, this.icon})
      : super(key: key);

  @override
  Widget build(BuildContext context) {
    final night = dark || CourseGlass.of(context);
    final accent = courseAccent(night);
    final enabled = onTap != null;
    final fill = outlined ? Colors.transparent : accent;
    final fg = outlined ? accent : courseOnAccent(night);
    return Semantics(
      button: true,
      enabled: enabled,
      label: label,
      excludeSemantics: true,
      child: Opacity(
        opacity: enabled ? 1 : 0.45,
        child: Material(
          color: fill,
          shape: StadiumBorder(side: outlined ? BorderSide(color: accent.withOpacity(0.55)) : BorderSide.none),
          child: InkWell(
            customBorder: const StadiumBorder(),
            onTap: onTap,
            child: Container(
              height: getVerticalSize(52),
              width: double.infinity,
              alignment: Alignment.center,
              padding: getPadding(left: 20, right: 20),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (icon != null) ...[Icon(icon, size: getSize(20), color: fg), SizedBox(width: getHorizontalSize(8))],
                  // A long label gets a little smaller; it is never cut off.
                  Flexible(
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text(label,
                          maxLines: 1,
                          style: AppStyle.txtSFProDisplayLight16
                              .copyWith(color: fg, fontWeight: FontWeight.w600, letterSpacing: 0.2)),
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

class SectionLabel extends StatelessWidget {
  final String text;
  final bool dark;
  const SectionLabel(this.text, {Key? key, this.dark = false}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Text(text.toUpperCase(),
        style: courseCaption().copyWith(
            color: courseMuted(dark || CourseGlass.of(context)), letterSpacing: 1.1, fontWeight: FontWeight.w600));
  }
}

class RoundIconButton extends StatelessWidget {
  final IconData icon;
  final VoidCallback onTap;
  final String tooltip;
  final bool onImage;

  const RoundIconButton(
      {Key? key, required this.icon, required this.onTap, required this.tooltip, this.onImage = true})
      : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: tooltip,
      excludeSemantics: true,
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          width: getSize(40),
          height: getSize(40),
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: onImage ? Colors.black.withOpacity(0.28) : courseSurface(CourseGlass.of(context)),
          ),
          child: Icon(icon, size: getSize(22), color: onImage ? Colors.white : courseText(CourseGlass.of(context))),
        ),
      ),
    );
  }
}

// Cover image fading into the page, with back/menu buttons on top and the
// title block sitting on the picture. [coverAsset] null -> a soft green gradient.
class CoverHeader extends StatelessWidget {
  final String? coverAsset;
  final double height;
  final VoidCallback? onBack;
  final List<Widget> actions;
  final Widget child;
  final bool dark;
  // Cover with the picture on the right (e.g. a bubble): darken only the
  // left, where the title sits, instead of the bottom.
  final bool leftScrim;
  // No picture of its own: the soft backdrop behind simply carries on.
  final bool plain;

  static Widget _melt(bool on, Widget picture) => !on
      ? picture
      : ShaderMask(
          shaderCallback: (r) => const LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Colors.white, Colors.white, Colors.transparent],
            stops: [0.0, 0.55, 1.0],
          ).createShader(r),
          blendMode: BlendMode.dstIn,
          child: picture,
        );

  const CoverHeader({
    Key? key,
    this.coverAsset,
    required this.height,
    this.onBack,
    this.actions = const [],
    required this.child,
    this.dark = false,
    this.leftScrim = false,
    this.plain = false,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    // On a glass course the cover fades into the picture behind, not a colour.
    final glass = CourseGlass.of(context);
    final pageBg = glass ? kNightBg : (dark ? kNightBg : AppColors.background);
    final top = MediaQuery.of(context).padding.top;
    return Stack(
      children: [
        if (!plain)
        Positioned.fill(
          child: _melt(glass, Stack(
            fit: StackFit.expand,
            children: [
              if (coverAsset != null)
                Image.asset(coverAsset!, fit: BoxFit.cover)
              else
                DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: [AppColors.primary.withOpacity(0.85), AppColors.primary.withOpacity(0.55)],
                    ),
                  ),
                ),
              if (leftScrim) ...[
                DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.centerLeft,
                      end: Alignment.centerRight,
                      colors: [Colors.black.withOpacity(0.62), Colors.black.withOpacity(0.0)],
                      stops: const [0.0, 0.66],
                    ),
                  ),
                ),
                DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [Colors.black.withOpacity(0.28), Colors.black.withOpacity(0.0)],
                      stops: const [0.0, 0.3],
                    ),
                  ),
                ),
              ] else
                DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [
                        Colors.black.withOpacity(0.35),
                        Colors.black.withOpacity(0.05),
                        Colors.black.withOpacity(0.62),
                      ],
                      stops: const [0.0, 0.4, 1.0],
                    ),
                  ),
                ),
              // Fade into the page so the cover doesn't end on a hard edge.
              if (!glass) Align(
                alignment: Alignment.bottomCenter,
                child: Container(
                  height: getVerticalSize(26),
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [pageBg.withOpacity(0), glass ? pageBg.withOpacity(0.55) : pageBg],
                    ),
                  ),
                ),
              ),
            ],
          )),
        ),
        // The title block decides the height (never less than [height]) and
        // always starts below the button row, so a long title can't run
        // under the back button.
        ConstrainedBox(
          constraints: BoxConstraints(minHeight: getVerticalSize(height)),
          child: Align(
            alignment: Alignment.bottomLeft,
            child: Padding(
              padding: EdgeInsets.fromLTRB(
                  getHorizontalSize(20), top + getVerticalSize(64), getHorizontalSize(20), getVerticalSize(30)),
              child: child,
            ),
          ),
        ),
        // Buttons last = on top, so they always take the tap.
        Positioned(
          left: 0,
          right: 0,
          top: 0,
          child: SafeArea(
            bottom: false,
            child: Padding(
              padding: getPadding(left: 14, right: 14, top: 6),
              child: Row(
                children: [
                  if (onBack != null)
                    RoundIconButton(icon: Icons.arrow_back_rounded, onTap: onBack!, tooltip: 'back'.tr()),
                  const Spacer(),
                  ...actions,
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class MetaPill extends StatelessWidget {
  final String text;
  final IconData? icon;
  const MetaPill(this.text, {Key? key, this.icon}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: getPadding(left: 10, right: 12, top: 5, bottom: 5),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.18),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[Icon(icon, size: getSize(13), color: Colors.white), SizedBox(width: getHorizontalSize(5))],
          // Flexible: a long label (e.g. a block name in Spanish) shortens instead of
          // running out of the pill.
          Flexible(
              child: Text(text,
                  maxLines: 2, overflow: TextOverflow.ellipsis, style: courseCaption().copyWith(color: Colors.white))),
        ],
      ),
    );
  }
}

// Large system fonts are respected up to 1.3x so fixed-size pieces (covers,
// capsules, cards) never break the layout.
class CourseTextScale extends StatelessWidget {
  final Widget child;
  const CourseTextScale({Key? key, required this.child}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    final mq = MediaQuery.of(context);
    final scale = mq.textScaler.scale(1.0).clamp(0.9, 1.3).toDouble();
    return MediaQuery(data: mq.copyWith(textScaler: TextScaler.linear(scale)), child: child);
  }
}

// A quiet placeholder while a Programs screen loads, in place of a spinner on a
// blank page: the outline of what is coming, gently pulsing.
class CourseSkeleton extends StatefulWidget {
  final bool dark;
  const CourseSkeleton({Key? key, this.dark = false}) : super(key: key);

  @override
  State<CourseSkeleton> createState() => _CourseSkeletonState();
}

class _CourseSkeletonState extends State<CourseSkeleton> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(vsync: this, duration: const Duration(milliseconds: 1100));

  @override
  void initState() {
    super.initState();
    _c.repeat(reverse: true);
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final still = MediaQuery.of(context).disableAnimations;
    final base = widget.dark ? Colors.white.withOpacity(0.08) : AppColors.divider;
    Widget box(double h, {double? w, double r = 16}) => Container(
          height: getVerticalSize(h),
          width: w,
          decoration: BoxDecoration(color: base, borderRadius: BorderRadius.circular(r)),
        );
    final body = Padding(
      padding: getPadding(left: 20, right: 20, top: 90),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          box(34, w: getHorizontalSize(220)),
          SizedBox(height: getVerticalSize(26)),
          box(14),
          SizedBox(height: getVerticalSize(10)),
          box(14, w: getHorizontalSize(260)),
          SizedBox(height: getVerticalSize(34)),
          box(200, r: 28),
          SizedBox(height: getVerticalSize(26)),
          box(100, r: 20),
        ],
      ),
    );
    if (still) return body;
    return AnimatedBuilder(
      animation: _c,
      builder: (_, child) => Opacity(opacity: 0.55 + 0.45 * _c.value, child: child),
      child: body,
    );
  }
}

// The one tool that matters in the worst moment, always within reach: a small
// capsule floating above the page.
class UrgePill extends StatelessWidget {
  final String label;
  final VoidCallback onTap;
  const UrgePill({Key? key, required this.label, required this.onTap}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: label,
      excludeSemantics: true,
      child: Material(
        color: courseSheetBg(CourseGlass.of(context)),
        elevation: 6,
        shadowColor: courseAccent(CourseGlass.of(context)).withOpacity(0.25),
        shape: StadiumBorder(side: BorderSide(color: courseAccent(CourseGlass.of(context)).withOpacity(0.25))),
        child: InkWell(
          customBorder: const StadiumBorder(),
          onTap: onTap,
          child: Container(
            padding: getPadding(left: 16, right: 20, top: 6, bottom: 6),
            constraints: BoxConstraints(minHeight: getVerticalSize(48), maxWidth: getHorizontalSize(320)),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.spa_outlined, color: courseAccent(CourseGlass.of(context)), size: getSize(20)),
                SizedBox(width: getHorizontalSize(8)),
                Flexible(
                  child: Text(label,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: AppStyle.txtSFProDisplayLight14
                          .copyWith(color: courseAccent(CourseGlass.of(context)), fontWeight: FontWeight.w600)),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
