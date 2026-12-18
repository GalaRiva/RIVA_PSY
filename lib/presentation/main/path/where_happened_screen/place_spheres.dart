import 'package:flutter/material.dart';
import 'package:riva_psy/core/models/event_model.dart';
import 'package:riva_psy/widgets/sphere_defs.dart';
import 'package:riva_psy/widgets/sphere_picker.dart';

/// Id of the sphere that holds the places the person added themselves.
const placeMineSphere = mineSphere;

// The standard places (K25Repo.standartEventList) by their stable keys, grouped
// by the part of life they belong to. The tints are pale washes in quiet,
// earthy tones, deliberately apart from the emotion colours.
const _spheres = <SphereDef>[
  SphereDef('home', 'sph_place_home', Color(0xFFF3ECE4), Color(0xFFC9A98C), ['home', 'visiting', 'cottage']),
  SphereDef('road', 'sph_place_road', Color(0xFFE8EEF2), Color(0xFF8FA8BA),
      ['car', 'public_transport', 'bus_stop', 'plane', 'elevator', 'street']),
  SphereDef('work', 'sph_place_work', Color(0xFFEAEFE8), Color(0xFF93A88B), ['work', 'school', 'university']),
  SphereDef('leisure', 'sph_place_leisure', Color(0xFFF2E9EC), Color(0xFFBE94A2),
      ['cafe', 'restaurant', 'cinema', 'theater', 'museum', 'club', 'gym', 'park', 'public_event']),
  SphereDef('shops', 'sph_place_shops', Color(0xFFF1EEE3), Color(0xFFBDB07A), ['shop', 'mall', 'beauty_salon', 'service']),
  SphereDef('online', 'sph_place_online', Color(0xFFECEAF3), Color(0xFF9C94C2), ['internet', 'social_media']),
  SphereDef('health', 'sph_place_health', Color(0xFFE6F0EF), Color(0xFF7FAAA6), ['hospital', 'clinic', 'public_institution']),
];

/// The places in their spheres; what the person added goes to «Мои места».
List<SphereGroup> placeSpheres(List<EventModel> items) => groupIntoSpheres(items, _spheres, 'sph_place_mine');
