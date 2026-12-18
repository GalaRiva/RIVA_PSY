import 'package:flutter/material.dart';
import 'package:riva_psy/core/app_export.dart';
import 'package:riva_psy/core/models/event_model.dart';
import 'package:riva_psy/core/utils/haptics.dart';
import 'package:riva_psy/theme/app_colors.dart';
import 'package:riva_psy/widgets/sphere_picker.dart';

/// "Сомнение +" and "Сомнение -" are one concept: the examples on a tile name it once.
String _concept(String name) => name.replaceAll(RegExp(r'\s*[+\-−]\s*$'), '').trim();

/// A few words that tell what a family holds, from the family's own items.
String familyExamples(SphereGroup g, {int count = 3}) {
  final seen = <String>[];
  for (final e in g.items) {
    final c = _concept(e.localizedName);
    if (c.isNotEmpty && !seen.contains(c)) seen.add(c);
    if (seen.length == count) break;
  }
  return seen.join(', ');
}

/// Picks one item out of many families in two quiet steps: a tile for each
/// family (its name, a few example words, and the chosen word when it is in
/// that family), then a sheet from below with the family's capsules. The
/// search field on top looks through all families at once. A dashed capsule
/// in every sheet adds the person's own.
class FamilyPicker extends StatefulWidget {
  final List<SphereGroup> groups;
  final String? selectedId;
  final ValueChanged<EventModel> onSelect;
  final VoidCallback? onAdd;
  final String searchHint;
  final String addLabel;
  final String emptyText;
  final Color Function(EventModel)? colorOf;

  const FamilyPicker({
    Key? key,
    required this.groups,
    required this.selectedId,
    required this.onSelect,
    required this.searchHint,
    required this.addLabel,
    required this.emptyText,
    this.onAdd,
    this.colorOf,
  }) : super(key: key);

  @override
  State<FamilyPicker> createState() => _FamilyPickerState();
}

class _FamilyPickerState extends State<FamilyPicker> {
  final _query = TextEditingController();

  @override
  void dispose() {
    _query.dispose();
    super.dispose();
  }

  void _select(EventModel e) {
    if (e.identity != widget.selectedId) Haptics.select();
    widget.onSelect(e);
  }

  Future<void> _open(SphereGroup g) async {
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: AppColors.background,
      barrierColor: Colors.black.withOpacity(0.28),
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(28))),
      builder: (sheet) => _FamilySheet(
        group: g,
        selectedId: widget.selectedId,
        colorOf: widget.colorOf,
        addLabel: widget.addLabel,
        onPick: (e) {
          // The pulse first, while the finger is still down, then the sheet closes.
          _select(e);
          Navigator.pop(sheet);
        },
        onAdd: widget.onAdd == null
            ? null
            : () {
                Navigator.pop(sheet);
                widget.onAdd!();
              },
      ),
    );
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
              : SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(10, 12, 10, 28),
                  child: Column(children: [for (final g in widget.groups) _tile(g)]),
                ),
        ),
      ],
    );
  }

  Widget _tile(SphereGroup g) {
    EventModel? chosen;
    for (final e in g.items) {
      if (e.identity == widget.selectedId) chosen = e;
    }
    final accent = chosen == null ? null : widget.colorOf?.call(chosen);
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: Semantics(
        button: true,
        label: '${g.title}. ${familyExamples(g)}',
        excludeSemantics: true,
        child: GestureDetector(
          key: ValueKey('fam_${g.id}'),
          behavior: HitTestBehavior.opaque,
          onTap: () {
            Haptics.light();
            _open(g);
          },
          child: SoftBlock(
            color: g.tint,
            feather: 13,
            radius: 34,
            padding: const EdgeInsets.fromLTRB(30, 22, 22, 22),
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 52),
              child: Row(children: [
                Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text(g.title,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: AppStyle.txtSFProDisplayLight16.copyWith(fontWeight: FontWeight.w600, color: AppColors.textPrimary, height: 1.2)),
                    const SizedBox(height: 4),
                    if (chosen != null)
                      Container(
                        key: ValueKey('fam_chosen_${g.id}'),
                        padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 7),
                        decoration: ShapeDecoration(
                          color: accent ?? Colors.white,
                          shape: const StadiumBorder(side: BorderSide(color: AppColors.primary, width: 2)),
                          shadows: [BoxShadow(color: AppColors.primary.withOpacity(0.25), blurRadius: 12, offset: const Offset(0, 4))],
                        ),
                        child: Row(mainAxisSize: MainAxisSize.min, children: [
                          Icon(Icons.check_rounded, size: 16, color: accent == null ? AppColors.primary : onColor(accent)),
                          const SizedBox(width: 5),
                          Flexible(
                            child: Text(chosen.localizedName,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: AppStyle.txtSFProDisplayLight16.copyWith(
                                    fontSize: 14, fontWeight: FontWeight.w600, color: accent == null ? AppColors.textPrimary : onColor(accent))),
                          ),
                        ]),
                      )
                    else
                      Text(familyExamples(g),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: AppStyle.txtSFProDisplayLight16.copyWith(fontSize: 13.5, color: AppColors.textSecondary)),
                  ]),
                ),
                const SizedBox(width: 8),
                const Icon(Icons.chevron_right_rounded, size: 24, color: AppColors.textSecondary),
              ]),
            ),
          ),
        ),
      ),
    );
  }
}

class _FamilySheet extends StatelessWidget {
  final SphereGroup group;
  final String? selectedId;
  final Color Function(EventModel)? colorOf;
  final String addLabel;
  final ValueChanged<EventModel> onPick;
  final VoidCallback? onAdd;

  const _FamilySheet({required this.group, required this.selectedId, required this.colorOf, required this.addLabel, required this.onPick, required this.onAdd});

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      top: false,
      child: LayoutBuilder(
        builder: (context, box) => SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 10, 20, 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(width: 40, height: 4, decoration: BoxDecoration(color: AppColors.divider, borderRadius: BorderRadius.circular(2))),
              ),
              const SizedBox(height: 18),
              Text(group.title,
                  style: AppStyle.txtSFProDisplayLight16.copyWith(fontSize: 18, fontWeight: FontWeight.w700, color: AppColors.textPrimary)),
              const SizedBox(height: 18),
              Wrap(
                key: const ValueKey('fam_sheet'),
                spacing: 10,
                runSpacing: 12,
                children: [
                  for (final e in group.items)
                    PickCapsule(
                      key: ValueKey('sp_item_${e.identity}'),
                      label: e.localizedName,
                      selected: e.identity == selectedId,
                      accent: colorOf?.call(e),
                      maxWidth: box.maxWidth - 40,
                      onTap: () => onPick(e),
                    ),
                  if (onAdd != null) PickAddCapsule(key: const ValueKey('sp_add'), label: addLabel, maxWidth: box.maxWidth - 40, onTap: onAdd!),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
