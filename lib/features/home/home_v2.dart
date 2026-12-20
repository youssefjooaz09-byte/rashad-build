import 'dart:async';

import 'package:flutter/material.dart';
import 'package:material_symbols_icons/symbols.dart';

import '../../core/app_state.dart';
import '../../core/format.dart';
import '../../data/hijri.dart';
import '../../data/prayer_times.dart';
import '../../data/quran_repo.dart';
import '../../data/site_daily.dart';
import '../../theme/maab_theme.dart';
import '../content/search_screen.dart';
import '../library/library_screen.dart';
import '../more/all_sections_screen.dart';
import '../quiz/quiz_screen.dart';
import '../quran/quran_screen.dart';
import '../settings/reminders_screen.dart';
import '../worship/adhkar_screen.dart';
import '../worship/prayer_screen.dart';

/// الرئيسية بالهوية الجديدة (Midnight Blue × Silver) — مطابقة للصورة المرجعية:
/// هيرو بصورة المسجد والقمر، شعار «مآب» في النص، تحية، كارت التاريخ، كارت
/// الصلاة القادمة بالعدّاد، شبكة «مساحتك اليومية» بأربع بطاقات، وآية اليوم،
/// وشريط تنقل سفلي بخمس تابات.
///
/// كل الأرقام من بيانات التطبيق: المواقيت محسوبة من المدينة المختارة، والتاريخ
/// الهجري من [HijriDate]، والآية من محتوى التطبيق نفسه.
class HomeV2Screen extends StatefulWidget {
  const HomeV2Screen({super.key});

  @override
  State<HomeV2Screen> createState() => _HomeV2ScreenState();
}

class _HomeV2ScreenState extends State<HomeV2Screen> {
  Timer? _tick;

  @override
  void initState() {
    super.initState();
    _tick = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted) setState(() {});
    });
  }

  @override
  void dispose() {
    _tick?.cancel();
    super.dispose();
  }

  void _open(Widget screen) => Navigator.of(context)
      .push(MaterialPageRoute<void>(builder: (_) => screen));

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    final p = MaabTheme.paletteOf(context);
    final now = DateTime.now();
    final city = state.city;
    final next = PrayerTimes.nextFor(now, city);
    final hijri = HijriDate.fromGregorian(now);
    final ref = SiteDaily.i.ayahRef();
    final surah = QuranRepo.i.surah(ref.surah);
    final ayahText = surah.ayahs[ref.ayah - 1].text;

    return Scaffold(
      backgroundColor: p.bg,
      body: ListView(
        padding: EdgeInsets.zero,
        children: [
          _Hero(
            p: p,
            onSearch: () => _open(const SearchScreen()),
            onBell: () => _open(const RemindersScreen()),
          ),
          Transform.translate(
            offset: const Offset(0, -28),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _DateCard(p: p, gregorian: arabicDate(now), hijri: hijri.formatted),
                  const SizedBox(height: 12),
                  _NextPrayerCard(
                    p: p,
                    city: city,
                    name: next.name,
                    left: next.time.difference(now),
                    onTap: () => _open(const PrayerScreen()),
                  ),
                  const SizedBox(height: 18),
                  _SectionTitle(
                    p: p,
                    title: 'مساحتك اليومية',
                    action: 'عرض الكل',
                    onTap: () => _open(const AllSectionsScreen()),
                  ),
                  const SizedBox(height: 10),
                  _DailyGrid(
                    p: p,
                    onLibrary: () => _open(const BooksScreen()),
                    onQuran: () => _open(const QuranScreen()),
                    onQuiz: () => _open(const QuizScreen()),
                    onAdhkar: () => _open(const AdhkarScreen()),
                  ),
                  const SizedBox(height: 18),
                  _AyahCard(
                    p: p,
                    text: ayahText,
                    source: '(${ar(ref.ayah)}: ${surah.name})',
                    onTap: () => _open(const QuranScreen()),
                  ),
                  const SizedBox(height: 18),
                ],
              ),
            ),
          ),
        ],
      ),
      bottomNavigationBar: _NavBar(
        p: p,
        onHome: () {},
        onQuran: () => _open(const QuranScreen()),
        onLibrary: () => _open(const BooksScreen()),
        onLearn: () => _open(const AllSectionsScreen()),
        onMore: () => _open(const AllSectionsScreen()),
      ),
    );
  }
}

// ------------------------------------------------------------------ الهيرو
class _Hero extends StatelessWidget {
  const _Hero({required this.p, required this.onSearch, required this.onBell});

  final MaabPalette p;
  final VoidCallback onSearch;
  final VoidCallback onBell;

  @override
  Widget build(BuildContext context) {
    final top = MediaQuery.of(context).padding.top;
    return SizedBox(
      height: 430,
      child: Stack(
        fit: StackFit.expand,
        children: [
          // الصورة بتتحوّل لدرجات الكحلي (Midnight) قبل أي تدرّج فوقها
          ColorFiltered(
            colorFilter: ColorFilter.mode(MaabColors.green700, BlendMode.color),
            child: Image.asset('assets/img/hero_v2.jpg', fit: BoxFit.cover),
          ),
          // ليلة: تحويل الصورة لدرجات الكحلي (Midnight) مع الحفاظ على تفاصيل المسجد
          ColoredBox(color: MaabColors.green900.withValues(alpha: 0.62)),
          DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  MaabColors.green900.withValues(alpha: 0.55),
                  MaabColors.green900.withValues(alpha: 0.35),
                  MaabColors.green900.withValues(alpha: 0.75),
                  p.bg,
                ],
                stops: const [0, 0.4, 0.78, 1],
              ),
            ),
          ),
          Positioned(
            top: 62,
            left: 26,
            child: IgnorePointer(
              child: Opacity(
                opacity: 0.9,
                child: Image.asset(
                  'assets/img/site_crescent.png',
                  width: 78,
                  height: 78,
                  color: MaabColors.gold500,
                ),
              ),
            ),
          ),
          Padding(
            padding: EdgeInsets.only(top: top + 6, left: 16, right: 16),
            child: Column(
              children: [
                Row(
                  children: [
                    _RoundIcon(
                      icon: Symbols.search,
                      onTap: onSearch,
                      label: 'بحث',
                    ),
                    const Spacer(),
                    _RoundIcon(
                      icon: Symbols.notifications,
                      onTap: onBell,
                      label: 'التنبيهات',
                    ),
                  ],
                ),
                const SizedBox(height: 18),
                Text(
                  'مآب',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontFamily: MaabFonts.brand,
                    fontSize: 40,
                    height: 1.1,
                    color: MaabColors.onGreen,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  "MA'AB",
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontFamily: MaabFonts.heading,
                    fontSize: 11,
                    letterSpacing: 4,
                    color: MaabColors.gold500,
                  ),
                ),
                const Spacer(),
                Text(
                  'مرحبًا بك في مآب',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontFamily: MaabFonts.heading,
                    fontSize: 22,
                    fontWeight: FontWeight.w700,
                    color: MaabColors.onGreen,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  'مساحتك اليومية للطمأنينة',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontFamily: MaabFonts.ui,
                    fontSize: 13,
                    color: MaabColors.gold400,
                  ),
                ),
                const SizedBox(height: 26),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _RoundIcon extends StatelessWidget {
  const _RoundIcon({required this.icon, required this.onTap, required this.label});

  final IconData icon;
  final VoidCallback onTap;
  final String label;

  @override
  Widget build(BuildContext context) => Semantics(
        label: label,
        button: true,
        child: InkResponse(
          onTap: onTap,
          radius: 24,
          child: Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: MaabColors.green900.withValues(alpha: 0.35),
              shape: BoxShape.circle,
              border: Border.all(
                color: MaabColors.gold500.withValues(alpha: 0.35),
              ),
            ),
            child: Icon(icon, size: 20, color: MaabColors.onGreen),
          ),
        ),
      );
}

// ------------------------------------------------------------- كارت التاريخ
class _DateCard extends StatelessWidget {
  const _DateCard({required this.p, required this.gregorian, required this.hijri});

  final MaabPalette p;
  final String gregorian;
  final String hijri;

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        decoration: BoxDecoration(
          color: p.surface,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: p.border),
        ),
        child: Row(
          children: [
            Icon(Symbols.calendar_month, size: 22, color: MaabColors.copper),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    gregorian,
                    style: TextStyle(
                      fontFamily: MaabFonts.ui,
                      fontSize: 13.5,
                      fontWeight: FontWeight.w600,
                      color: p.text,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    hijri,
                    style: TextStyle(
                      fontFamily: MaabFonts.ui,
                      fontSize: 12,
                      color: p.muted,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      );
}

// -------------------------------------------------------- كارت الصلاة القادمة
class _NextPrayerCard extends StatelessWidget {
  const _NextPrayerCard({
    required this.p,
    required this.city,
    required this.name,
    required this.left,
    required this.onTap,
  });

  final MaabPalette p;
  final City city;
  final String name;
  final Duration left;
  final VoidCallback onTap;

  String get _countdown {
    final s = left.isNegative ? 0 : left.inSeconds;
    final h = (s ~/ 3600).toString().padLeft(2, '0');
    final m = ((s % 3600) ~/ 60).toString().padLeft(2, '0');
    final sec = (s % 60).toString().padLeft(2, '0');
    return '$h:$m:$sec';
  }

  @override
  Widget build(BuildContext context) => ClipRRect(
        borderRadius: BorderRadius.circular(18),
        child: Stack(
          children: [
            Positioned.fill(
              child: ColorFiltered(
                colorFilter:
                    ColorFilter.mode(MaabColors.green700, BlendMode.color),
                child: Image.asset('assets/img/hero_v2.jpg', fit: BoxFit.cover),
              ),
            ),
            Positioned.fill(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.centerRight,
                    end: Alignment.centerLeft,
                    colors: [
                      MaabColors.green900.withValues(alpha: 0.92),
                      MaabColors.green700.withValues(alpha: 0.55),
                    ],
                  ),
                ),
              ),
            ),
            Material(
              color: Colors.transparent,
              child: InkWell(
                onTap: onTap,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(16, 16, 16, 16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'الصلاة القادمة · ${city.name}',
                        style: TextStyle(
                          fontFamily: MaabFonts.ui,
                          fontSize: 12,
                          color: MaabColors.gold400,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        name,
                        style: TextStyle(
                          fontFamily: MaabFonts.heading,
                          fontSize: 30,
                          fontWeight: FontWeight.w700,
                          color: MaabColors.onGreen,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'بعد $_countdown',
                        textDirection: TextDirection.ltr,
                        style: TextStyle(
                          fontFamily: MaabFonts.heading,
                          fontSize: 16,
                          fontWeight: FontWeight.w600,
                          letterSpacing: 1,
                          color: MaabColors.gold500,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      );
}

// -------------------------------------------------------------- عنوان قسم
class _SectionTitle extends StatelessWidget {
  const _SectionTitle({
    required this.p,
    required this.title,
    required this.action,
    required this.onTap,
  });

  final MaabPalette p;
  final String title;
  final String action;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Row(
        children: [
          Text(
            title,
            style: TextStyle(
              fontFamily: MaabFonts.heading,
              fontSize: 17,
              fontWeight: FontWeight.w700,
              color: p.text,
            ),
          ),
          const Spacer(),
          InkWell(
            onTap: onTap,
            child: Row(
              children: [
                Text(
                  action,
                  style: TextStyle(
                    fontFamily: MaabFonts.ui,
                    fontSize: 12.5,
                    color: MaabColors.copper,
                  ),
                ),
                const SizedBox(width: 4),
                Icon(Symbols.arrow_back, size: 16, color: MaabColors.copper),
              ],
            ),
          ),
        ],
      );
}

// ------------------------------------------------------- شبكة المساحة اليومية
class _DailyGrid extends StatelessWidget {
  const _DailyGrid({
    required this.p,
    required this.onLibrary,
    required this.onQuran,
    required this.onQuiz,
    required this.onAdhkar,
  });

  final MaabPalette p;
  final VoidCallback onLibrary;
  final VoidCallback onQuran;
  final VoidCallback onQuiz;
  final VoidCallback onAdhkar;

  @override
  Widget build(BuildContext context) {
    final accent = p.isDark ? MaabColors.gold500 : MaabColors.green700;
    final items = <(IconData, String, String, VoidCallback)>[
      (Symbols.menu_book, 'المكتبة', 'كتب ومراجع', onLibrary),
      (Symbols.auto_stories, 'القرآن الكريم', 'اقرأ واستمع', onQuran),
      (Symbols.fact_check, 'الاختبارات', 'اختبر معلوماتك', onQuiz),
      (Symbols.radio, 'الأذكار', 'وردك اليومي', onAdhkar),
    ];
    return GridView.count(
      crossAxisCount: 2,
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      mainAxisSpacing: 12,
      crossAxisSpacing: 12,
      childAspectRatio: 1.45,
      children: [
        for (final it in items)
          _DailyCard(
            p: p,
            accent: accent,
            icon: it.$1,
            title: it.$2,
            subtitle: it.$3,
            onTap: it.$4,
          ),
      ],
    );
  }
}

class _DailyCard extends StatelessWidget {
  const _DailyCard({
    required this.p,
    required this.accent,
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  final MaabPalette p;
  final Color accent;
  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Material(
        color: p.surface,
        borderRadius: BorderRadius.circular(16),
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: onTap,
          child: Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: p.border),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.center,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(icon, size: 28, color: accent),
                const SizedBox(height: 8),
                Text(
                  title,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontFamily: MaabFonts.heading,
                    fontSize: 14.5,
                    fontWeight: FontWeight.w600,
                    color: p.text,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  subtitle,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontFamily: MaabFonts.ui,
                    fontSize: 11.5,
                    color: p.muted,
                  ),
                ),
              ],
            ),
          ),
        ),
      );
}

// --------------------------------------------------------------- آية اليوم
class _AyahCard extends StatelessWidget {
  const _AyahCard({
    required this.p,
    required this.text,
    required this.source,
    required this.onTap,
  });

  final MaabPalette p;
  final String text;
  final String source;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Material(
        color: p.surfaceAlt,
        borderRadius: BorderRadius.circular(18),
        child: InkWell(
          borderRadius: BorderRadius.circular(18),
          onTap: onTap,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 18),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: p.border),
            ),
            child: Column(
              children: [
                Text(
                  'آية اليوم',
                  style: TextStyle(
                    fontFamily: MaabFonts.ui,
                    fontSize: 12,
                    color: p.muted,
                  ),
                ),
                const SizedBox(height: 10),
                Text(
                  text,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontFamily: MaabFonts.mushaf,
                    fontSize: 21,
                    height: 1.9,
                    color: p.text,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  source,
                  style: TextStyle(
                    fontFamily: MaabFonts.ui,
                    fontSize: 11.5,
                    color: MaabColors.copper,
                  ),
                ),
              ],
            ),
          ),
        ),
      );
}

// ------------------------------------------------------------ شريط التنقل
class _NavBar extends StatelessWidget {
  const _NavBar({
    required this.p,
    required this.onHome,
    required this.onQuran,
    required this.onLibrary,
    required this.onLearn,
    required this.onMore,
  });

  final MaabPalette p;
  final VoidCallback onHome;
  final VoidCallback onQuran;
  final VoidCallback onLibrary;
  final VoidCallback onLearn;
  final VoidCallback onMore;

  @override
  Widget build(BuildContext context) {
    final items = <(IconData, String, VoidCallback, bool)>[
      (Symbols.home, 'الرئيسية', onHome, true),
      (Symbols.auto_stories, 'القرآن', onQuran, false),
      (Symbols.menu_book, 'المكتبة', onLibrary, false),
      (Symbols.school, 'التعلم', onLearn, false),
      (Symbols.more_horiz, 'المزيد', onMore, false),
    ];
    final active = p.isDark ? MaabColors.gold500 : MaabColors.green700;
    return Container(
      decoration: BoxDecoration(
        color: p.surface,
        border: Border(top: BorderSide(color: p.border)),
      ),
      child: SafeArea(
        top: false,
        child: SizedBox(
          height: 64,
          child: Row(
            children: [
              for (final it in items)
                Expanded(
                  child: InkResponse(
                    onTap: it.$3,
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          it.$1,
                          size: 22,
                          color: it.$4 ? active : p.muted,
                        ),
                        const SizedBox(height: 3),
                        Text(
                          it.$2,
                          style: TextStyle(
                            fontFamily: MaabFonts.ui,
                            fontSize: 10.5,
                            fontWeight:
                                it.$4 ? FontWeight.w700 : FontWeight.w400,
                            color: it.$4 ? active : p.muted,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
