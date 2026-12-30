import '../core/api_config.dart';

enum Section {
  sounds('pgsounds', 'pgsoundcategories'),
  videos('pgclips', 'pgclipcategories'),
  articles('pgarticles', 'pgarticlecategories');

  const Section(this.itemsPath, this.categoriesPath);
  final String itemsPath;
  final String categoriesPath;
}

const contentTabs = <Section, Map<String, String>>{
  Section.sounds: {
    'lessons': 'الدروس',
    'sciencelectures': 'المحاضرات العلمية',
    'lectures': 'الخطب المنبرية',
    'words': 'الكلمات والمواعظ',
    'scientificmeetings': 'اللقاءات العلمية',
    'programsquestions': 'سؤالات البرامج',
    'simplifyscience': 'تقريب العلم',
    'occasionsdoctrine': 'فقه المناسبات',
  },
  Section.videos: {
    'visuallessons': 'دروس مرئية',
    'lessonsbenefits': 'فوائد الدروس',
    'translatedclips': 'مقاطع مترجمة',
    'lectures': 'الخطب المنبرية',
  },
  Section.articles: {
    'scientificpublications': 'الإصدارات العلمية',
    'ammunitions': 'تمكين مهمات العلم',
    'benefits': 'مدونة الفوائد',
    'news': 'أخبار البرامج',
    'pens': 'أقلام العصيمي',
    'streams': 'البث المباشر',
  },
};

String? _pick(Map<String, dynamic> j, List<String> keys) {
  for (final k in keys) {
    final v = j[k];
    if (v is String && v.trim().isNotEmpty) return v.trim();
    if (v is num) return '$v';
  }
  return null;
}

/// يحوّل مسار file_url أو sound_url أو image_url إلى رابط كامل مُرمّز.
String? mediaUrl(String? raw) {
  if (raw == null) return null;
  if (raw.startsWith('http://') || raw.startsWith('https://')) {
    final u = Uri.tryParse(raw.replaceAll(' ', '%20'));
    if (u == null) return null;
    if (u.scheme == 'https') return u.toString();
    return u.host.endsWith('j-eman.net')
        ? u.replace(scheme: 'https').toString()
        : null;
  }
  final parts = raw.split('/').where((p) => p.isNotEmpty).toList();
  if (parts.isNotEmpty && parts.first == 'storage') parts.removeAt(0);
  if (parts.isEmpty) return null;
  return Uri(
    scheme: 'https',
    host: ApiConfig.host,
    pathSegments: ['storage', ...parts],
  ).toString();
}

String? youtubeId(String? code) =>
    code != null && RegExp(r'^[A-Za-z0-9_-]{11}$').hasMatch(code) ? code : null;

class Category {
  const Category({
    required this.id,
    required this.title,
    this.imageUrl,
    this.sort = 0,
    this.children = const [],
  });

  final String id;
  final String title;
  final String? imageUrl;
  final int sort;
  final List<Category> children;

  factory Category.fromJson(Map<String, dynamic> j) => Category(
        id: _pick(j, ['id']) ?? '',
        title: _pick(j, ['title']) ?? '',
        imageUrl: mediaUrl(_pick(j, ['image_url'])),
        sort: int.tryParse(_pick(j, ['sort']) ?? '') ?? 0,
        children: (j['children'] is List ? j['children'] as List : const [])
            .whereType<Map<String, dynamic>>()
            .map(Category.fromJson)
            .toList(),
      );
}

/// لا تعرض الواجهة مدةً ولا تاريخاً: المدة غير موجودة،
/// و publish_date تاريخ استيراد لا تاريخ نشر.
class ContentItem {
  const ContentItem({
    required this.id,
    required this.title,
    this.sort = 0,
    this.seriesId,
    this.seriesTitle,
    this.html,
    this.audioUrl,
    this.fileUrl,
    this.imageUrl,
    this.videoId,
  });

  final String id, title;
  final int sort;
  final String? seriesId, seriesTitle, html, audioUrl, fileUrl, imageUrl, videoId;

  String? get thumbnailUrl =>
      imageUrl ??
      (videoId == null ? null : 'https://i.ytimg.com/vi/$videoId/mqdefault.jpg');

  String? get watchUrl =>
      videoId == null ? null : 'https://www.youtube.com/watch?v=$videoId';

  factory ContentItem.fromJson(Map<String, dynamic> j) {
    final file = mediaUrl(_pick(j, ['file_url', 'sound_url']));
    final isAudio = file != null && file.toLowerCase().endsWith('.mp3');
    return ContentItem(
      id: _pick(j, ['id']) ?? '',
      title: _pick(j, ['title']) ?? '',
      sort: int.tryParse(_pick(j, ['sort']) ?? '') ?? 0,
      seriesId: _pick(j, ['pgsoundcategories_id', 'pgarticlecategories_id']),
      seriesTitle:
          _pick(j, ['pgsoundcategories_title', 'pgarticlecategories_title']),
      html: _pick(j, ['content']),
      audioUrl: isAudio ? file : null,
      fileUrl: isAudio ? null : file,
      imageUrl: mediaUrl(_pick(j, ['image_url'])),
      videoId: youtubeId(_pick(j, ['clip_code'])),
    );
  }
}
