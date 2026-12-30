import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/content.dart';
import 'library_store.dart';

/// طابور تنزيل متسلسل مع الإيقاف والاستئناف. يعمل ما دام التطبيق حياً.
class DownloadManager extends ChangeNotifier {
  DownloadManager._(this._dir, this._prefs);
  final Directory _dir;
  final SharedPreferences _prefs;
  final _client = http.Client();
  final _done = <String>{};
  final _queue = <ContentItem>[];

  bool _paused = false;
  bool _running = false;
  String? _activeId;
  String? _cancelId;
  double progress = 0;
  String? error;

  static Future<DownloadManager> open() async {
    final root = await getApplicationSupportDirectory();
    final dir =
        await Directory('${root.path}/downloads').create(recursive: true);
    final m = DownloadManager._(dir, await SharedPreferences.getInstance());
    await for (final f in dir.list()) {
      final name = f.uri.pathSegments.last;
      if (name.endsWith('.mp3')) m._done.add(name.substring(0, name.length - 4));
    }
    try {
      for (final j in jsonDecode(m._prefs.getString('dl_queue') ?? '[]')) {
        m._queue.add(ContentItem.fromJson(Map<String, dynamic>.from(j)));
      }
    } catch (_) {
      m._queue.clear();
    }
    m._paused = m._queue.isNotEmpty;
    return m;
  }

  bool get paused => _paused;
  String? get activeId => _activeId;
  int get pending => _queue.length;
  bool isDownloaded(String id) => _done.contains(id);
  bool isQueued(String id) => _queue.any((i) => i.id == id);
  File _file(String id) => File('${_dir.path}/$id.mp3');
  File _part(String id) => File('${_dir.path}/$id.part');
  String? localPath(String id) => isDownloaded(id) ? _file(id).path : null;

  /// درس واحد أو سلسلة كاملة.
  void enqueue(Iterable<ContentItem> items) {
    for (final i in items) {
      if (i.audioUrl == null || isDownloaded(i.id) || isQueued(i.id)) continue;
      if (_cancelId == i.id) _cancelId = null;
      _queue.add(i);
    }
    resume();
  }

  void pause() {
    _paused = true;
    notifyListeners();
  }

  void resume() {
    _paused = false;
    error = null;
    _save();
    notifyListeners();
    _pump();
  }

  Future<void> remove(Iterable<String> ids) async {
    for (final id in ids.toList()) {
      _queue.removeWhere((i) => i.id == id);
      _done.remove(id);
      if (_activeId == id) _cancelId = id;
      for (final f in [_file(id), if (_activeId != id) _part(id)]) {
        if (await f.exists()) await f.delete();
      }
    }
    _save();
    notifyListeners();
  }

  void _save() => _prefs.setString(
      'dl_queue', jsonEncode(_queue.map(itemToJson).toList()));

  Future<void> _pump() async {
    if (_running) return;
    _running = true;
    while (_queue.isNotEmpty && !_paused) {
      final item = _queue.first;
      _activeId = item.id;
      progress = 0;
      notifyListeners();
      try {
        if (await _fetch(item)) {
          _done.add(item.id);
          _queue.removeWhere((i) => i.id == item.id);
          _save();
        }
      } catch (_) {
        error = 'تعذّر التنزيل، تحقق من الاتصال ثم استأنف';
        _paused = true;
      }
      _activeId = null;
      _cancelId = null;
      notifyListeners();
    }
    _running = false;
  }

  /// يعيد false إذا أُوقف أو أُلغي.
  Future<bool> _fetch(ContentItem item) async {
    final part = _part(item.id);
    var have = await part.exists() ? await part.length() : 0;
    final req = http.Request('GET', Uri.parse(item.audioUrl!));
    if (have > 0) req.headers['Range'] = 'bytes=$have-';
    final res = await _client.send(req).timeout(const Duration(seconds: 30));
    if (res.statusCode == 416) await part.delete();
    if (res.statusCode != 200 && res.statusCode != 206) {
      throw HttpException('status ${res.statusCode}');
    }
    final append = res.statusCode == 206;
    if (!append) have = 0;
    final total =
        res.contentLength == null ? null : res.contentLength! + have;
    final sink = part.openWrite(mode: append ? FileMode.append : FileMode.write);
    var stopped = false;
    try {
      await for (final chunk
          in res.stream.timeout(const Duration(seconds: 30))) {
        if (_paused || _cancelId == item.id) {
          stopped = true;
          break;
        }
        sink.add(chunk);
        have += chunk.length;
        if (total != null && total > 0 && have / total - progress >= 0.01) {
          progress = have / total;
          notifyListeners();
        }
      }
    } finally {
      await sink.close();
    }
    if (_cancelId == item.id) {
      await part.delete();
      return false;
    }
    if (stopped) return false;
    if (total != null && have < total) throw const HttpException('incomplete');
    await part.rename(_file(item.id).path);
    return true;
  }
}
