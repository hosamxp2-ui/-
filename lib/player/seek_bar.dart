import 'package:flutter/material.dart';

import '../services/audio_handler.dart';

String _time(Duration d) {
  String two(int n) => n.toString().padLeft(2, '0');
  final h = d.inHours;
  final ms = '${two(d.inMinutes % 60)}:${two(d.inSeconds % 60)}';
  return h > 0 ? '$h:$ms' : ms;
}

class SeekBar extends StatefulWidget {
  const SeekBar({super.key, required this.handler, this.compact = false});
  final LessonAudioHandler handler;
  final bool compact;

  @override
  State<SeekBar> createState() => _SeekBarState();
}

class _SeekBarState extends State<SeekBar> {
  double? _drag;

  @override
  Widget build(BuildContext context) => Directionality(
        textDirection: TextDirection.ltr,
        child: StreamBuilder<Duration>(
          stream: widget.handler.player.positionStream,
          builder: (_, snap) {
            final total = widget.handler.player.duration ?? Duration.zero;
            final max = total.inMilliseconds.toDouble();
            final pos = (snap.data ?? Duration.zero).inMilliseconds.toDouble();
            final value = (_drag ?? pos).clamp(0.0, max);
            if (widget.compact) {
              return LinearProgressIndicator(
                  value: max > 0 ? value / max : 0, minHeight: 3);
            }
            return Column(children: [
              Slider(
                value: value,
                max: max > 0 ? max : 1,
                onChanged:
                    max > 0 ? (v) => setState(() => _drag = v) : null,
                onChangeEnd: (v) async {
                  await widget.handler.seek(Duration(milliseconds: v.round()));
                  if (mounted) setState(() => _drag = null);
                },
              ),
              Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                Text(_time(Duration(milliseconds: value.round()))),
                Text(_time(total)),
              ]),
            ]);
          },
        ),
      );
}
