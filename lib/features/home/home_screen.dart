// ignore_for_file: unused_element
import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../core/app_state.dart';
import '../../core/clock.dart';
import '../../core/format.dart';
import '../../core/tabs.dart';
import '../../data/quran_repo.dart';
import '../../data/site_daily.dart';
import '../../data/hijri.dart';
import '../../data/models.dart';
import '../../data/prayer_times.dart';
import '../../theme/maab_theme.dart';
import '../../theme/maab_widgets.dart';
import '../hadith/hadith_screen.dart';
import '../more/all_sections_screen.dart';
import '../quran/mushaf_reader_screen.dart';
import '../settings/reminders_screen.dart';
import '../worship/prayer_screen.dart';
import 'site_hero.dart';
import 'site_home_blocks.dart';

/// الرئيسية — تحية، كارت الصلاة القادمة بالعدّاد ومواقيت الخمس، إجراءات سريعة،
/// آية اليوم وحديث اليوم، ونقش ذهبي خفيف في الخلفية.
///
/// كل الأرقام من بيانات التطبيق نفسها (مواقيت محسوبة من المكان المختار، وآية
/// وحديث اليوم من محتواه) — مفيش رقم مكتوب بالإيد.
///
/// الشاشة نفسها مبتبنيش كل ثانية: العدّاد في ويدجت صغير لوحده هو اللي بيتحرّك،
/// والكارت بيتحدّث كل نص دقيقة عشان يلحق تغيّر الصلاة.
class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    final p = MaabTheme.paletteOf(context);
    // آية اليوم وحديث اليوم من مصدر الموقع نفسه (js/p22.js + nawawi-1.js).
    final ref = SiteDaily.i.ayahRef();
    final s = QuranRepo.i.surah(ref.surah);
    final siteAyahText = s.ayahs[ref.ayah - 1].text;
    final siteAyahSurah = s.name;
    final siteAyahNumber = ref.ayah;
    final h = SiteDaily.i.hadithOfDay();
    final siteHadithText = h.text;
    final siteHadithSource = '${SiteDaily.i.book} · حديث رقم ${ar(h.n)}';

    return Scaffold(
      backgroundColor: p.bg,
      body: Stack(
        children: [
          Positioned.fill(
            child: IgnorePointer(
              child: CustomPaint(painter: _StarPatternPainter(p.gold)),
            ),
          ),
          SafeArea(
            bottom: false,
            child: ListView(
              // مساحة كافية لكارت «حديث اليوم» فوق الشريط السفلي العائم.
              // المسافة من ارتفاع الشريط نفسه + الـsafe area، مش رقم ثابت
              // بيتكسر على جهاز تاني أو لما الشريط يتغيّر.
              padding: EdgeInsets.only(
                bottom:
                    MediaQuery.of(context).padding.bottom + MaabSize.navBar + 24,
              ),
              children: [
                const SiteHeader(),
                const SizedBox(height: 14),
                const SiteHero(),
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 14, 16, 0),
                  child: Column(
                    children: [
                      const SiteDlBox(),
                      // الموقع بيرفع كارت الصلاة ٢٧px فوق كارت التطبيق
                      // (margin:-46px مع مسافة عادية) — بنعمل نفس الإزاحة.
                      Transform.translate(
                        offset: const Offset(0, -27),
                        child: SitePrayerCard(city: state.city),
                      ),
                      const SizedBox(height: 1),
                      const SiteRamadanCard(),
                      const SizedBox(height: 15),
                      const SiteAllSectionsButton(),
                      const SizedBox(height: 34),
                      SiteAyahCard(
                        text: siteAyahText,
                        surah: siteAyahSurah,
                        number: siteAyahNumber,
                      ),
                      const SizedBox(height: 9),
                      SiteHadithCard(
                        text: siteHadithText,
                        source: siteHadithSource,
                      ),
                      const SizedBox(height: 40),
                      const SiteQuickTiles(),
                      const SizedBox(height: 40),
                      const SiteReminderCard(),
                      const SizedBox(height: 30),
                      const SiteSections(),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// الفترة اللي بيتقاس عليها شريط التقدّم: من آخر صلاة فاتت للي جاية، من
/// المواقيت الحقيقية نفسها (مش ساعات مفترضة).
({DateTime prev, DateTime next}) _prayerWindow(DateTime now, City city) {
  final times = PrayerTimes.forDate(now, city);
  final next = PrayerTimes.nextFor(now, city);
  final DateTime prev;
  if (!now.isAfter(times.fajr)) {
    // قبل الفجر: الفترة بدأت بعشاء أمس.
    prev = PrayerTimes.forDate(
      now.subtract(const Duration(days: 1)),
      city,
    ).isha;
  } else {
    prev = times.ordered
        .lastWhere(
          (p) => !p.time.isAfter(now),
          orElse: () => times.ordered.first,
        )
        .time;
  }
  return (prev: prev, next: next.time);
}

/// كارت الصلاة القادمة: العدّاد الكبير + مواقيت الخمس.
///
/// بيتحدّث كل نص دقيقة (اسم الصلاة والوقت والتاريخ) بدل ما يبني الشاشة كلها
/// كل ثانية؛ العدّاد نفسه في [_CountdownRing].
class _NextPrayerCard extends StatefulWidget {
  const _NextPrayerCard({required this.city});

  final City city;

  @override
  State<_NextPrayerCard> createState() => _NextPrayerCardState();
}

class _NextPrayerCardState extends State<_NextPrayerCard> {
  static const _refresh = Duration(seconds: 30);

  Timer? _tick;
  DateTime _now = appNow();

  @override
  void initState() {
    super.initState();
    _tick = Timer.periodic(_refresh, (_) {
      if (mounted) setState(() => _now = appNow());
    });
  }

  @override
  void didUpdateWidget(covariant _NextPrayerCard old) {
    super.didUpdateWidget(old);
    if (old.city != widget.city) _now = appNow();
  }

  @override
  void dispose() {
    _tick?.cancel();
    super.dispose();
  }

  /// الوقت بصيغة ١٢ ساعة بأرقام عربية، زي ٥:٠٦ ص.
  static String _hm(DateTime t) {
    final h = t.hour % 12 == 0 ? 12 : t.hour % 12;
    final m = t.minute.toString().padLeft(2, '0');
    return '${ar(h)}:${ar(m)} ${t.hour < 12 ? 'ص' : 'م'}';
  }

  @override
  Widget build(BuildContext context) {
    final now = _now;
    final next = PrayerTimes.nextFor(now, widget.city);
    final window = _prayerWindow(now, widget.city);
    final h = HijriDate.fromGregorian(now);
    return MaabCard(
      hero: true,
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
      child: Row(
        children: [
          Flexible(
            flex: 4,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        'الصلاة القادمة',
                        style: TextStyle(
                          fontFamily: MaabFonts.ui,
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                          color: MaabColors.gold400,
                        ),
                      ),
                      const SizedBox(width: 4),
                      Container(
                        width: 12,
                        height: 2,
                        color: MaabColors.gold400.withValues(alpha: 0.85),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 6),
                FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: AlignmentDirectional.centerStart,
                  child: Text(
                    next.name,
                    style: const TextStyle(
                      fontFamily: MaabFonts.scripture,
                      fontSize: 31,
                      height: 1.2,
                      color: MaabColors.onGreen,
                    ),
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  // بعد العشاء الصلاة القادمة بتكون بكرة، فبنقول «غدًا».
                  '${_hm(next.time)} · ${next.time.day == now.day && next.time.month == now.month ? '${ar(h.day)} ${h.monthName}' : 'غدًا'}',
                  style: TextStyle(
                    fontFamily: MaabFonts.ui,
                    fontSize: 10.5,
                    color: MaabColors.onGreen.withValues(alpha: 0.82),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Flexible(
            flex: 3,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'السلام عليكم',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontFamily: MaabFonts.ui,
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: MaabColors.onGreen.withValues(alpha: 0.92),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          _CountdownRing(prev: window.prev, next: window.next),
        ],
      ),
    );
  }
}

/// حلقة العدّاد: هي الويدجت الوحيد اللي بيتحرّك كل ثانية.
class _CountdownRing extends StatefulWidget {
  const _CountdownRing({required this.prev, required this.next});

  final DateTime prev;
  final DateTime next;

  @override
  State<_CountdownRing> createState() => _CountdownRingState();
}

class _CountdownRingState extends State<_CountdownRing> {
  static String _two(int v) => v.toString().padLeft(2, '0');

  Timer? _tick;
  DateTime _now = appNow();

  @override
  void initState() {
    super.initState();
    _tick = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted) setState(() => _now = appNow());
    });
  }

  @override
  void dispose() {
    _tick?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final left = widget.next.difference(_now);
    final secs = left.isNegative ? 0 : left.inSeconds;
    // نفس أرقام المواقيت العربية، فالعدّاد والوقت جنبه بيتقروا بنفس الشكل.
    final cd =
        '${ar(secs ~/ 3600)}:${ar(_two((secs % 3600) ~/ 60))}:${ar(_two(secs % 60))}';
    final total = widget.next.difference(widget.prev).inSeconds;
    final progress = total <= 0
        ? 0.0
        : (_now.difference(widget.prev).inSeconds / total).clamp(0.0, 1.0);
    return MaabRing(
      value: progress,
      size: 88,
      strokeWidth: 6,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 3),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                cd,
                textDirection: TextDirection.ltr,
                style: const TextStyle(
                  fontFamily: MaabFonts.ui,
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: MaabColors.gold400,
                ),
              ),
            ),
            Text(
              'متبقي',
              style: TextStyle(
                fontFamily: MaabFonts.ui,
                fontSize: 8.5,
                color: MaabColors.onGreen.withValues(alpha: 0.8),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _QuickActions extends StatelessWidget {
  const _QuickActions();

  @override
  Widget build(BuildContext context) {
    // المواقيت والأقسام مالهمش وجهة سفلية، فبيفضلوا يفتحوا شاشتهم؛ القرآن
    // والأذكار ليهم وجهات، فبنبدّل الوجهة بدل ما نفتح نسخة تانية فوقها.
    final items = <({IconData icon, String label, VoidCallback onTap})>[
      (
        icon: Icons.schedule_rounded,
        label: 'المواقيت',
        // المواقيت شاشة واحدة في تاب «العبادة»؛ الكارت بيفتحها هي نفسها.
        onTap: () =>
            ShellTabs.openWith(ShellTabs.adhkar, (_) => const PrayerScreen()),
      ),
      (
        icon: Icons.menu_book_rounded,
        label: 'القرآن',
        onTap: () => ShellTabs.open(ShellTabs.quran),
      ),
      (
        icon: Icons.grid_view_rounded,
        label: 'الأقسام',
        onTap: () => Navigator.of(context).push(
          MaterialPageRoute(builder: (_) => const AllSectionsScreen()),
        ),
      ),
      (
        icon: Icons.self_improvement_rounded,
        label: 'الأذكار',
        onTap: () => ShellTabs.open(ShellTabs.adhkar),
      ),
    ];
    // صف واحد بأربع كروت خفيفة بدل شبكة كروت خضرا تقيلة: المحتوى بيوصل
    // أسرع، والأخضر بيفضل للهوية والكارت الرئيسي بس.
    return Row(
      children: [
        for (var i = 0; i < items.length; i++) ...[
          if (i > 0) const SizedBox(width: 8),
          Expanded(
            child: _QuickTile(
              icon: items[i].icon,
              label: items[i].label,
              onTap: items[i].onTap,
            ),
          ),
        ],
      ],
    );
  }
}

class _QuickTile extends StatelessWidget {
  const _QuickTile({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final p = MaabTheme.paletteOf(context);
    return Material(
      color: p.surface,
      borderRadius: BorderRadius.circular(16),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Container(
          // ارتفاع أدنى مش ثابت: مع تكبير خط النظام العمود كان بيطلع ٩ بكسل
          // بره الكارت، دلوقتي الكارت بيكبر مع النص.
          constraints: const BoxConstraints(minHeight: 92),
          padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 10),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: p.gold.withValues(alpha: 0.22)),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  color: p.gold.withValues(alpha: 0.14),
                  shape: BoxShape.circle,
                ),
                child: Icon(icon, color: p.goldInk, size: 21),
              ),
              const SizedBox(height: 7),
              Text(
                label,
                textAlign: TextAlign.center,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontFamily: MaabFonts.ui,
                  fontSize: 11.5,
                  fontWeight: FontWeight.w600,
                  color: p.text,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// بانر علوي بلون العلامة واسم التطبيق بالذهبي.
class _WordmarkBanner extends StatelessWidget {
  const _WordmarkBanner();

  @override
  Widget build(BuildContext context) {
    return Container(
      // ٩٦ بدل ٨٦: الاسم بخط الرقعة ٣٨ محتاج سطر أطول، والبانر القديم كان
      // بيطلع منه ٩ بكسل بره الحدود على شاشة ٣٦٠.
      height: 96,
      decoration: BoxDecoration(
        gradient: MaabGradients.cardGreen,
        borderRadius: BorderRadius.circular(22),
      ),
      clipBehavior: Clip.antiAlias,
      child: Stack(
        children: [
          Positioned.fill(
            child: IgnorePointer(
              child: CustomPaint(
                painter: _StarPatternPainter(
                  MaabColors.gold400.withValues(alpha: 0.10),
                ),
              ),
            ),
          ),
          PositionedDirectional(
            start: 4,
            top: 4,
            child: IconButton(
              tooltip: 'التذكيرات',
              onPressed: () => Navigator.of(context).push(
                MaterialPageRoute(builder: (_) => const RemindersScreen()),
              ),
              icon: const Icon(
                Icons.notifications_none_rounded,
                color: MaabColors.gold400,
                size: 22,
              ),
            ),
          ),
          Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Text(
                  'رشاد',
                  style: TextStyle(
                    fontFamily: MaabFonts.brand,
                    fontSize: 38,
                    height: 1.1,
                    color: MaabColors.gold400,
                  ),
                ),
                const SizedBox(height: 4),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Container(
                      width: 34,
                      height: 1,
                      color: MaabColors.gold400.withValues(alpha: 0.55),
                    ),
                    const SizedBox(width: 6),
                    Transform.rotate(
                      angle: math.pi / 4,
                      child: Container(
                        width: 5,
                        height: 5,
                        color: MaabColors.gold400.withValues(alpha: 0.8),
                      ),
                    ),
                    const SizedBox(width: 6),
                    Container(
                      width: 34,
                      height: 1,
                      color: MaabColors.gold400.withValues(alpha: 0.55),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// كارت آية اليوم.
class _AyahCard extends StatelessWidget {
  const _AyahCard({
    required this.text,
    required this.surah,
    required this.ayahNumber,
  });

  final String text;
  final Surah surah;
  final int ayahNumber;

  @override
  Widget build(BuildContext context) {
    final p = MaabTheme.paletteOf(context);
    final tt = Theme.of(context).textTheme;
    return MaabCard(
      padding: const EdgeInsets.fromLTRB(14, 8, 14, 6),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          MaabGoldFrame(
            padding: const EdgeInsets.fromLTRB(10, 8, 10, 8),
            child: Text(
              '﴿$text﴾',
              textAlign: TextAlign.center,
              // الرسم العثماني محتاج سطر أوسع من نص عادي، ١.٥٥ كان بيلزق
              // الحركات في السطر اللي بعده.
              style: TextStyle(
                fontFamily: MaabFonts.mushaf,
                fontSize: 22,
                height: 2.0,
                color: p.text,
              ),
            ),
          ),
          const SizedBox(height: 4),
          Row(
            children: [
              Expanded(
                child: Text(
                  'سورة ${surah.shortName} · الآية ${ar(ayahNumber)}',
                  style: tt.labelSmall?.copyWith(color: p.muted),
                ),
              ),
              InkWell(
                borderRadius: BorderRadius.circular(8),
                onTap: () => Navigator.of(context).push(
                  MaterialPageRoute(
                    builder: (_) => MushafReaderScreen(
                      initialSurah: surah.n,
                      initialAyah: ayahNumber,
                    ),
                  ),
                ),
                child: Container(
                  // مساحة اللمس ٤٤ بكسل على الأقل.
                  constraints: const BoxConstraints(
                    minHeight: 44,
                    minWidth: 44,
                  ),
                  padding: const EdgeInsets.symmetric(horizontal: 8),
                  alignment: AlignmentDirectional.centerStart,
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        'اقرأ',
                        style: TextStyle(
                          fontFamily: MaabFonts.ui,
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: p.goldInk,
                        ),
                      ),
                      const SizedBox(width: 2),
                      Icon(
                        Icons.arrow_forward_ios_rounded,
                        size: 11,
                        color: p.goldInk,
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// كارت حديث اليوم — الكارت كله بيتلمس ويفتح شاشة الحديث.
class _HadithCard extends StatelessWidget {
  const _HadithCard({required this.hadith});

  final Map<String, dynamic> hadith;

  @override
  Widget build(BuildContext context) {
    final p = MaabTheme.paletteOf(context);
    final tt = Theme.of(context).textTheme;
    final text = (hadith['t'] ?? '').toString();
    final book = (hadith['book'] ?? '').toString();
    final n = int.tryParse((hadith['n'] ?? '').toString());
    // الرقم بيتكتب بس لو الملف فيه رقم صحيح، مش «حديث ٠».
    final source = n == null ? book : '$book · حديث ${ar(n)}';
    return MaabCard(
      onTap: () => Navigator.of(
        context,
      ).push(MaterialPageRoute(builder: (_) => const HadithScreen())),
      padding: const EdgeInsets.fromLTRB(14, 10, 14, 6),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            text,
            maxLines: 3,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontFamily: MaabFonts.scripture,
              fontSize: 15,
              height: 1.9,
              color: p.text,
            ),
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                child: Text(
                  source,
                  style: tt.labelSmall?.copyWith(color: p.muted),
                ),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 8),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      'مشاهدة',
                      style: TextStyle(
                        fontFamily: MaabFonts.ui,
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: p.goldInk,
                      ),
                    ),
                    const SizedBox(width: 2),
                    Icon(
                      Icons.arrow_forward_ios_rounded,
                      size: 11,
                      color: p.goldInk,
                    ),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// نقش ثماني ذهبي خفيف جدًا في الخلفية.
class _StarPatternPainter extends CustomPainter {
  _StarPatternPainter(this.gold);

  final Color gold;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = gold.withValues(alpha: 0.07)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1;
    const step = 74.0;
    const r = 15.0;
    for (var y = -step; y < size.height + step; y += step) {
      for (var x = -step; x < size.width + step; x += step) {
        final cx = x + ((y ~/ step) % 2 == 0 ? 0 : step / 2);
        _star(canvas, paint, Offset(cx, y), r);
      }
    }
  }

  void _star(Canvas canvas, Paint paint, Offset c, double r) {
    final path = Path();
    for (var i = 0; i < 16; i++) {
      final a = (math.pi / 8) * i;
      final rr = i.isEven ? r : r * 0.46;
      final pt = Offset(c.dx + rr * math.cos(a), c.dy + rr * math.sin(a));
      if (i == 0) {
        path.moveTo(pt.dx, pt.dy);
      } else {
        path.lineTo(pt.dx, pt.dy);
      }
    }
    path.close();
    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(covariant _StarPatternPainter old) => old.gold != gold;
}
