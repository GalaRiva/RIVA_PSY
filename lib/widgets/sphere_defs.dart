import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:riva_psy/core/models/event_model.dart';
import 'package:riva_psy/widgets/sphere_picker.dart';

/// A sphere of life by the stable keys of the standard entries that belong to
/// it. The order of [keys] is the order on the page and never changes.
class SphereDef {
  final String id;
  final String titleKey;
  final Color tint;
  final Color dot;
  final List<String> keys;
  const SphereDef(this.id, this.titleKey, this.tint, this.dot, this.keys);
}

/// Id of the sphere that holds what the person added themselves.
const mineSphere = 'mine';
const _mineTint = Color(0xFFEFF0F0);
const _mineDot = Color(0xFFA0A7AB);

/// Splits [items] into the spheres of [defs], in a fixed order. Anything that
/// is not one of the standard entries (what the person added) goes to the last
/// sphere, titled [mineTitleKey], which exists only when it has something in
/// it. Empty spheres are left out.
List<SphereGroup> groupIntoSpheres(List<EventModel> items, List<SphereDef> defs, String mineTitleKey) {
  final bySphere = <String, List<EventModel>>{for (final s in defs) s.id: [], mineSphere: []};
  final home = <String, String>{for (final s in defs) for (final k in s.keys) k: s.id};
  for (final e in items) {
    bySphere[home[e.key] ?? mineSphere]!.add(e);
  }
  final out = <SphereGroup>[];
  for (final s in defs) {
    final list = bySphere[s.id]!;
    if (list.isEmpty) continue;
    // The order of the sphere's own list, not the order of the box.
    list.sort((a, b) => s.keys.indexOf(a.key!).compareTo(s.keys.indexOf(b.key!)));
    out.add(SphereGroup(id: s.id, title: s.titleKey.tr(), tint: s.tint, dot: s.dot, items: list));
  }
  final mine = bySphere[mineSphere]!;
  if (mine.isNotEmpty) {
    out.add(SphereGroup(id: mineSphere, title: mineTitleKey.tr(), tint: _mineTint, dot: _mineDot, items: mine));
  }
  return out;
}
