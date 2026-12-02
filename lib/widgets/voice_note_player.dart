import 'dart:io';

import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';

import '../core/services/audio/app_audio_service.dart';
import '../core/services/audio/app_audio_track.dart';
import '../core/services/voice_note_storage.dart';
import '../core/utils/color_constant.dart';
import '../core/utils/size_utils.dart';
import '../theme/app_style.dart';

/// Inline player for the user's own voice note: play / pause, progress and
/// delete. Used on the diary card and on the final screen of the "Path".
///
/// Playback goes through [AppAudioService], so it never overlaps with a
/// practice, and the global mini-player bar stays hidden for it.
///
/// [onDelete] must remove the file AND the reference in the model (see
/// [VoiceNoteStorage.deleteForEvent]); this widget only asks the user to
/// confirm and then collapses itself.
class VoiceNotePlayer extends StatefulWidget {
  final String storedPath;
  final Future<void> Function() onDelete;
  final EdgeInsetsGeometry? margin;

  const VoiceNotePlayer({
    Key? key,
    required this.storedPath,
    required this.onDelete,
    this.margin,
  }) : super(key: key);

  @override
  State<VoiceNotePlayer> createState() => _VoiceNotePlayerState();
}

class _VoiceNotePlayerState extends State<VoiceNotePlayer> {
  File? _file;
  bool _loaded = false;
  bool _deleted = false;

  @override
  void initState() {
    super.initState();
    _resolve();
  }

  @override
  void didUpdateWidget(covariant VoiceNotePlayer oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.storedPath != widget.storedPath) {
      _loaded = false;
      _resolve();
    }
  }

  Future<void> _resolve() async {
    final f = await VoiceNoteStorage.resolve(widget.storedPath);
    if (!mounted) return;
    setState(() {
      _file = f;
      _loaded = true;
    });
  }

  @override
  void dispose() {
    // A voice note has no other control once its screen is gone (the
    // global mini-player bar ignores it), so don't leave it playing.
    final f = _file;
    if (f != null && AppAudioService.instance.isCurrent(f.path)) {
      AppAudioService.instance.stop();
    }
    super.dispose();
  }

  Future<void> _togglePlay() async {
    final f = _file;
    if (f == null) return;
    final service = AppAudioService.instance;
    try {
      if (service.isCurrent(f.path)) {
        await service.togglePlayPause();
      } else {
        await service.play(AppAudioTrack(
          id: f.path,
          url: f.path,
          title: 'voice_record'.tr(),
          isLocalFile: true,
        ));
      }
    } catch (_) {
      if (!mounted) return;
      setState(() => _file = null); // unreadable file: show the "missing" state
    }
  }

  Future<void> _confirmDelete() async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('voice_note_delete_title'.tr()),
        content: Text('voice_note_delete_body'.tr()),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: Text('cancel'.tr()),
          ),
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child: Text('delete'.tr()),
          ),
        ],
      ),
    );
    if (ok != true) return;
    final f = _file;
    if (f != null && AppAudioService.instance.isCurrent(f.path)) {
      await AppAudioService.instance.stop();
    }
    await widget.onDelete();
    if (!mounted) return;
    setState(() => _deleted = true);
  }

  String _fmt(Duration d) {
    final m = d.inMinutes.remainder(60).toString().padLeft(2, '0');
    final s = d.inSeconds.remainder(60).toString().padLeft(2, '0');
    return '$m:$s';
  }

  @override
  Widget build(BuildContext context) {
    if (_deleted || !_loaded) return const SizedBox.shrink();
    final accent = ColorConstant.cyan700;
    final muted = ColorConstant.gray500;

    final f = _file;
    if (f == null) {
      return Container(
        margin: widget.margin,
        child: Row(
          children: [
            Expanded(
              child: Text(
                'voice_note_missing'.tr(),
                style: AppStyle.txtSFProDisplayLight11Gray800,
              ),
            ),
            _deleteButton(muted),
          ],
        ),
      );
    }

    return Container(
      margin: widget.margin,
      padding: EdgeInsets.symmetric(
          horizontal: getHorizontalSize(8), vertical: getVerticalSize(6)),
      decoration: BoxDecoration(
        color: accent.withOpacity(0.07),
        borderRadius: BorderRadius.circular(getHorizontalSize(24)),
      ),
      child: ValueListenableBuilder<AppAudioState>(
        valueListenable: AppAudioService.instance.state,
        builder: (context, st, _) {
          final mine = st.isCurrent(f.path);
          final playing = mine && st.playing;
          final position = mine ? st.position : Duration.zero;
          final duration = mine ? st.duration : Duration.zero;
          final progress = duration.inMilliseconds > 0
              ? (position.inMilliseconds / duration.inMilliseconds)
                  .clamp(0.0, 1.0)
              : 0.0;
          return Row(
            children: [
              Semantics(
                button: true,
                label: (playing ? 'stop' : 'play').tr(),
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: _togglePlay,
                  child: Container(
                    width: getSize(34),
                    height: getSize(34),
                    decoration:
                        BoxDecoration(color: accent, shape: BoxShape.circle),
                    child: Icon(
                      playing ? Icons.pause_rounded : Icons.play_arrow_rounded,
                      color: Colors.white,
                      size: getSize(22),
                    ),
                  ),
                ),
              ),
              SizedBox(width: getHorizontalSize(10)),
              Expanded(
                // No LayoutBuilder here: the diary card sits inside an
                // IntrinsicHeight, which LayoutBuilder can't be measured by.
                child: Builder(
                  builder: (barContext) => GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTapDown: (d) {
                      final box = barContext.findRenderObject() as RenderBox?;
                      if (mine &&
                          duration > Duration.zero &&
                          box != null &&
                          box.size.width > 0) {
                        final ratio =
                            (d.localPosition.dx / box.size.width).clamp(0.0, 1.0);
                        AppAudioService.instance.seek(Duration(
                            milliseconds:
                                (duration.inMilliseconds * ratio).round()));
                      }
                    },
                    child: Padding(
                      padding:
                          EdgeInsets.symmetric(vertical: getVerticalSize(10)),
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(3),
                        child: LinearProgressIndicator(
                          value: progress,
                          minHeight: 4,
                          backgroundColor: accent.withOpacity(0.18),
                          valueColor: AlwaysStoppedAnimation<Color>(accent),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
              SizedBox(width: getHorizontalSize(10)),
              Text(
                duration > Duration.zero
                    ? '${_fmt(position)} / ${_fmt(duration)}'
                    : '',
                style: AppStyle.txtSFProDisplayLight11Gray800
                    .copyWith(fontSize: getFontSize(10)),
              ),
              _deleteButton(muted),
            ],
          );
        },
      ),
    );
  }

  Widget _deleteButton(Color color) => Semantics(
        button: true,
        label: 'delete'.tr(),
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: _confirmDelete,
          child: SizedBox(
            width: getSize(36),
            height: getSize(36),
            child: Icon(Icons.delete_outline_rounded,
                color: color, size: getSize(20)),
          ),
        ),
      );
}
