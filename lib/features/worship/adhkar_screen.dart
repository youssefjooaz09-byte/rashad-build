import 'package:flutter/material.dart';

import '../../core/app_state.dart';
import '../../core/format.dart';
import '../../data/adhkar_repo.dart';
import 'duas_screen.dart';
import 'prayer_screen.dart';
import 'qibla_screen.dart';
import 'tasbih_screen.dart';
import '../../theme/maab_theme.dart';
import '../../theme/maab_widgets.dart';
import '../../theme/maab_states.dart';

class AdhkarScreen extends StatefulWidget {
  const AdhkarScreen({super.key});

  @override
  State<AdhkarScreen> createState() => _AdhkarScreenState();
}

class _AdhkarScreenState extends State<AdhkarScreen> {
  String _query = '';

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final p = MaabTheme.paletteOf(context);
    final list = AdhkarRepo.i.search(_query);
    return Scaffold(
      appBar: MaabGreenAppBar(
        title: 'العبادة',
        subtitle: 'أذكار وأدعية ومواقيت في مكان واحد',
      ),
      body: Column(
        children: [
          // كروت العبادة الأساسية فوق قايمة الأذكار: المواقيت والمسبحة
          // والأدعية والقبلة في تاب واحد بدل ما يدور عليهم.
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 10),
            child: Row(
              children: [
                for (final (label, icon, open) in <(String, IconData, Widget Function())>[
                  ('المواقيت', Icons.schedule_rounded, () => const PrayerScreen()),
                  ('المسبحة', Icons.blur_on_rounded, () => const TasbihScreen()),
                  ('الأدعية', Icons.volunteer_activism_rounded, () => const DuasScreen()),
                  ('القبلة', Icons.explore_rounded, () => const QiblaScreen()),
                ]) ...[
                  Expanded(
                    child: MaabCard(
                      onTap: () => Navigator.of(context).push(
                        MaterialPageRoute<void>(builder: (_) => open()),
                      ),
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      child: Column(
                        children: [
                          Icon(icon, color: p.goldInk, size: 22),
                          const SizedBox(height: 6),
                          Text(label,
                              style: TextStyle(
                                fontFamily: MaabFonts.ui,
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                                color: p.text,
                              )),
                        ],
                      ),
                    ),
                  ),
                  if (label != 'القبلة') const SizedBox(width: 8),
                ],
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 10),
            child: TextField(
              onChanged: (v) => setState(() => _query = v),
              decoration: InputDecoration(
                hintText: 'ابحث في الأذكار',
                prefixIcon: const Icon(Icons.search_rounded),
                filled: true,
                fillColor: p.surface,
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: BorderSide.none),
              ),
            ),
          ),
          Expanded(
            child: list.isEmpty
                ? MaabStateView.empty(
                    title: _query.trim().isEmpty
                        ? 'مفيش أذكار محمّلة.'
                        : 'مفيش نتائج للبحث ده.',
                    message: _query.trim().isEmpty
                        ? null
                        : 'جرّب كلمة تانية زي «صباح» أو «نوم».',
                    icon: Symbols.search_off,
                  )
                : ListView.separated(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
              itemCount: list.length,
              separatorBuilder: (_, _) => const SizedBox(height: 8),
              itemBuilder: (context, i) {
                final c = list[i];
                return Material(
                  color: p.surface,
                  borderRadius: BorderRadius.circular(16),
                  child: ListTile(
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                    onTap: () => Navigator.of(context).push(
                      MaterialPageRoute(builder: (_) => DhikrCategoryScreen(category: c)),
                    ),
                    leading: Container(
                      width: 38,
                      height: 38,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: p.isDark
                            ? MaabColors.green700
                            : const Color(0xFFDDEDE4),
                      ),
                      child: Icon(_catIcon(c.title),
                          size: 20,
                          color: p.isDark ? MaabColors.gold400 : MaabColors.green600),
                    ),
                    title: Text(c.title, style: theme.textTheme.titleMedium),
                    trailing: Icon(Icons.chevron_right_rounded,
                        size: 18, color: p.goldInk),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

class DhikrCategoryScreen extends StatelessWidget {
  const DhikrCategoryScreen({super.key, required this.category, this.withCounter = true});
  final DhikrCategory category;
  final bool withCounter;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final p = MaabTheme.paletteOf(context);
    final state = AppScope.of(context);
    final done = List.generate(category.items.length, (i) => state.dhikrCount(category.id, i) >= category.items[i].count)
        .where((x) => x)
        .length;
    return Scaffold(
      appBar: AppBar(
        title: Text(category.title, style: const TextStyle(fontSize: 16)),
        actions: [
          if (withCounter)
            IconButton(
              tooltip: 'تصفير',
              onPressed: () => state.resetDhikrCategory(category.id),
              icon: const Icon(Icons.restart_alt_rounded),
            ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
        children: [
          if (withCounter)
            Padding(
              padding: const EdgeInsets.only(bottom: 14),
              child: MaabCard(
                padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
                child: Row(
                  children: [
                    MaabRing(
                      value: category.items.isEmpty
                          ? 0
                          : done / category.items.length,
                      size: 46,
                      strokeWidth: 4,
                      child: Text(
                        '${ar(done)}/${ar(category.items.length)}',
                        style: theme.textTheme.labelSmall?.copyWith(
                          fontSize: 10,
                          fontWeight: FontWeight.w700,
                          color: p.text,
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(category.title,
                              style: theme.textTheme.titleSmall
                                  ?.copyWith(fontWeight: FontWeight.w600)),
                          const SizedBox(height: 6),
                          MaabProgressBar(
                            value: category.items.isEmpty
                                ? 0
                                : done / category.items.length,
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          for (var i = 0; i < category.items.length; i++)
            DhikrCard(
              categoryId: category.id,
              index: i,
              item: category.items[i],
              withCounter: withCounter,
            ),
        ],
      ),
    );
  }
}

class DhikrCard extends StatelessWidget {
  const DhikrCard({
    super.key,
    required this.categoryId,
    required this.index,
    required this.item,
    this.withCounter = true,
  });

  final int categoryId;
  final int index;
  final DhikrItem item;
  final bool withCounter;

  @override
  Widget build(BuildContext context) {
    final p = MaabTheme.paletteOf(context);
    final state = AppScope.of(context);
    final count = withCounter ? state.dhikrCount(categoryId, index) : 0;
    final complete = withCounter && count >= item.count;

    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: InkWell(
        borderRadius: BorderRadius.circular(MaabRadius.card),
        onTap: withCounter ? () => state.bumpDhikr(categoryId, index, item.count) : null,
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.fromLTRB(16, 14, 16, 12),
          decoration: BoxDecoration(
            color: complete ? p.surfaceAlt : p.surface,
            borderRadius: BorderRadius.circular(MaabRadius.card),
            border: Border.all(
              color: complete
                  ? p.goldInk.withValues(alpha: 0.5)
                  : p.border,
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                item.text,
                style: TextStyle(fontFamily: 'Amiri', fontSize: 18 * state.adhkarScale, height: 2.0),
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  if (item.count > 1)
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
                      decoration: BoxDecoration(
                        color: p.goldInk.withValues(alpha: 0.14),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Text(
                        'التكرار: ${ar(item.count)}',
                        style: TextStyle(color: p.goldInk, fontSize: 11.5, fontWeight: FontWeight.w700),
                      ),
                    ),
                  const Spacer(),
                  if (withCounter)
                    complete
                        ? Row(
                            children: [
                              Icon(Icons.check_circle_rounded,
                                  size: 16, color: p.goldInk),
                              const SizedBox(width: 4),
                              Text('تم',
                                  style: TextStyle(
                                      color: p.goldInk, fontSize: 12)),
                            ],
                          )
                        : _CounterButton(
                            remaining: item.count - count,
                            onTap: () =>
                                state.bumpDhikr(categoryId, index, item.count),
                          ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}


/// زر العدّاد الدائري الذهبي: بيعرض الباقي من الذكر.
class _CounterButton extends StatelessWidget {
  const _CounterButton({required this.remaining, required this.onTap});

  final int remaining;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      customBorder: const CircleBorder(),
      onTap: onTap,
      child: Container(
        width: 44,
        height: 44,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          gradient: MaabGradients.buttonGold,
          boxShadow: MaabShadow.goldButton,
        ),
        child: Text(
          ar(remaining),
          style: const TextStyle(
            fontFamily: MaabFonts.ui,
            fontSize: 15,
            fontWeight: FontWeight.w700,
            color: MaabColors.green900,
          ),
        ),
      ),
    );
  }
}

/// أيقونة القسم حسب عنوانه — نفس لغة الأقسام (دايرة نعناعي وأيقونة خضرا).
IconData _catIcon(String title) {
  // الترتيب مهم: «أذكار الاستيقاظ من النوم» فيها كلمة «النوم»، فبتتفحص الأول
  // وإلا الصفّين بياخدوا نفس الأيقونة.
  if (title.contains('الاستيقاظ')) return Icons.wb_twilight_rounded;
  if (title.contains('الصباح') || title.contains('المساء')) {
    return Icons.wb_sunny_rounded;
  }
  if (title.contains('النوم')) return Icons.bedtime_rounded;
  // دخول/خروج الخلاء، وقبل/بعد الوضوء، ودخول/خروج المنزل: كل واحد أيقونة
  // مختلفة عشان الصفّين ما يبانوش نسخة من بعض.
  if (title.contains('الخلاء')) {
    return title.contains('الخروج') ? Icons.cleaning_services_rounded
        : Icons.water_drop_rounded;
  }
  if (title.contains('الوضوء')) {
    return title.contains('بعد') || title.contains('الفراغ')
        ? Icons.check_circle_outline_rounded
        : Icons.shower_rounded;
  }
  if (title.contains('المنزل')) {
    return title.contains('الخروج') ? Icons.directions_walk_rounded
        : Icons.home_rounded;
  }
  if (title.contains('المسجد')) return Icons.mosque_rounded;
  if (title.contains('السفر')) return Icons.flight_takeoff_rounded;
  if (title.contains('الطعام')) return Icons.restaurant_rounded;
  if (title.contains('اللباس')) return Icons.checkroom_rounded;
  if (title.contains('المطر') || title.contains('الريح')) {
    return Icons.cloud_rounded;
  }
  if (title.contains('القرآن') || title.contains('التلاوة')) {
    return Icons.menu_book_rounded;
  }
  if (title.contains('النبي') || title.contains('الصلاة على')) {
    return Icons.favorite_rounded;
  }
  return Icons.auto_awesome_rounded;
}
