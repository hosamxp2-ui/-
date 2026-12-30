import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:http/http.dart' as http;

import '../core/api_config.dart';
import '../models/content.dart';
import 'cache_store.dart';

class ContentException implements Exception {
  const ContentException(this.message);
  final String message;
  @override
  String toString() => message;
}

class Loaded<T> {
  const Loaded(this.data, {this.stale = false, this.lastPage = 1});
  final int lastPage;
  final List<T> data;
  /// true: نسخة قديمة عُرضت لتعذّر الاتصال.
  final bool stale;
}

class ContentRepository {
  ContentRepository({http.Client? client, CacheStore? cache})
      : _client = client ?? http.Client(),
        _cache = cache ?? CacheStore();

  final http.Client _client;
  final CacheStore _cache;

  Future<Loaded<Category>> categories(Section s, String tab,
          {bool refresh = false}) =>
      _load('${s.categoriesPath}/$tab/0/500', Category.fromJson,
          const Duration(days: 1), refresh);

  Future<Loaded<ContentItem>> items(Section s, String tab,
          {String seriesId = '0', int page = 1, bool refresh = false}) =>
      _load(
          '${s.itemsPath}/$tab/${Uri.encodeComponent(seriesId)}/'
          '${ApiConfig.pageSize}?page=$page',
          ContentItem.fromJson,
          const Duration(hours: 12),
          refresh);

  /// كل صفحات القسم أو السلسلة، مرتبةً بترتيب الموقع.
  /// تُستعمل لعدّ الدروس، وتحميل السلسلة، والبحث المحلي.
  Future<Loaded<ContentItem>> allItems(Section s, String tab,
      {String seriesId = '0', bool refresh = false}) async {
    final all = <ContentItem>[];
    var stale = false;
    var page = 1;
    var last = 1;
    do {
      final r = await items(s, tab,
          seriesId: seriesId, page: page, refresh: refresh);
      all.addAll(r.data);
      stale = stale || r.stale;
      last = r.lastPage;
      page++;
    } while (page <= last);
    all.sort((a, b) => a.sort.compareTo(b.sort));
    return Loaded(all, stale: stale);
  }

  Loaded<T> _parse<T>(String body, T Function(Map<String, dynamic>) fromJson,
      {bool stale = false}) {
    final json = jsonDecode(body);
    if (json is! Map || json['success'] == false || json['data'] is! List) {
      throw const FormatException('unexpected response');
    }
    final meta = json['meta'];
    final last = meta is Map ? meta['last_page'] : null;
    return Loaded(
      (json['data'] as List)
          .whereType<Map<String, dynamic>>()
          .map(fromJson)
          .toList(),
      stale: stale,
      lastPage: last is int ? last : 1,
    );
  }

  Future<Loaded<T>> _load<T>(String path,
      T Function(Map<String, dynamic>) fromJson, Duration ttl, bool refresh) async {
    final url = '${ApiConfig.base}/$path';
    final cached = await _cache.read(url);
    Loaded<T>? old;
    if (cached != null) {
      try {
        old = _parse(cached.body, fromJson);
        if (!refresh && DateTime.now().difference(cached.savedAt) < ttl) {
          return old;
        }
      } on FormatException {
        old = null;
      }
    }
    try {
      final res = await _client.get(Uri.parse(url), headers: {
        'Accept': 'application/json'
      }).timeout(const Duration(seconds: 20));
      if (res.statusCode != 200) {
        throw ContentException('تعذّر جلب المحتوى (${res.statusCode})');
      }
      final body = utf8.decode(res.bodyBytes);
      final data = _parse(body, fromJson);
      await _cache.write(url, body);
      return data;
    } catch (e) {
      if (old != null) {
        return Loaded(old.data, stale: true, lastPage: old.lastPage);
      }
      throw switch (e) {
        ContentException() => e,
        SocketException() || http.ClientException() =>
          const ContentException('لا يوجد اتصال بالإنترنت'),
        TimeoutException() => const ContentException('انتهت مهلة الاتصال'),
        FormatException() => const ContentException('استجابة غير متوقعة من الخادم'),
        _ => const ContentException('حدث خطأ غير متوقع'),
      };
    }
  }

  void dispose() => _client.close();
}
