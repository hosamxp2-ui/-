# شجرة المشروع
lib/
  core/api_config.dart                 (الدفعة 1)
  models/content.dart                  (الدفعة 1)
  data/cache_store.dart                (الدفعة 1)
  data/content_repository.dart         (الدفعة 1)
  services/  audio, downloads, progress, favorites, sleep_timer   (الدفعة 2)
  theme/  widgets/  player/            (الدفعة 3)
  screens/  main.dart                  (الدفعة 4)
.github/workflows/build.yml            (الدفعة 4)

# مصدر البيانات: https://apis.j-eman.net
قيود يجب أن تراعيها الدفعات التالية:
- لا توجد مدة للدرس في الـ API؛ تُقرأ من ملف الصوت.
- publish_date لا يُعرض ولا يُرتَّب به؛ الترتيب بحقل sort.
- globalsearch للمقالات فقط؛ البحث في الصوتيات محلي.
- لا يوجد مسار للمناشط القادمة.
- الأغلفة متفاوتة النسب؛ لا تُقصّ على نسبة واحدة.

# للدفعة 4 (إعداد أندرويد)
- أذونات INTERNET و WAKE_LOCK و FOREGROUND_SERVICE و FOREGROUND_SERVICE_MEDIA_PLAYBACK.
- خدمة audio_service ومستقبل أزرار الوسائط في AndroidManifest.
- MainActivity ترث AudioServiceActivity.
- ملف البناء يُنشأ يدوياً (فك الضغط لا ينسخ .github)، ويُشغّل بـ workflow_dispatch.
