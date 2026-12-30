import 'package:audio_service/audio_service.dart';
import 'package:flutter/material.dart';

import '../services/audio_handler.dart';
import '../theme/app_theme.dart';
import '../widgets/common.dart';
import '../widgets/lesson_tile.dart';
import 'controls.dart';
import 'seek_bar.dart';

class FullPlayer extends StatelessWidget {
  const FullPlayer({super.key, required this.handler});
  final LessonAudioHandler handler;

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: const AppTopBar(title: 'الدرس'),
        body: SafeArea(
          child: StreamBuilder<MediaItem?>(
            stream: handler.mediaItem,
            builder: (_, snap) {
              final item = snap.data;
              final lesson = handler.current;
              if (item == null || lesson == null) {
                return const StatusView(message: 'اختر درساً لتشغيله');
              }
              return ListView(padding: const EdgeInsets.all(20), children: [
                Container(
                  height: 220,
                  clipBehavior: Clip.antiAlias,
                  decoration: BoxDecoration(
                      color: AppColors.green,
                      borderRadius: BorderRadius.circular(28)),
                  child: const CustomPaint(painter: StarPattern()),
                ),
                const SizedBox(height: 20),
                Text(item.title,
                    textAlign: TextAlign.center,
                    style: const TextStyle(fontSize: 22)),
                if (item.album != null)
                  Text(item.album!,
                      textAlign: TextAlign.center,
                      style: const TextStyle(color: AppColors.gold)),
                ValueListenableBuilder<String?>(
                  valueListenable: handler.error,
                  builder: (_, error, __) => error == null
                      ? const SizedBox(height: 12)
                      : StatusView(message: error, onRetry: handler.play),
                ),
                SeekBar(handler: handler),
                PlayerControls(handler: handler, large: true),
                Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                  FavoriteButton(handler: handler, item: lesson),
                  DownloadButton(handler: handler, item: lesson),
                ]),
              ]);
            },
          ),
        ),
      );
}
