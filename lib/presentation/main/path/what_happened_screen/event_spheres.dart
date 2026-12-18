import 'package:flutter/material.dart';
import 'package:riva_psy/core/models/event_model.dart';
import 'package:riva_psy/widgets/sphere_defs.dart';
import 'package:riva_psy/widgets/sphere_picker.dart';

/// Id of the sphere that holds the situations the person added themselves.
const eventMineSphere = mineSphere;

// The standard situations (K22Repo.standartEventList) by their stable keys.
const _spheres = <SphereDef>[
  SphereDef('sleep', 'sph_event_sleep', Color(0xFFE9ECF3), Color(0xFF8E9BBF),
      ['rest', 'sleep', 'waking_up', 'falling_asleep', 'night_awakenings', 'insomnia', 'nightmare', 'lack_of_sleep']),
  SphereDef('body', 'sph_event_body', Color(0xFFE6F0EF), Color(0xFF7FAAA6),
      ['sports', 'self_care', 'illness', 'alcohol_intoxication', 'hangover', 'sex']),
  SphereDef('chores', 'sph_event_chores', Color(0xFFF3ECE4), Color(0xFFC9A98C),
      ['cleaning', 'cooking', 'shopping', 'walk', 'commute_to_work', 'commute_to_school', 'being_late', 'lost_item']),
  SphereDef('leisure', 'sph_event_leisure', Color(0xFFF2E9EC), Color(0xFFBE94A2),
      ['reading', 'hobby', 'dance', 'music', 'playing_video_game', 'watching_movie_series', 'watching_news']),
  SphereDef('work', 'sph_event_work', Color(0xFFEAEFE8), Color(0xFF93A88B),
      ['exam', 'test', 'performance', 'event_preparation', 'business_meeting']),
  SphereDef('meet', 'sph_event_meet', Color(0xFFE8EEF2), Color(0xFF8FA8BA),
      ['meeting_people', 'unexpected_encounter', 'waiting_for_person', 'meeting', 'guests_arriving', 'meeting_expectations', 'meeting_rescheduled']),
  SphereDef('talk', 'sph_event_talk', Color(0xFFECEAF3), Color(0xFF9C94C2),
      ['communication', 'online_communication', 'upcoming_conversation', 'argument', 'being_ignored', 'deception']),
];

/// The situations in their spheres; what the person added goes to «Мои события».
List<SphereGroup> eventSpheres(List<EventModel> items) => groupIntoSpheres(items, _spheres, 'sph_event_mine');
