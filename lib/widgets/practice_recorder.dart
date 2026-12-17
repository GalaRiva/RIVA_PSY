import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:riva_psy/core/services/audio/app_audio_service.dart';
import 'package:riva_psy/core/services/personalization/practice_log.dart';
import 'package:riva_psy/core/services/personalization/practice_marks.dart';
import 'package:riva_psy/widgets/practice_feedback.dart';

/// Mounted once next to the mini-player: writes into the on-phone practice log
/// when a catalog audio has really been listened to (a minute, or to the end).
class PracticeRecorderHost extends StatefulWidget {
  const PracticeRecorderHost({Key? key}) : super(key: key);

  @override
  State<PracticeRecorderHost> createState() => _PracticeRecorderHostState();
}

class _PracticeRecorderHostState extends State<PracticeRecorderHost> {
  StreamSubscription<String>? _sub;
  String? _url;
  Duration _from = Duration.zero;
  bool _logged = false;

  @override
  void initState() {
    super.initState();
    AppAudioService.instance.state.addListener(_onState);
    _sub = AppAudioService.instance.onCompleted.listen(_onCompleted);
  }

  @override
  void dispose() {
    AppAudioService.instance.state.removeListener(_onState);
    _sub?.cancel();
    super.dispose();
  }

  void _onState() {
    final st = AppAudioService.instance.state.value;
    final track = st.track;
    if (track == null || track.isLocalFile) return;
    if (track.url != _url) {
      _url = track.url;
      _from = st.position;
      _logged = false;
    }
    if (_logged || !st.playing) return;
    if (st.position - _from >= PracticeLog.minListened) {
      _logged = true;
      _write(track.url, completed: false);
    }
  }

  void _onCompleted(String id) {
    final track = AppAudioService.instance.state.value.track;
    if (track == null || track.id != id || track.isLocalFile) return;
    _write(track.url, completed: true);
    // The next play of the same audio is measured from its start again.
    _url = null;
  }

  void _write(String url, {required bool completed}) {
    final parsed = PracticeKeys.fromAudioUrl(url);
    if (parsed == null) return;
    final program = parsed.group.startsWith('program_') || PracticeFeedback.inCourse > 0;
    PracticeLog.add(PracticeEvent(
      key: parsed.key,
      kind: PracticeKind.audio,
      group: parsed.group,
      source: program ? PracticeSource.program : PracticeSource.of(url),
      completed: completed,
      at: DateTime.now(),
    ));
  }

  @override
  Widget build(BuildContext context) => const SizedBox.shrink();
}
