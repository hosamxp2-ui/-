import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/content.dart';

/// نفس مفاتيح الـ API كي يُعيد ContentItem.fromJson بناء العنصر.
Map<String, dynamic> itemToJson(ContentItem i) => {
      'id': i.id,
      'title': i.title,
      'sort': i.sort,
      'pgsoundcategories_id': i.seriesId,
      'pgsoundcategories_title': i.seriesTitle,
      'file_url': i.audioUrl ?? i.fileUrl,
      'image_url': i.imageUrl,
    };

/// التقدم والمفضلة وسرعة التشغيل، محفوظة محلياً.
class LibraryStore extends ChangeNotifier {
  LibraryStore._(this._prefs);
  final SharedPreferences _prefs;

  late final Map<String, dynamic> _progress = _read('progress');
  late final Map<String, dynamic> _favLessons = _read('fav_lessons');
  late final Map<String, dynamic> _favSeries = _read('fav_series');

  static Future<LibraryStore> open() async =>
      LibraryStore._(await SharedPreferences.getInstance());

  Map<String, dynamic> _read(String key) {
    try {
      return Map<String, dynamic>.from(
          jsonDecode(_prefs.getString(key) ?? '{}') as Map);
    } catch (_) {
      return {};
    }
  }

  Future<void> _write(String key, Object value) =>
      _prefs.setString(key, jsonEncode(value));

  double get speed => _prefs.getDouble('speed') ?? 1.0;
  Future<void> setSpeed(double v) => _prefs.setDouble('speed', v);

  Future<void> saveProgress(ContentItem item, Duration position,
      Duration duration, {bool completed = false}) async {
    _progress[item.id] = {
      'pos': position.inMilliseconds,
      'dur': duration.inMilliseconds,
      'done': completed || isDone(item.id),
      'ended': completed,
      'at': DateTime.now().millisecondsSinceEpoch,
      'item': itemToJson(item),
    };
    notifyListeners();
    await _write('progress', _progress);
  }

  bool isDone(String id) => _progress[id]?['done'] == true;

  Duration resumePosition(String id) {
    final p = _progress[id];
    if (p == null || p['ended'] == true) return Duration.zero;
    return Duration(milliseconds: p['pos'] as int);
  }

  double lessonFraction(String id) {
    final p = _progress[id];
    if (p == null) return 0;
    if (p['done'] == true) return 1;
    final dur = p['dur'] as int;
    return dur > 0 ? ((p['pos'] as int) / dur).clamp(0.0, 1.0) : 0;
  }

  double seriesFraction(List<ContentItem> lessons) => lessons.isEmpty
      ? 0
      : lessons.where((l) => isDone(l.id)).length / lessons.length;

  /// آخر درس لم يكتمل، لزر «متابعة الاستماع».
  ContentItem? get continueListening {
    final open = _progress.values.where((p) => p['ended'] != true).toList()
      ..sort((a, b) => (b['at'] as int).compareTo(a['at'] as int));
    return open.isEmpty
        ? null
        : ContentItem.fromJson(Map<String, dynamic>.from(open.first['item']));
  }

  bool isFavorite(String id, {bool series = false}) =>
      (series ? _favSeries : _favLessons).containsKey(id);

  List<ContentItem> get favoriteLessons => _favLessons.values
      .map((v) => ContentItem.fromJson(Map<String, dynamic>.from(v)))
      .toList();

  /// المعرّف ← العنوان.
  Map<String, String> get favoriteSeries => _favSeries.cast<String, String>();

  Future<void> toggleLesson(ContentItem item) async {
    if (_favLessons.remove(item.id) == null) {
      _favLessons[item.id] = itemToJson(item);
    }
    notifyListeners();
    await _write('fav_lessons', _favLessons);
  }

  Future<void> toggleSeries(String id, String title) async {
    if (_favSeries.remove(id) == null) _favSeries[id] = title;
    notifyListeners();
    await _write('fav_series', _favSeries);
  }
}
