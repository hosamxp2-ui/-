import 'package:audio_service/audio_service.dart';
import 'package:flutter/material.dart';

import '../services/audio_handler.dart';
import '../theme/app_theme.dart';
import 'controls.dart';
import 'full_player.dart';
import 'seek_bar.dart';

class MiniPlayer extends StatelessWidget {
  const MiniPlayer({super.key, required this.handler});
  final LessonAudioHandler handler;

  @override
  Widget build(BuildContext context) => StreamBuilder<MediaItem?>(
        stream: handler.mediaItem,
        builder: (context, snap) {
          final item = snap.data;
          if (item == null) return const SizedBox.shrink();
          return Material(
            color: AppColors.card,
            elevation: 8,
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              SeekBar(handler: handler, compact: true),
              InkWell(
                onTap: () => Navigator.of(context).push(MaterialPageRoute<void>(
                    fullscreenDialog: true,
                    builder: (_) => FullPlayer(handler: handler))),
                child: ValueListenableBuilder<String?>(
                  valueListenable: handler.error,
                  builder: (_, error, __) => ListTile(
                    dense: true,
                    title: Text(error ?? item.title,
                        maxLines: 1, overflow: TextOverflow.ellipsis),
                    trailing: const Icon(Icons.expand_less),
                  ),
                ),
              ),
              Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 8),
                  child: PlayerControls(handler: handler)),
            ]),
          );
        },
      );
}
