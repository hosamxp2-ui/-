import 'package:flutter/material.dart';

import '../models/content.dart';
import '../services/audio_handler.dart';
import 'common.dart';

/// زر التنزيل بحالاته: تنزيل، جارٍ، في الطابور، محفوظ.
class DownloadButton extends StatelessWidget {
  const DownloadButton({super.key, required this.handler, required this.item});
  final LessonAudioHandler handler;
  final ContentItem item;

  @override
  Widget build(BuildContext context) {
    final d = handler.downloads;
    return ListenableBuilder(
      listenable: d,
      builder: (_, __) {
        if (d.isDownloaded(item.id)) {
          return IconButton(
              tooltip: 'حذف التنزيل',
              icon: const Icon(Icons.download_done),
              onPressed: () => d.remove([item.id]));
        }
        if (d.isQueued(item.id)) {
          return IconButton(
              tooltip: 'إلغاء',
              icon: SizedBox.square(
                  dimension: 22,
                  child: CircularProgressIndicator(
                      strokeWidth: 2,
                      value: d.activeId == item.id ? d.progress : 0.05)),
              onPressed: () => d.remove([item.id]));
        }
        return IconButton(
            tooltip: 'تنزيل',
            icon: const Icon(Icons.download_outlined),
            onPressed: () => d.enqueue([item]));
      },
    );
  }
}

class FavoriteButton extends StatelessWidget {
  const FavoriteButton({super.key, required this.handler, required this.item});
  final LessonAudioHandler handler;
  final ContentItem item;

  @override
  Widget build(BuildContext context) => ListenableBuilder(
        listenable: handler.store,
        builder: (_, __) => IconButton(
          tooltip: 'المفضلة',
          icon: Icon(handler.store.isFavorite(item.id)
              ? Icons.favorite
              : Icons.favorite_border),
          onPressed: () => handler.store.toggleLesson(item),
        ),
      );
}

class LessonTile extends StatelessWidget {
  const LessonTile(
      {super.key,
      required this.handler,
      required this.lessons,
      required this.index});
  final LessonAudioHandler handler;
  final List<ContentItem> lessons;
  final int index;

  @override
  Widget build(BuildContext context) {
    final item = lessons[index];
    return AppCard(
      onTap: () => handler.playLessons(lessons, index),
      child: Column(children: [
        ListTile(
          title: Text(item.title),
          trailing: Row(mainAxisSize: MainAxisSize.min, children: [
            FavoriteButton(handler: handler, item: item),
            DownloadButton(handler: handler, item: item),
          ]),
        ),
        ListenableBuilder(
          listenable: handler.store,
          builder: (_, __) => LinearProgressIndicator(
              value: handler.store.lessonFraction(item.id),
              minHeight: 3,
              backgroundColor: Colors.transparent),
        ),
      ]),
    );
  }
}
