import 'package:flutter/material.dart';

import '../data/cache_store.dart';
import '../main.dart';
import '../models/content.dart';
import '../widgets/common.dart';
import '../widgets/lesson_tile.dart';
import 'browse.dart';

Widget _tabCard(BuildContext context, Section s, String tab) => SeriesCard(
      title: contentTabs[s]![tab]!,
      onTap: () => open(
          context,
          s == Section.articles
              ? ItemsScreen(section: s, tab: tab, title: contentTabs[s]![tab]!)
              : CategoriesScreen(section: s, tab: tab)),
    );

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppTopBar(
            title: 'مكتبة العصيمي',
            onSearch: () => open(context, const SearchScreen())),
        body: ListenableBuilder(
          listenable: audio.store,
          builder: (context, _) {
            final last = audio.store.continueListening;
            return ListView(children: [
              if (last != null) ...[
                const SectionHeader('متابعة الاستماع'),
                LessonTile(handler: audio, lessons: [last], index: 0),
              ],
              SeriesCard(
                  title: 'المفضلة',
                  onTap: () => open(context, const FavoritesScreen())),
              for (final section in const {
                Section.sounds: 'الصوتيات',
                Section.videos: 'المرئيات',
                Section.articles: 'المقروءات',
              }.entries) ...[
                const StarDivider(),
                SectionHeader(section.value),
                for (final tab in contentTabs[section.key]!.keys)
                  _tabCard(context, section.key, tab),
              ],
            ]);
          },
        ),
      );
}

class BooksScreen extends StatelessWidget {
  const BooksScreen({super.key});

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: const AppTopBar(title: 'الكتب'),
        body: ListView(children: [
          _tabCard(context, Section.articles, 'scientificpublications'),
          _tabCard(context, Section.articles, 'ammunitions'),
        ]),
      );
}

class FavoritesScreen extends StatelessWidget {
  const FavoritesScreen({super.key});

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: const AppTopBar(title: 'المفضلة'),
        body: ListenableBuilder(
          listenable: audio.store,
          builder: (context, _) {
            final lessons = audio.store.favoriteLessons;
            return ListView(children: [
              for (final s in audio.store.favoriteSeries.entries)
                SeriesCard(
                    title: s.value,
                    onTap: () {
                      final p = s.key.split('|');
                      open(
                          context,
                          ItemsScreen(
                              section: Section.sounds,
                              tab: p.first,
                              seriesId: p.last,
                              title: s.value));
                    }),
              for (var i = 0; i < lessons.length; i++)
                LessonTile(handler: audio, lessons: lessons, index: i),
            ]);
          },
        ),
      );
}

String _plain(String s) => s
    .replaceAll(RegExp('[\u064B-\u065F\u0670\u0640]'), '')
    .replaceAll(RegExp('[أإآ]'), 'ا')
    .replaceAll('ة', 'ه')
    .replaceAll('ى', 'ي');

class SearchScreen extends StatefulWidget {
  const SearchScreen({super.key});
  @override
  State<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends State<SearchScreen> {
  List<ContentItem> _results = const [];
  String? _status = 'اكتب ثم اضغط بحث';
  bool _busy = false;

  Future<void> _search(String query) async {
    final q = _plain(query.trim());
    if (q.isEmpty || _busy) return;
    setState(() {
      _busy = true;
      _results = const [];
    });
    var failed = false;
    final found = <ContentItem>[];
    for (final tab in contentTabs[Section.sounds]!.keys) {
      try {
        final r = await repo.allItems(Section.sounds, tab);
        found.addAll(r.data.where((i) =>
            i.audioUrl != null &&
            _plain('${i.title} ${i.seriesTitle ?? ''}').contains(q)));
      } catch (_) {
        failed = true;
      }
    }
    if (!mounted) return;
    setState(() {
      _busy = false;
      _results = found;
      _status = failed
          ? 'تعذّر البحث في بعض الأقسام'
          : (found.isEmpty ? 'لا توجد نتائج' : null);
    });
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(
          title: TextField(
            autofocus: true,
            textInputAction: TextInputAction.search,
            decoration: const InputDecoration(hintText: 'ابحث في الدروس'),
            onSubmitted: _search,
          ),
        ),
        body: _busy
            ? const StatusView()
            : Column(children: [
                if (_status != null)
                  Padding(
                      padding: const EdgeInsets.all(16), child: Text(_status!)),
                Expanded(
                  child: ListView.builder(
                    itemCount: _results.length,
                    itemBuilder: (_, i) => LessonTile(
                        handler: audio, lessons: _results, index: i),
                  ),
                ),
              ]),
      );
}

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final d = audio.downloads;
    return Scaffold(
      appBar: const AppTopBar(title: 'الإعدادات'),
      body: ListenableBuilder(
        listenable: d,
        builder: (context, _) => ListView(children: [
          ListTile(
            title: const Text('طابور التحميل'),
            subtitle: Text(d.error ?? 'الدروس المنتظرة: ${d.pending}'),
            trailing: d.pending == 0
                ? null
                : TextButton(
                    onPressed: d.paused ? d.resume : d.pause,
                    child: Text(d.paused ? 'استئناف' : 'إيقاف')),
          ),
          ListTile(
            title: const Text('مسح الكاش'),
            onTap: () async {
              final messenger = ScaffoldMessenger.of(context);
              await CacheStore().clear();
              messenger.showSnackBar(
                  const SnackBar(content: Text('مُسح الكاش')));
            },
          ),
        ]),
      ),
    );
  }
}
