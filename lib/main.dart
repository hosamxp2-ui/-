import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';

import 'data/content_repository.dart';
import 'player/mini_player.dart';
import 'screens/browse.dart';
import 'screens/home.dart';
import 'services/audio_handler.dart';
import 'services/download_manager.dart';
import 'services/library_store.dart';
import 'theme/app_theme.dart';
import 'widgets/common.dart';

late final LessonAudioHandler audio;
final repo = ContentRepository();

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final store = await LibraryStore.open();
  audio = await LessonAudioHandler.start(store, await DownloadManager.open());
  runApp(MaterialApp(
    title: 'مكتبة العصيمي',
    debugShowCheckedModeBanner: false,
    theme: appTheme(),
    locale: const Locale('ar'),
    supportedLocales: const [Locale('ar')],
    localizationsDelegates: GlobalMaterialLocalizations.delegates,
    home: const Shell(),
  ));
}

class Shell extends StatefulWidget {
  const Shell({super.key});
  @override
  State<Shell> createState() => _ShellState();
}

class _ShellState extends State<Shell> {
  final _nav = GlobalKey<NavigatorState>();
  int _tab = 0;

  Widget _root(int i) => switch (i) {
        1 => const CategoriesScreen(tab: 'lessons'),
        2 => const CategoriesScreen(tab: 'sciencelectures'),
        3 => const BooksScreen(),
        4 => const SettingsScreen(),
        _ => const HomeScreen(),
      };

  void _select(int i) {
    setState(() => _tab = i);
    _nav.currentState!.pushAndRemoveUntil(
        MaterialPageRoute<void>(builder: (_) => _root(i)), (_) => false);
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        body: NavigatorPopHandler(
          onPop: () => _nav.currentState!.maybePop(),
          child: Navigator(
            key: _nav,
            onGenerateRoute: (_) =>
                MaterialPageRoute<void>(builder: (_) => const HomeScreen()),
          ),
        ),
        bottomNavigationBar: Column(mainAxisSize: MainAxisSize.min, children: [
          MiniPlayer(handler: audio),
          AppBottomNav(index: _tab, onTap: _select),
        ]),
      );
}
