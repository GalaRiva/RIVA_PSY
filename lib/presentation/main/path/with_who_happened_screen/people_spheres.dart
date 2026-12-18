import 'package:flutter/material.dart';
import 'package:riva_psy/core/models/event_model.dart';
import 'package:riva_psy/widgets/sphere_defs.dart';
import 'package:riva_psy/widgets/sphere_picker.dart';

/// Id of the sphere that holds the people the person added themselves.
const peopleMineSphere = mineSphere;

// The standard people (K26Repo.standartEventList) by their stable keys.
const _spheres = <SphereDef>[
  SphereDef('family', 'sph_who_family', Color(0xFFF3ECE4), Color(0xFFC9A98C), [
    'myself', 'family', 'mom', 'dad', 'brother', 'sister', 'grandma', 'grandpa', 'aunt', 'uncle', 'close_relative',
    'son', 'daughter', 'pet'
  ]),
  SphereDef('couple', 'sph_who_couple', Color(0xFFF2E9EC), Color(0xFFBE94A2),
      ['significant_other', 'girlfriend', 'husband', 'wife']),
  SphereDef('friends', 'sph_who_friends', Color(0xFFE8EEF2), Color(0xFF8FA8BA), ['friend', 'acquaintance', 'online_friend']),
  SphereDef('work', 'sph_who_work', Color(0xFFEAEFE8), Color(0xFF93A88B),
      ['colleague', 'classmate', 'director', 'subordinate', 'organization_employee']),
  SphereDef('strangers', 'sph_who_strangers', Color(0xFFECEAF3), Color(0xFF9C94C2), ['passerby', 'online_person']),
];

/// The people in their spheres; whoever the person added goes to «Мои люди».
List<SphereGroup> peopleSpheres(List<EventModel> items) => groupIntoSpheres(items, _spheres, 'sph_who_mine');
