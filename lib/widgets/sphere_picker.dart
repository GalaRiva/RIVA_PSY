import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:riva_psy/core/app_export.dart';
import 'package:riva_psy/core/models/event_model.dart';
import 'package:riva_psy/core/utils/haptics.dart';
import 'package:riva_psy/theme/app_colors.dart';

/// One sphere of life («Дом», «Работа и учёба»…) with the things that belong
/// to it. [tint] is a very pale wash behind its capsules, [dot] a small circle
/// next to its name. For the everyday spheres these colours are not the
/// emotion colours: there colour never means a feeling.
class SphereGroup {
  final String id;
  final String title;
  final Color tint;
  final Color dot;
  final List<EventModel> items;

  const SphereGroup({required this.id, required this.title, required this.tint, required this.dot, required this.items});
}

/// The search field of the pickers: always on the screen, a cross appears once
/// something is typed. Dictation from the keyboard works as in any field.
class PickSearchField extends StatelessWidget {
  final TextEditingController controller;
  final String hint;
  final ValueChanged<String> onChanged;
  final VoidCallback onClear;

  const PickSearchField(
      {Key? key, required this.controller, required this.hint, required this.onChanged, required this.onClear})
      : super(key: key);

  @override
  Widget build(BuildContext context) {
    final border = OutlineInputBorder(borderRadius: BorderRadius.circular(28), borderSide: const BorderSide(color: AppColors.divider));
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
      child: TextField(
        key: const ValueKey('sp_query'),
        controller: controller,
        onChanged: onChanged,
        textInputAction: TextInputAction.search,
        style: AppStyle.txtSFProDisplayLight16.copyWith(color: AppColors.textPrimary),
        decoration: InputDecoration(
          hintText: hint,
          hintStyle: AppStyle.txtSFProDisplayLight16.copyWith(color: AppColors.textSecondary),
          isDense: true,
          filled: true,
          fillColor: Colors.white,
          contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          prefixIcon: const Icon(Icons.search_rounded, size: 20, color: AppColors.textSecondary),
          suffixIcon: controller.text.isEmpty
              ? null
              : Semantics(
                  button: true,
                  label: 'sph_close_search'.tr(),
                  excludeSemantics: true,
                  child: IconButton(
                    key: const ValueKey('sp_search_close'),
                    icon: const Icon(Icons.close_rounded, size: 20, color: AppColors.textSecondary),
                    onPressed: onClear,
                  ),
                ),
          border: border,
          enabledBorder: border,
          focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(28), borderSide: const BorderSide(color: AppColors.primary)),
        ),
      ),
    );
  }
}

/// The items of all [groups] whose name contains [query], in the fixed order.
List<EventModel> searchGroups(List<SphereGroup> groups, String query) {
  final q = query.trim().toLowerCase();
  if (q.isEmpty) return const [];
  return [for (final g in groups) ...g.items.where((e) => e.localizedName.toLowerCase().contains(q))];
}

/// Search results as one flat set of capsules, with the add capsule after them.
class PickResults extends StatelessWidget {
  final List<EventModel> items;
  final String? selectedId;
  final ValueChanged<EventModel> onSelect;
  final VoidCallback? onAdd;
  final String addLabel;
  final String emptyText;
  final Color Function(EventModel)? colorOf;

  const PickResults({
    Key? key,
    required this.items,
    required this.selectedId,
    required this.onSelect,
    required this.addLabel,
    required this.emptyText,
    this.onAdd,
    this.colorOf,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, box) => SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(16, 10, 16, 28),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (items.isEmpty)
              Padding(
                padding: const EdgeInsets.only(bottom: 14, top: 6),
                child: Text(emptyText, style: AppStyle.txtSFProDisplayLight16.copyWith(color: AppColors.textSecondary, height: 1.4)),
              ),
            Wrap(
              spacing: 10,
              runSpacing: 12,
              children: [
                for (final e in items)
                  PickCapsule(
                    key: ValueKey('sp_item_${e.identity}'),
                    label: e.localizedName,
                    selected: e.identity == selectedId,
                    accent: colorOf?.call(e),
                    maxWidth: box.maxWidth - 32,
                    onTap: () => onSelect(e),
                  ),
                if (onAdd != null) PickAddCapsule(key: const ValueKey('sp_add'), label: addLabel, maxWidth: box.maxWidth - 32, onTap: onAdd!),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

/// Picks one item out of several spheres on ONE vertical page: every sphere is
/// a quiet block with its name (which stays at the top while its block is in
/// view) and its capsules wrapped below. Nothing is hidden at an edge. The
/// search field is always on top and looks through all spheres; a dashed
/// capsule at the very end lets the person add their own. Nothing is suggested
/// or reordered: the order is always the same.
class SpherePicker extends StatefulWidget {
  final List<SphereGroup> groups;

  /// [EventModel.identity] of the chosen item, if any.
  final String? selectedId;
  final ValueChanged<EventModel> onSelect;

  /// Opens the "add your own" flow; the dashed capsule is hidden without it.
  final VoidCallback? onAdd;

  /// Text of the search field's hint, the dashed capsule, and the empty search.
  final String searchHint;
  final String addLabel;
  final String emptyText;

  /// When this changes to a sphere id, the page scrolls to that sphere.
  final String? focusGroupId;

  /// A colour of its own for an item: shown as a small circle in the capsule,
  /// and the chosen capsule takes a wash of it.
  final Color Function(EventModel)? colorOf;

  const SpherePicker({
    Key? key,
    required this.groups,
    required this.selectedId,
    required this.onSelect,
    required this.searchHint,
    required this.addLabel,
    required this.emptyText,
    this.onAdd,
    this.focusGroupId,
    this.colorOf,
  }) : super(key: key);

  @override
  State<SpherePicker> createState() => _SpherePickerState();
}

const double _headerHeight = 46;

class _SpherePickerState extends State<SpherePicker> {
  final _scroll = ScrollController();
  final _query = TextEditingController();
  final _bodyKeys = <String, GlobalKey>{};

  bool get _still => MediaQuery.of(context).disableAnimations;

  @override
  void initState() {
    super.initState();
    // Coming back to the screen with a choice: scroll to the sphere that holds
    // it. Otherwise to the one asked for, else stay at the top.
    var target = widget.groups.indexWhere((g) => g.items.any((e) => e.identity == widget.selectedId));
    if (target < 0) target = widget.groups.indexWhere((g) => g.id == widget.focusGroupId);
    if (target > 0) WidgetsBinding.instance.addPostFrameCallback((_) => _reveal(widget.groups[target].id, animate: false));
  }

  @override
  void didUpdateWidget(covariant SpherePicker old) {
    super.didUpdateWidget(old);
    final f = widget.focusGroupId;
    if (f != null && f != old.focusGroupId) {
      if (_query.text.isNotEmpty) setState(_query.clear);
      WidgetsBinding.instance.addPostFrameCallback((_) => _reveal(f, animate: true));
    }
  }

  @override
  void dispose() {
    _scroll.dispose();
    _query.dispose();
    super.dispose();
  }

  /// Scrolls so that the block of sphere [id] starts right under the sticky name.
  void _reveal(String id, {required bool animate}) {
    final ctx = _bodyKeys[id]?.currentContext;
    if (!mounted || ctx == null || !_scroll.hasClients) return;
    final ro = ctx.findRenderObject();
    if (ro == null) return;
    final viewport = RenderAbstractViewport.of(ro);
    final offset = (viewport.getOffsetToReveal(ro, 0.0).offset - _headerHeight).clamp(0.0, _scroll.position.maxScrollExtent);
    if (animate && !_still) {
      _scroll.animateTo(offset, duration: const Duration(milliseconds: 320), curve: Curves.easeOutCubic);
    } else {
      _scroll.jumpTo(offset);
    }
  }

  void _select(EventModel e) {
    if (e.identity != widget.selectedId) Haptics.select();
    widget.onSelect(e);
  }

  @override
  Widget build(BuildContext context) {
    final searching = _query.text.trim().isNotEmpty;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        PickSearchField(
          controller: _query,
          hint: widget.searchHint,
          onChanged: (_) => setState(() {}),
          onClear: () => setState(_query.clear),
        ),
        Expanded(
          child: searching
              ? PickResults(
                  items: searchGroups(widget.groups, _query.text),
                  selectedId: widget.selectedId,
                  onSelect: _select,
                  onAdd: widget.onAdd,
                  addLabel: widget.addLabel,
                  emptyText: widget.emptyText,
                  colorOf: widget.colorOf,
                )
              : _page(),
        ),
      ],
    );
  }

  Widget _page() {
    return LayoutBuilder(
      builder: (context, box) => CustomScrollView(
        controller: _scroll,
        // Every block is built at once (a few dozen capsules in all), so that
        // scrolling to any sphere always finds it.
        scrollCacheExtent: const ScrollCacheExtent.pixels(100000),
        slivers: [
          for (final g in widget.groups)
            SliverMainAxisGroup(slivers: [
              SliverPersistentHeader(
                pinned: true,
                delegate: _SphereHeader(
                  key: ValueKey('sp_sec_${g.id}'),
                  title: g.title,
                  dot: g.dot,
                  holdsChoice: widget.selectedId != null && g.items.any((e) => e.identity == widget.selectedId),
                ),
              ),
              SliverToBoxAdapter(
                child: Padding(
                  key: _bodyKeys.putIfAbsent(g.id, () => GlobalKey()),
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 20),
                  child: SoftBlock(
                    color: g.tint,
                    padding: const EdgeInsets.fromLTRB(16, 18, 16, 20),
                    child: Wrap(
                      spacing: 10,
                      runSpacing: 12,
                      children: [
                        for (final e in g.items)
                          PickCapsule(
                            key: ValueKey('sp_item_${e.identity}'),
                            label: e.localizedName,
                            selected: e.identity == widget.selectedId,
                            accent: widget.colorOf?.call(e),
                            maxWidth: box.maxWidth - 64,
                            onTap: () => _select(e),
                          ),
                      ],
                    ),
                  ),
                ),
              ),
            ]),
          if (widget.onAdd != null)
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 4, 16, 28),
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: PickAddCapsule(key: const ValueKey('sp_add'), label: widget.addLabel, maxWidth: box.maxWidth - 32, onTap: widget.onAdd!),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// The name of a sphere, an opaque strip that stays at the top while the
/// sphere's block is on the screen.
class _SphereHeader extends SliverPersistentHeaderDelegate {
  final Key key;
  final String title;
  final Color dot;
  final bool holdsChoice;

  _SphereHeader({required this.key, required this.title, required this.dot, required this.holdsChoice});

  @override
  double get minExtent => _headerHeight;
  @override
  double get maxExtent => _headerHeight;

  @override
  Widget build(BuildContext context, double shrinkOffset, bool overlapsContent) {
    return Semantics(
      header: true,
      child: Container(
        key: key,
        color: AppColors.background,
        alignment: Alignment.centerLeft,
        padding: const EdgeInsets.symmetric(horizontal: 20),
        child: Row(children: [
          if (holdsChoice)
            const Icon(Icons.check_rounded, size: 16, color: AppColors.primary)
          else
            Container(width: 9, height: 9, decoration: BoxDecoration(color: dot, shape: BoxShape.circle)),
          const SizedBox(width: 9),
          Expanded(
            child: Text(
              title,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: AppStyle.txtSFProDisplayLight16.copyWith(fontSize: 15, fontWeight: FontWeight.w600, color: AppColors.textPrimary, letterSpacing: 0.2),
            ),
          ),
        ]),
      ),
    );
  }

  @override
  bool shouldRebuild(covariant _SphereHeader old) => old.title != title || old.dot != dot || old.holdsChoice != holdsChoice;
}

/// The text colour that reads best on [bg].
Color onColor(Color bg) {
  const dark = Color(0xFF1A1C1E);
  double ratio(Color a, Color b) {
    final l1 = a.computeLuminance(), l2 = b.computeLuminance();
    return (l1 > l2 ? l1 + 0.05 : l2 + 0.05) / (l1 > l2 ? l2 + 0.05 : l1 + 0.05);
  }

  return ratio(bg, Colors.white) >= ratio(bg, dark) ? Colors.white : dark;
}

/// A soft block of colour: its edges are not drawn but feathered into the
/// page, so groups read as quiet areas rather than boxes.
class SoftBlock extends StatelessWidget {
  final Color color;
  final EdgeInsets padding;
  final double radius;
  final double feather;
  final Widget child;

  const SoftBlock({Key? key, required this.color, required this.child, this.padding = const EdgeInsets.all(16), this.radius = 26, this.feather = 9})
      : super(key: key);

  @override
  Widget build(BuildContext context) =>
      CustomPaint(painter: _SoftPainter(color, radius, feather), child: Padding(padding: padding, child: child));
}

class _SoftPainter extends CustomPainter {
  final Color color;
  final double radius;
  final double feather;
  _SoftPainter(this.color, this.radius, this.feather);

  @override
  void paint(Canvas canvas, Size size) {
    final r = RRect.fromRectAndRadius((Offset.zero & size).deflate(feather * 0.5), Radius.circular(radius));
    canvas.drawRRect(r, Paint()..color = color..maskFilter = MaskFilter.blur(BlurStyle.normal, feather));
  }

  @override
  bool shouldRepaint(covariant _SoftPainter old) => old.color != color || old.radius != radius || old.feather != feather;
}

/// A choice as a capsule. Ordinary items are white and turn the app's deep
/// green when chosen. An item with a colour of its own (an emotion) is painted
/// fully in that colour; when chosen it gets a green ring, a check mark and a
/// soft glow.
class PickCapsule extends StatelessWidget {
  final String label;
  final bool selected;
  final Color? accent;
  final double maxWidth;
  final VoidCallback onTap;

  const PickCapsule(
      {Key? key, required this.label, required this.selected, this.accent, required this.maxWidth, required this.onTap})
      : super(key: key);

  @override
  Widget build(BuildContext context) {
    final still = MediaQuery.of(context).disableAnimations;
    final a = accent;
    final Color fill = a ?? (selected ? AppColors.primary : Colors.white);
    final Color text = a != null ? onColor(a) : (selected ? Colors.white : AppColors.textPrimary);
    final Color line = selected ? AppColors.primary : (a != null ? Colors.black.withOpacity(0.10) : AppColors.divider);
    final glow = AppColors.primary.withOpacity(0.30);
    return Semantics(
      button: true,
      selected: selected,
      label: label,
      excludeSemantics: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: AnimatedScale(
          scale: selected ? 1.06 : 1.0,
          duration: still ? Duration.zero : const Duration(milliseconds: 320),
          curve: Curves.easeOutBack,
          child: AnimatedContainer(
            duration: still ? Duration.zero : const Duration(milliseconds: 200),
            constraints: BoxConstraints(minHeight: 44, maxWidth: maxWidth < 120 ? 120 : maxWidth),
            padding: EdgeInsets.fromLTRB(selected && a != null ? 14 : 18, 12, 18, 12),
            decoration: ShapeDecoration(
              color: fill,
              shape: StadiumBorder(side: BorderSide(color: line, width: selected && a != null ? 2.4 : 1)),
              shadows: selected ? [BoxShadow(color: glow, blurRadius: 16, offset: const Offset(0, 5))] : const [],
            ),
            child: Row(mainAxisSize: MainAxisSize.min, children: [
              if (selected && a != null) ...[
                Icon(Icons.check_rounded, size: 17, color: text),
                const SizedBox(width: 6),
              ],
              Flexible(
                child: Text(
                  label,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  textAlign: TextAlign.center,
                  style: AppStyle.txtSFProDisplayLight16.copyWith(
                    fontSize: 15.5,
                    height: 1.2,
                    fontWeight: selected ? FontWeight.w600 : FontWeight.w400,
                    color: text,
                  ),
                ),
              ),
            ]),
          ),
        ),
      ),
    );
  }
}

class PickAddCapsule extends StatelessWidget {
  final String label;
  final double maxWidth;
  final VoidCallback onTap;

  const PickAddCapsule({Key? key, required this.label, required this.maxWidth, required this.onTap}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: label,
      excludeSemantics: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: CustomPaint(
          painter: _DashedPill(AppColors.textSecondary.withOpacity(0.55)),
          child: Container(
            constraints: BoxConstraints(minHeight: 44, maxWidth: maxWidth < 120 ? 120 : maxWidth),
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            child: Row(mainAxisSize: MainAxisSize.min, children: [
              const Icon(Icons.add_rounded, size: 18, color: AppColors.textSecondary),
              const SizedBox(width: 6),
              Flexible(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppStyle.txtSFProDisplayLight16.copyWith(fontSize: 15.5, color: AppColors.textSecondary),
                ),
              ),
            ]),
          ),
        ),
      ),
    );
  }
}

/// A fully rounded outline made of short dashes.
class _DashedPill extends CustomPainter {
  final Color color;
  _DashedPill(this.color);

  @override
  void paint(Canvas canvas, Size size) {
    final r = RRect.fromRectAndRadius(Offset.zero & size, Radius.circular(size.height / 2));
    final path = Path()..addRRect(r.deflate(0.5));
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.2;
    for (final m in path.computeMetrics()) {
      var d = 0.0;
      while (d < m.length) {
        canvas.drawPath(m.extractPath(d, (d + 5).clamp(0, m.length)), paint);
        d += 9;
      }
    }
  }

  @override
  bool shouldRepaint(covariant _DashedPill old) => old.color != color;
}
