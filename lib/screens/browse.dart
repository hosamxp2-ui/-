import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../data/content_repository.dart';
import '../main.dart';
import '../models/content.dart';
import '../widgets/common.dart';
import '../widgets/lesson_tile.dart';

void open(BuildContext context, Widget screen) => Navigator.of(context)
    .push(MaterialPageRoute<void>(builder: (_) => screen));

Future<void> openLink(String url) =>
    launchUrl(Uri.parse(url), mode: LaunchMode.externalApplication);

class Loader<T> extends StatefulWidget {
  const Loader({super.key, required this.load, required this.builder});
  final Future<Loaded<T>> Function() load;
  final Widget Function(List<T>) builder;

  @override
  State<Loader<T>> createState() => _LoaderState<T>();
}

class _LoaderState<T> extends State<Loader<T>> {
  late Future<Loaded<T>> _future = widget.load();

  @override
  Widget build(BuildContext context) => FutureBuilder<Loaded<T>>(
        future: _future,
        builder: (_, snap) {
          if (snap.connectionState != ConnectionState.done) {
            return const StatusView();
          }
          final data = snap.data?.data;
          if (data == null) {
            return StatusView(
                message: '${snap.error}',
                onRetry: () => setState(() {
                      _future = widget.load();
                    }));
          }
          if (data.isEmpty) return const StatusView(message: 'لا توجد مواد');
          return widget.builder(data);
        },
      );
}

class CategoriesScreen extends StatelessWidget {
  const CategoriesScreen(
      {super.key, this.section = Section.sounds, required this.tab, this.parent});
  final Section section;
  final String tab;
  final Category? parent;

  Widget _list(BuildContext context, List<Category> cats) => ListView(children: [
        for (final c in cats)
          SeriesCard(
            title: c.title,
            onTap: () => open(
                context,
                c.children.isEmpty
                    ? ItemsScreen(
                        section: section,
                        tab: tab,
                        seriesId: c.id,
                        title: c.title)
                    : CategoriesScreen(section: section, tab: tab, parent: c)),
          ),
      ]);

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppTopBar(title: parent?.title ?? contentTabs[section]![tab]!),
        body: parent != null
            ? _list(context, parent!.children)
            : Loader<Category>(
                load: () => repo.categories(section, tab),
                builder: (c) => _list(context, c)),
      );
}

class ItemsScreen extends StatelessWidget {
  const ItemsScreen(
      {super.key,
      required this.section,
      required this.tab,
      this.seriesId = '0',
      required this.title});
  final Section section;
  final String tab, seriesId, title;

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppTopBar(title: title),
        body: Loader<ContentItem>(
          load: () => repo.allItems(section, tab, seriesId: seriesId),
          builder: (items) => ListView.builder(
            itemCount: items.length + 1,
            itemBuilder: (context, i) {
              if (i == 0) {
                return section == Section.sounds
                    ? _header(items)
                    : const SizedBox(height: 8);
              }
              final item = items[i - 1];
              if (item.audioUrl != null) {
                return LessonTile(handler: audio, lessons: items, index: i - 1);
              }
              return ItemCard(item);
            },
          ),
        ),
      );

  Widget _header(List<ContentItem> items) {
    final d = audio.downloads;
    final key = '$tab|$seriesId';
    return ListenableBuilder(
      listenable: Listenable.merge([audio.store, d]),
      builder: (_, __) => Padding(
        padding: const EdgeInsets.all(16),
        child: Column(children: [
          LinearProgressIndicator(value: audio.store.seriesFraction(items)),
          Wrap(alignment: WrapAlignment.center, children: [
            TextButton(
                onPressed: () => d.enqueue(items),
                child: const Text('تحميل الكل')),
            if (d.pending > 0)
              TextButton(
                  onPressed: d.paused ? d.resume : d.pause,
                  child: Text(d.paused ? 'استئناف' : 'إيقاف')),
            TextButton(
                onPressed: () => d.remove(items.map((e) => e.id)),
                child: const Text('حذف المحمّل')),
            IconButton(
              icon: Icon(audio.store.isFavorite(key, series: true)
                  ? Icons.favorite
                  : Icons.favorite_border),
              onPressed: () => audio.store.toggleSeries(key, title),
            ),
          ]),
          if (d.error != null) Text(d.error!),
        ]),
      ),
    );
  }
}

class ItemCard extends StatelessWidget {
  const ItemCard(this.item, {super.key});
  final ContentItem item;

  @override
  Widget build(BuildContext context) => AppCard(
        onTap: () => item.watchUrl != null
            ? openLink(item.watchUrl!)
            : open(context, ArticleScreen(item)),
        child: Column(children: [
          if (item.videoId != null)
            Image.network(item.thumbnailUrl!,
                errorBuilder: (_, __, ___) => const SizedBox.shrink()),
          ListTile(title: Text(item.title)),
        ]),
      );
}

class ArticleScreen extends StatelessWidget {
  const ArticleScreen(this.item, {super.key});
  final ContentItem item;

  String get _text => (item.html ?? '')
      .replaceAll(RegExp(r'<br\s*/?>|</p>|</div>|</li>'), '\n')
      .replaceAll(RegExp(r'<[^>]*>'), '')
      .replaceAll('&nbsp;', ' ')
      .replaceAll('&quot;', '"')
      .replaceAll('&amp;', '&')
      .trim();

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppTopBar(title: item.title),
        body: ListView(padding: const EdgeInsets.all(20), children: [
          if (item.imageUrl != null)
            Image.network(item.imageUrl!,
                errorBuilder: (_, __, ___) => const SizedBox.shrink()),
          if (item.fileUrl != null)
            FilledButton(
                onPressed: () => openLink(item.fileUrl!),
                child: const Text('فتح الملف')),
          const SizedBox(height: 12),
          SelectableText(_text,
              style: const TextStyle(fontSize: 18, height: 1.9)),
        ]),
      );
}
