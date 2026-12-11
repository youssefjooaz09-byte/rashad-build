import 'package:flutter/material.dart';

import '../../core/app_state.dart';
import '../../core/format.dart';
import '../../theme/maab_theme.dart';
import '../../theme/maab_widgets.dart';

class AchievementsScreen extends StatelessWidget {
  const AchievementsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    final theme = Theme.of(context);
    final p = MaabTheme.paletteOf(context);
    final dhikrTotal = state.dhikrProgress.values.fold<int>(0, (a, b) => a + b);
    final favCount = state.favourites('hadith').length + state.favoriteSurahs.length;
    final items = <({IconData icon, String title, String subtitle, bool done, double progress})>[
      (icon: Icons.local_fire_department_rounded, title: 'المداومة', subtitle: state.streak == 0 ? 'لم تبدأ سلسلة القراءة بعد' : '${ar(state.streak)} يوم متتابع من القراءة', done: state.streak >= 3, progress: (state.streak / 7).clamp(0.0, 1.0)),
      (icon: Icons.menu_book_rounded, title: 'أول ورد', subtitle: 'ابدأ القراءة مرة واحدة', done: state.lastSurah != null, progress: state.lastSurah != null ? 1.0 : 0.0),
      (icon: Icons.fingerprint_rounded, title: 'الذاكر', subtitle: state.tasbihCount == 0 ? 'لم تسبّح بعد' : '${ar(state.tasbihCount)} تسبيحة', done: state.tasbihCount >= 100, progress: (state.tasbihCount / 100).clamp(0.0, 1.0)),
      (icon: Icons.volunteer_activism_rounded, title: 'أذكار اليوم', subtitle: dhikrTotal == 0 ? 'لم تُتم أذكار اليوم بعد' : '${ar(dhikrTotal)} ذكرًا', done: dhikrTotal >= 50, progress: (dhikrTotal / 50).clamp(0.0, 1.0)),
      (icon: Icons.quiz_rounded, title: 'المتفقه', subtitle: state.quizPlayed == 0 ? 'لم تُجرِ اختبارًا بعد' : 'أفضل نتيجة ${ar(state.quizBest)}، من ${ar(state.quizPlayed)} محاولة', done: state.quizBest >= 7, progress: (state.quizBest / 10).clamp(0.0, 1.0)),
      (icon: Icons.bookmark_rounded, title: 'المفضلة', subtitle: favCount == 0 ? 'لا شيء محفوظ بعد' : '${ar(favCount)} عنصرًا محفوظًا', done: favCount > 0, progress: favCount > 0 ? 1.0 : 0.0),
    ];
    final unlocked = items.where((e) => e.done).length;

    return Scaffold(
      appBar: MaabGreenAppBar(title: 'الإنجازات'),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 10, 20, 28),
        children: [
          MaabCard(
            hero: true,
            padding: const EdgeInsets.all(18),
            child: Column(
              children: [
                Text(
                  '${ar(unlocked)} من ${ar(items.length)}',
                  // ذهبي فاتح ثابت لأن بطاقة الهيرو خضراء غامقة في الوضعين.
                  style: theme.textTheme.displaySmall?.copyWith(
                      fontSize: 28, color: MaabColors.gold400),
                ),
                const SizedBox(height: 4),
                Text('إنجازات مفتوحة', style: theme.textTheme.bodySmall?.copyWith(color: p.onGreen.withValues(alpha: 0.85))),
              ],
            ),
          ),
          const SizedBox(height: 16),
          ...items.map((e) => MaabCard(
                margin: const EdgeInsets.only(bottom: 10),
                padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
                child: Row(
                  children: [
                    MaabDisc(e.icon),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(e.title, style: theme.textTheme.titleSmall?.copyWith(fontSize: 15)),
                          const SizedBox(height: 2),
                          Text(e.subtitle, style: theme.textTheme.labelSmall),
                          const SizedBox(height: 6),
                          LinearProgressIndicator(value: e.progress),
                        ],
                      ),
                    ),
                    const SizedBox(width: 10),
                    Icon(e.done ? Icons.verified_rounded : Icons.lock_outline_rounded,
                        color: e.done ? p.goldInk : p.muted, size: 20),
                  ],
                ),
              )),
          const SizedBox(height: 8),
          Text('الإنجازات تُحسب من نشاطك على الجهاز فقط: القراءة، الأذكار، المسبحة، الاختبارات والمفضلة.',
              style: theme.textTheme.labelSmall),
        ],
      ),
    );
  }
}

