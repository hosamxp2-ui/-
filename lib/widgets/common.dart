import 'package:flutter/material.dart';

import '../theme/app_theme.dart';

class AppTopBar extends StatelessWidget implements PreferredSizeWidget {
  const AppTopBar({super.key, required this.title, this.onSearch});
  final String title;
  final VoidCallback? onSearch;

  @override
  Size get preferredSize => const Size.fromHeight(kToolbarHeight);

  @override
  Widget build(BuildContext context) => AppBar(
        title: Text(title),
        actions: [
          if (onSearch != null)
            IconButton(
                tooltip: 'بحث',
                icon: const Icon(Icons.search),
                onPressed: onSearch),
        ],
      );
}

class AppBottomNav extends StatelessWidget {
  const AppBottomNav({super.key, required this.index, required this.onTap});
  final int index;
  final ValueChanged<int> onTap;

  @override
  Widget build(BuildContext context) => NavigationBar(
        selectedIndex: index,
        onDestinationSelected: onTap,
        destinations: const [
          NavigationDestination(icon: Icon(Icons.menu), label: 'القائمة'),
          NavigationDestination(icon: Icon(Icons.layers_outlined), label: 'السلاسل'),
          NavigationDestination(icon: Icon(Icons.school_outlined), label: 'الدورات'),
          NavigationDestination(icon: Icon(Icons.menu_book_outlined), label: 'الكتب'),
          NavigationDestination(icon: Icon(Icons.settings_outlined), label: 'الإعدادات'),
        ],
      );
}

class AppCard extends StatelessWidget {
  const AppCard({super.key, required this.child, this.onTap, this.color});
  final Widget child;
  final VoidCallback? onTap;
  final Color? color;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
        child: Material(
          color: color ?? AppColors.card,
          borderRadius: BorderRadius.circular(22),
          elevation: 1.5,
          shadowColor: Colors.black26,
          clipBehavior: Clip.antiAlias,
          child: InkWell(onTap: onTap, child: child),
        ),
      );
}

class SectionHeader extends StatelessWidget {
  const SectionHeader(this.title, {super.key, this.onAll});
  final String title;
  final VoidCallback? onAll;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.symmetric(horizontal: 20),
        child: Row(children: [
          Expanded(
              child: Text(title,
                  style: const TextStyle(
                      fontSize: 20, fontWeight: FontWeight.bold))),
          if (onAll != null)
            TextButton(onPressed: onAll, child: const Text('عرض الكل')),
        ]),
      );
}

class StarDivider extends StatelessWidget {
  const StarDivider({super.key});

  @override
  Widget build(BuildContext context) => const Padding(
        padding: EdgeInsets.symmetric(horizontal: 40, vertical: 14),
        child: Row(children: [
          Expanded(child: Divider()),
          Padding(
              padding: EdgeInsets.symmetric(horizontal: 12),
              child: Text('۞',
                  style: TextStyle(color: AppColors.gold, fontSize: 20))),
          Expanded(child: Divider()),
        ]),
      );
}

/// نقش هندسي خفيف من نجوم ثمانية.
class StarPattern extends CustomPainter {
  const StarPattern();

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..color = AppColors.gold.withAlpha(55);
    const step = 44.0, r = 15.0;
    for (var x = 0.0; x < size.width + step; x += step) {
      for (var y = 0.0; y < size.height + step; y += step) {
        final square = Rect.fromCircle(center: Offset.zero, radius: r);
        canvas
          ..save()
          ..translate(x, y)
          ..drawRect(square, paint)
          ..rotate(0.7854)
          ..drawRect(square, paint)
          ..restore();
      }
    }
  }

  @override
  bool shouldRepaint(StarPattern oldDelegate) => false;
}

class SeriesCard extends StatelessWidget {
  const SeriesCard(
      {super.key,
      required this.title,
      this.subtitle,
      this.progress,
      required this.onTap});
  final String title;
  final String? subtitle;
  final double? progress;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => AppCard(
        color: AppColors.green,
        onTap: onTap,
        child: CustomPaint(
          painter: const StarPattern(),
          child: Padding(
            padding: const EdgeInsets.all(18),
            child: Row(children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(title,
                        style: const TextStyle(
                            color: Colors.white, fontSize: 19)),
                    if (subtitle != null)
                      Text(subtitle!,
                          style: const TextStyle(color: Colors.white70)),
                    if (progress != null) ...[
                      const SizedBox(height: 10),
                      LinearProgressIndicator(
                          value: progress,
                          color: AppColors.gold,
                          backgroundColor: Colors.white24),
                    ],
                  ],
                ),
              ),
              // chevron_right ينعكس تلقائياً في RTL.
              const Icon(Icons.chevron_right, color: Colors.white),
            ]),
          ),
        ),
      );
}

class StatusView extends StatelessWidget {
  const StatusView({super.key, this.message, this.onRetry});

  /// null يعني جارٍ التحميل.
  final String? message;
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) => Center(
        child: message == null
            ? const CircularProgressIndicator()
            : Column(mainAxisSize: MainAxisSize.min, children: [
                Text(message!, textAlign: TextAlign.center),
                if (onRetry != null)
                  TextButton(
                      onPressed: onRetry, child: const Text('إعادة المحاولة')),
              ]),
      );
}
