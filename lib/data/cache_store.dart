import 'dart:convert';
import 'dart:io';

import 'package:path_provider/path_provider.dart';

class CacheEntry {
  const CacheEntry(this.body, this.savedAt);
  final String body;
  final DateTime savedAt;
}

class CacheStore {
  Future<File> _file(String key) async {
    final root = await getApplicationSupportDirectory();
    final dir = await Directory('${root.path}/api_cache').create(recursive: true);
    return File('${dir.path}/${base64Url.encode(utf8.encode(key))}.json');
  }

  Future<CacheEntry?> read(String key) async {
    try {
      final f = await _file(key);
      if (!await f.exists()) return null;
      return CacheEntry(await f.readAsString(), await f.lastModified());
    } on FileSystemException {
      return null;
    }
  }

  Future<void> write(String key, String body) async {
    try {
      final f = await _file(key);
      final tmp = File('${f.path}.tmp');
      await tmp.writeAsString(body, flush: true);
      await tmp.rename(f.path);
    } on FileSystemException {
      // الكاش تحسين اختياري؛ فشل الكتابة لا يمنع عرض البيانات.
    }
  }

  Future<void> clear() async {
    final root = await getApplicationSupportDirectory();
    final dir = Directory('${root.path}/api_cache');
    if (await dir.exists()) await dir.delete(recursive: true);
  }
}
