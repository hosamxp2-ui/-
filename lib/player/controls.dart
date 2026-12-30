import 'package:audio_service/audio_service.dart';
import 'package:flutter/material.dart';

import '../services/audio_handler.dart';

/// أزرار التشغيل لا تنعكس في RTL.
class PlayerControls extends StatelessWidget {
  const PlayerControls({super.key, required this.handler, this.large = false});
  final LessonAudioHandler handler;
  final bool large;

  @override
  Widget build(BuildContext context) {
    final size = large ? 32.0 : 22.0;
    Widget button(String tip, IconData icon, VoidCallback onTap) => IconButton(
        tooltip: tip,
        iconSize: size,
        visualDensity: VisualDensity.compact,
        icon: Icon(icon),
        onPressed: onTap);

    return StreamBuilder<PlaybackState>(
      stream: handler.playbackState,
      builder: (context, snap) {
        final playing = snap.data?.playing ?? false;
        final speed = snap.data?.speed ?? handler.store.speed;
        return Directionality(
          textDirection: TextDirection.ltr,
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              PopupMenuButton<double>(
                tooltip: 'السرعة',
                onSelected: handler.setSpeed,
                itemBuilder: (_) => [
                  for (final v in const [0.75, 1.0, 1.25, 1.5, 1.75, 2.0])
                    CheckedPopupMenuItem(
                        value: v, checked: v == speed, child: Text('${v}x')),
                ],
                child: Padding(
                    padding: const EdgeInsets.all(8), child: Text('${speed}x')),
              ),
              button('السابق', Icons.skip_previous, handler.skipToPrevious),
              button('رجوع سريع', Icons.fast_rewind, handler.rewind),
              IconButton.filled(
                tooltip: playing ? 'إيقاف' : 'تشغيل',
                iconSize: large ? 44 : 24,
                icon: Icon(playing ? Icons.pause : Icons.play_arrow),
                onPressed: playing ? handler.pause : handler.play,
              ),
              button('تقديم سريع', Icons.fast_forward, handler.fastForward),
              button('التالي', Icons.skip_next, handler.skipToNext),
              ListenableBuilder(
                listenable: handler.sleep,
                builder: (_, __) => button(
                    'مؤقت النوم',
                    handler.sleep.active
                        ? Icons.bedtime
                        : Icons.bedtime_outlined,
                    () => _sleepSheet(context)),
              ),
            ],
          ),
        );
      },
    );
  }

  void _sleepSheet(BuildContext context) {
    final sleep = handler.sleep;
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (sheet) {
        Widget option(String label, VoidCallback run) => ListTile(
            title: Text(label),
            onTap: () {
              run();
              Navigator.pop(sheet);
            });
        return SafeArea(
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            for (final m in const [10, 15, 30, 45, 60])
              option('بعد $m دقيقة', () => sleep.after(Duration(minutes: m))),
            option('عند نهاية الدرس', sleep.atEndOfLesson),
            if (sleep.active) option('إلغاء المؤقت', sleep.cancel),
          ]),
        );
      },
    );
  }
}
