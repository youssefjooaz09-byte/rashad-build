import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../core/app_state.dart';
import '../../core/updater.dart';
import '../../core/format.dart';
import '../../data/hijri.dart';
import '../../data/models.dart';
import '../../data/prayer_times.dart';
import '../../theme/maab_theme.dart';
import '../act/act_screens.dart';
import '../circles/circles_screens.dart';
import '../content/fiqh_screen.dart';
import '../content/glossary_screen.dart';
import '../content/names_screen.dart';
import '../content/sahaba_screen.dart';
import '../content/sirah_screen.dart';
import '../hadith/hadith_screen.dart';
import '../hadith/tafsir_screen.dart';
import '../library/library_screen.dart';
import '../media/ibtihalat_screen.dart';
import '../media/majalis_screen.dart';
import '../more/all_sections_screen.dart';
import '../more/more_screens.dart';
import '../quiz/quiz_screen.dart';
import '../ramadan/ramadan_screen.dart';
import '../quran/tasmee_screen.dart';
import '../settings/reminders_screen.dart';
import '../settings/sources_screen.dart';
import '../worship/duas_screen.dart';
import '../worship/hijri_screen.dart';
import '../worship/prayer_screen.dart';
import '../worship/qibla_screen.dart';

/// بلوكات الرئيسية اللي تحت الهيرو — منقولة من الموقع بالحرف:
/// `section.ptc` (كارت الصلاة) و`.x22` (آية اليوم) و`.cs` (الأقسام الثمانية).
/// كل المقاسات من CSS الموقع (redesign.css + الستايل اللي بيتحقن مع الـdash).

// ------------------------------------------------------------------ الصلاة
class SitePrayerCard extends StatelessWidget {
  const SitePrayerCard({super.key, required this.city});

  final City city;

  @override
  Widget build(BuildContext context) {
    final p = MaabTheme.paletteOf(context);
    final dark = p.isDark;
    final now = DateTime.now();
    final t = PrayerTimes.forDate(now, city);
    final next = PrayerTimes.nextFor(now, city);
    final hijri = HijriDate.fromGregorian(now);
    final rows = <(String, DateTime)>[
      ('الفجر', t.fajr),
      ('الظهر', t.dhuhr),
      ('العصر', t.asr),
      ('المغرب', t.maghrib),
      ('العشاء', t.isha),
    ];

    return Container(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 14),
      decoration: BoxDecoration(
        color: dark ? const Color(0xFF172B46) : Colors.white,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(
          color: dark
              ? const Color(0xFFDDC99D).withValues(alpha: 0.25)
              : const Color(0xFFE7E0D3),
        ),
        boxShadow: [
          BoxShadow(
            color: dark
                ? Colors.black.withValues(alpha: 0.4)
                : const Color(0xFF172B46).withValues(alpha: 0.10),
            blurRadius: 44,
            offset: const Offset(0, 18),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // .nxb
          Text(
            'الصلاة القادمة · ${city.name}، ${city.country}',
            style: TextStyle(
              fontFamily: MaabFonts.ui,
              fontSize: 11.84,
              height: 1.9,
              color: dark ? const Color(0xFFB8BFC9) : const Color(0xFF77808C),
            ),
          ),
          const SizedBox(height: 2),
          Text(
            next.name,
            maxLines: 1,
            style: TextStyle(
              fontFamily: MaabFonts.ui,
              fontSize: 25.6,
              height: 1.35,
              fontWeight: FontWeight.w600,
              color: dark ? const Color(0xFFF5F0E6) : const Color(0xFF172B46),
            ),
          ),
          const SizedBox(height: 2),
          Text(
            '${_clock(next.time)} · بعد ${_left(next.time, now)}',
            maxLines: 1,
            style: TextStyle(
              fontFamily: MaabFonts.ui,
              fontSize: 14.4,
              height: 1.9,
              color: dark ? const Color(0xFFDDC99D) : const Color(0xFF9A7B3F),
            ),
          ),
          const SizedBox(height: 2),
          Text(
            '${ar(hijri.day)} ${hijri.monthName} ${ar(hijri.year)}هـ',
            maxLines: 1,
            style: TextStyle(
              fontFamily: MaabFonts.ui,
              fontSize: 12.48,
              height: 1.9,
              color: dark ? const Color(0xFFB8BFC9) : const Color(0xFF77808C),
            ),
          ),
          const SizedBox(height: 12),
          // .ptb
          Row(
            children: [
              for (final r in rows)
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 4),
                    child: _PrayerCell(
                      name: r.$1,
                      time: _clock(r.$2),
                      on: r.$1 == next.name,
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 10),
          // .ptl
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'الشروق ${_clock(t.sunrise)}',
                style: TextStyle(
                  fontFamily: MaabFonts.ui,
                  fontSize: 12,
                  height: 1.9,
                  color:
                      dark ? const Color(0xFFB8BFC9) : const Color(0xFF77808C),
                ),
              ),
              Text(
                'مدن وطرق حساب أخرى ›',
                style: TextStyle(
                  fontFamily: MaabFonts.ui,
                  fontSize: 12,
                  height: 1.9,
                  color:
                      dark ? const Color(0xFFDDC99D) : const Color(0xFF9A7B3F),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _PrayerCell extends StatelessWidget {
  const _PrayerCell({
    required this.name,
    required this.time,
    required this.on,
  });

  final String name;
  final String time;
  final bool on;

  @override
  Widget build(BuildContext context) {
    final p = MaabTheme.paletteOf(context);
    final dark = p.isDark;
    final bg = on
        ? (dark ? const Color(0xFFC5A66A) : const Color(0xFF172B46))
        : Colors.transparent;
    final fg = on
        ? (dark ? const Color(0xFF0E1A2B) : Colors.white)
        : (dark ? const Color(0xFFF5F0E6) : const Color(0xFF263449));
    final sub = on
        ? (dark ? const Color(0xFF0E1A2B) : const Color(0xFFDDC99D))
        : (dark ? const Color(0xFFB8BFC9) : const Color(0xFF77808C));

    return Container(
      constraints: const BoxConstraints(minHeight: 70),
      padding: const EdgeInsets.symmetric(horizontal: 2, vertical: 8),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: on
              ? const Color(0xFFC5A66A)
              : (dark
                  ? const Color(0xFFDDC99D).withValues(alpha: 0.2)
                  : const Color(0xFFE7E0D3)),
        ),
      ),
      child: Column(
        children: [
          Text(
            name,
            maxLines: 1,
            style: TextStyle(
              fontFamily: MaabFonts.ui,
              fontSize: 11.2,
              height: 1.9,
              color: sub,
            ),
          ),
          const SizedBox(height: 2),
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              time,
              maxLines: 1,
              softWrap: false,
              style: TextStyle(
                fontFamily: MaabFonts.ui,
                fontSize: 14.4,
                fontWeight: FontWeight.w600,
                color: fg,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// --------------------------------------------------------------- آية اليوم
class SiteAyahCard extends StatelessWidget {
  const SiteAyahCard({
    super.key,
    required this.text,
    required this.surah,
    required this.number,
  });

  final String text;
  final String surah;
  final int number;

  @override
  Widget build(BuildContext context) {
    final p = MaabTheme.paletteOf(context);
    final dark = p.isDark;
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
      decoration: BoxDecoration(
        color: dark ? const Color(0xFF172B46) : Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFC5A66A)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            'آية اليوم',
            style: TextStyle(
              fontFamily: MaabFonts.scripture,
              fontSize: 16,
              height: 1.9,
              fontWeight: FontWeight.w700,
              color: dark ? const Color(0xFFDDC99D) : const Color(0xFF9A7B3F),
            ),
          ),
          const SizedBox(height: 8),
          Text(
            '﴿$text﴾',
            textAlign: TextAlign.center,
            textDirection: TextDirection.rtl,
            style: TextStyle(
              fontFamily: MaabFonts.mushaf,
              fontSize: 22.4,
              height: 2.2,
              color: dark ? const Color(0xFFF5F0E6) : const Color(0xFF263449),
            ),
          ),
          const SizedBox(height: 6),
          Text(
            'سورة $surah · آية ${ar(number)}',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontFamily: MaabFonts.ui,
              fontSize: 14.4,
              height: 1.9,
              color: dark ? const Color(0xFFB8BFC9) : const Color(0xFF77808C),
            ),
          ),
        ],
      ),
    );
  }
}


// ------------------------------------------------------------ كارت التطبيق
/// `.dlbox` — كارت «تطبيق رشاد لأندرويد». في التطبيق وظيفته إنه يفتح صفحة
/// تحديث/تنزيل التطبيق نفسها (نفس صفحة الموقع basair).
class SiteDlBox extends StatefulWidget {
  const SiteDlBox({super.key});

  static const page = 'https://youssefjooaz09-byte.github.io/basair/';

  /// حجم الـAPK المنشور — نفس الرقم اللي الموقع بيعرضه.
  static const sizeMb = '٧٢.٥';

  @override
  State<SiteDlBox> createState() => _SiteDlBoxState();
}

class _SiteDlBoxState extends State<SiteDlBox> {
  String _v = '';

  @override
  void initState() {
    super.initState();
    Updater.installed().then((r) {
      if (mounted && r.name.isNotEmpty) setState(() => _v = r.name);
    });
  }

  @override
  Widget build(BuildContext context) {
    final p = MaabTheme.paletteOf(context);
    final dark = p.isDark;
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
      decoration: BoxDecoration(
        color: dark ? const Color(0xFF172B46) : Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFC5A66A)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            'تطبيق رشاد لأندرويد',
            style: TextStyle(
              fontFamily: MaabFonts.scripture,
              fontSize: 18.4,
              height: 1.9,
              fontWeight: FontWeight.w700,
              color: dark ? const Color(0xFFF5F0E6) : const Color(0xFF263449),
            ),
          ),
          const SizedBox(height: 6),
          Text(
            'القرآن والتفسير والأحاديث والأذكار والتلاوات في تطبيق واحد على موبايلك، بلا حساب ولا إعلانات.',
            style: TextStyle(
              fontFamily: MaabFonts.ui,
              fontSize: 14.4,
              height: 1.9,
              color: dark ? const Color(0xFFB8BFC9) : const Color(0xFF77808C),
            ),
          ),
          const SizedBox(height: 10),
          _BoxBtn(
            label: '⬇ نزّل التطبيق (أندرويد)',
            gold: true,
            onTap: () => _openUrl(SiteDlBox.page),
          ),
          const SizedBox(height: 6),
          _BoxBtn(
            label: 'تفاصيل التطبيق',
            gold: false,
            onTap: () => _openUrl(SiteDlBox.page),
          ),
          const SizedBox(height: 10),
          Text(
            'الإصدار ${_v.isEmpty ? '—' : _v} · ${SiteDlBox.sizeMb} م.ب · أندرويد ٧٫٠ وأحدث',
            style: TextStyle(
              fontFamily: MaabFonts.ui,
              fontSize: 13.6,
              height: 1.9,
              color: dark ? const Color(0xFFB8BFC9) : const Color(0xFF77808C),
            ),
          ),
          const SizedBox(height: 10),
          Text(
            'نسخة تجريبية — التطبيق تحت التجربة',
            style: TextStyle(
              fontFamily: MaabFonts.ui,
              fontSize: 12.8,
              height: 1.9,
              color: dark ? const Color(0xFFB8BFC9) : const Color(0xFF77808C),
            ),
          ),
        ],
      ),
    );
  }
}

class _BoxBtn extends StatelessWidget {
  const _BoxBtn({required this.label, required this.gold, this.onTap});

  final String label;
  final bool gold;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final p = MaabTheme.paletteOf(context);
    final dark = p.isDark;
    final bg = gold
        ? (dark ? const Color(0xFFC5A66A) : const Color(0xFF172B46))
        : Colors.transparent;
    final fg = gold
        ? (dark ? const Color(0xFF0E1A2B) : Colors.white)
        : (dark ? const Color(0xFFDDC99D) : const Color(0xFF172B46));
    return Material(
      color: bg,
      borderRadius: BorderRadius.circular(12),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Container(
          constraints: const BoxConstraints(minHeight: 44),
          alignment: Alignment.center,
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: const Color(0xFFC5A66A)),
          ),
          child: Text(
            label,
            style: TextStyle(
              fontFamily: MaabFonts.ui,
              fontSize: 14.72,
              fontWeight: FontWeight.w700,
              color: fg,
            ),
          ),
        ),
      ),
    );
  }
}

// -------------------------------------------------------------- كارت رمضان
/// `.zhome`
class SiteRamadanCard extends StatelessWidget {
  const SiteRamadanCard({super.key});

  @override
  Widget build(BuildContext context) {
    final p = MaabTheme.paletteOf(context);
    final dark = p.isDark;
    return Material(
      color: Colors.transparent,
      borderRadius: BorderRadius.circular(20),
      child: InkWell(
        borderRadius: BorderRadius.circular(20),
        onTap: () => Navigator.of(context).push(
          MaterialPageRoute<void>(builder: (_) => const RamadanScreen()),
        ),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: const Color(0xFFDDC99D)),
            gradient: LinearGradient(
              begin: const Alignment(-1, -1),
              end: const Alignment(0.6, 1),
              colors: dark
                  ? const [Color(0xFF172B46), Color(0xFF0E1A2B)]
                  : const [Color(0xFFFFFFFF), Color(0xFFF5F0E6)],
            ),
            boxShadow: const [
              BoxShadow(
                color: Color(0x0F2B4317),
                blurRadius: 20,
                offset: Offset(0, 6),
              ),
            ],
          ),
          child: Row(
            children: [
              CustomPaint(
                size: const Size(58, 58),
                painter: _MoonPainter(),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'شهر رمضان المبارك',
                      style: TextStyle(
                        fontFamily: MaabFonts.scripture,
                        fontSize: 24,
                        height: 1.9,
                        fontWeight: FontWeight.w700,
                        color: dark
                            ? const Color(0xFFF5F0E6)
                            : const Color(0xFF263449),
                      ),
                    ),
                    Text(
                      'شهر الرحمة والمغفرة والعتق من النيران',
                      style: TextStyle(
                        fontFamily: MaabFonts.ui,
                        fontSize: 15.68,
                        height: 1.9,
                        color: dark
                            ? const Color(0xFFB8BFC9)
                            : const Color(0xFF77808C),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                decoration: BoxDecoration(
                  color: const Color(0xFFDDC99D),
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Text(
                  'افتح',
                  style: TextStyle(
                    fontFamily: MaabFonts.ui,
                    fontSize: 14.4,
                    fontWeight: FontWeight.w700,
                    color: const Color(0xFF0E1A2B),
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

class _MoonPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final c = Offset(size.width / 2, size.height / 2);
    final r = size.width * 0.46;
    final moon = Path.combine(
      PathOperation.difference,
      Path()..addOval(Rect.fromCircle(center: c, radius: r)),
      Path()
        ..addOval(
          Rect.fromCircle(center: c.translate(r * 0.55, -r * 0.05), radius: r * 0.95),
        ),
    );
    canvas.drawPath(moon, Paint()..color = const Color(0xFFDDC99D));
    final star = Path();
    final sc = c.translate(-r * 0.45, -r * 0.5);
    const pts = <List<double>>[
      [0, -7], [2, -2], [7, -2], [3, 1], [4.5, 6], [0, 3], [-4.5, 6],
      [-3, 1], [-7, -2], [-2, -2],
    ];
    star.moveTo(sc.dx + pts.first[0], sc.dy + pts.first[1]);
    for (final p in pts.skip(1)) {
      star.lineTo(sc.dx + p[0], sc.dy + p[1]);
    }
    star.close();
    canvas.drawPath(star, Paint()..color = const Color(0xFFFFF6D6));
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

// ------------------------------------------------------------ حديث اليوم
class SiteHadithCard extends StatelessWidget {
  const SiteHadithCard({
    super.key,
    required this.text,
    required this.source,
  });

  final String text;
  final String source;

  @override
  Widget build(BuildContext context) {
    final p = MaabTheme.paletteOf(context);
    final dark = p.isDark;
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
      decoration: BoxDecoration(
        color: dark ? const Color(0xFF172B46) : Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFC5A66A)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            'حديث اليوم',
            style: TextStyle(
              fontFamily: MaabFonts.scripture,
              fontSize: 16,
              height: 1.9,
              fontWeight: FontWeight.w700,
              color: dark ? const Color(0xFFDDC99D) : const Color(0xFF9A7B3F),
            ),
          ),
          const SizedBox(height: 8),
          Text(
            text,
            textAlign: TextAlign.justify,
            textDirection: TextDirection.rtl,
            style: TextStyle(
              fontFamily: MaabFonts.scripture,
              fontSize: 19.2,
              height: 2.1,
              color: dark ? const Color(0xFFF5F0E6) : const Color(0xFF263449),
            ),
          ),
          const SizedBox(height: 8),
          Text(
            source,
            style: TextStyle(
              fontFamily: MaabFonts.ui,
              fontSize: 14.4,
              height: 1.9,
              color: dark ? const Color(0xFFB8BFC9) : const Color(0xFF77808C),
            ),
          ),
        ],
      ),
    );
  }
}

// ------------------------------------------------------- الشرائح الأربعة
/// `.qs22` — المسبحة / خطة الختم / اتجاه القبلة / المفضلة
class SiteQuickTiles extends StatelessWidget {
  const SiteQuickTiles({super.key});

  @override
  Widget build(BuildContext context) {
    const tiles = <(String, String)>[
      ('المسبحة', 'tasbeeh'),
      ('خطة الختم', 'khatm'),
      ('اتجاه القبلة', 'qibla'),
      ('المفضلة', 'favorites'),
    ];
    return Column(
      children: [
        for (var i = 0; i < tiles.length; i += 2)
          Padding(
            padding: EdgeInsets.only(top: i == 0 ? 0 : 10),
            child: Row(
              children: [
                Expanded(child: _QuickTile(label: tiles[i].$1, href: tiles[i].$2)),
                const SizedBox(width: 10),
                Expanded(
                  child: _QuickTile(label: tiles[i + 1].$1, href: tiles[i + 1].$2),
                ),
              ],
            ),
          ),
      ],
    );
  }
}

class _QuickTile extends StatelessWidget {
  const _QuickTile({required this.label, required this.href});

  final String label;
  final String href;

  @override
  Widget build(BuildContext context) {
    final p = MaabTheme.paletteOf(context);
    final dark = p.isDark;
    return Material(
      color: dark ? const Color(0xFF172B46) : Colors.white,
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: () => _open(context, href),
        child: Container(
          constraints: const BoxConstraints(minHeight: 56),
          padding: const EdgeInsets.all(12),
          alignment: Alignment.center,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: const Color(0xFFC5A66A)),
          ),
          child: Text(
            label,
            style: TextStyle(
              fontFamily: MaabFonts.ui,
              fontSize: 16,
              color: dark ? const Color(0xFFF5F0E6) : const Color(0xFF172B46),
            ),
          ),
        ),
      ),
    );
  }
}

// --------------------------------------------------------- تذكير الصلاة
class SiteReminderCard extends StatelessWidget {
  const SiteReminderCard({super.key});

  @override
  Widget build(BuildContext context) {
    final p = MaabTheme.paletteOf(context);
    final dark = p.isDark;
    return Container(
      padding: const EdgeInsets.fromLTRB(20, 20, 20, 20),
      decoration: BoxDecoration(
        color: dark ? const Color(0xFF172B46) : Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: dark
              ? const Color(0xFFDDC99D).withValues(alpha: 0.25)
              : const Color(0xFFE7E0D3),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            'تذكير الصلاة',
            style: TextStyle(
              fontFamily: MaabFonts.scripture,
              fontSize: 16,
              height: 1.9,
              fontWeight: FontWeight.w700,
              color: dark ? const Color(0xFFF5F0E6) : const Color(0xFF263449),
            ),
          ),
          const SizedBox(height: 4),
          Text(
            'نبّهك عند دخول وقت كل صلاة على موبايلك. يعمل والتطبيق أو الموقع مفتوح في الخلفية.',
            style: TextStyle(
              fontFamily: MaabFonts.ui,
              fontSize: 14.4,
              height: 1.9,
              color: dark ? const Color(0xFFB8BFC9) : const Color(0xFF77808C),
            ),
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              _BoxBtn(
                label: 'فعّل التذكير',
                gold: true,
                onTap: () => Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => const RemindersScreen(),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              _BoxBtn(
                label: 'إعدادات أكثر',
                gold: false,
                onTap: () => Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => const RemindersScreen(),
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

// -------------------------------------------------------------- الأقسام ٨
typedef _Item = ({String label, String href});

class _Group {
  const _Group(this.title, this.sub, this.icon, this.items);
  final String title;
  final String sub;
  final String icon;
  final List<_Item> items;
}

const List<_Group> _groups = [
  _Group('القرآن الكريم', 'المصحف والتفسير والتلاوات', 'assets/img/grp1.png', [
    (label: 'المصحف الشريف', href: 'quran'),
    (label: 'التفسير', href: 'tafsir'),
    (label: 'القرّاء والتلاوات', href: 'reciters'),
    (label: 'سجّل تلاوتك', href: 'record'),
    (label: 'تسميع الحفظ', href: 'tasmee'),
    (label: 'رحلة الختم', href: 'khatm'),
  ]),
  _Group('السنة النبوية', 'الأحاديث والسيرة والصحابة', 'assets/img/grp2.png', [
    (label: 'الأحاديث النبوية', href: 'hadith'),
    (label: 'السيرة النبوية', href: 'seerah'),
    (label: 'الصحابة', href: 'sahaba'),
    (label: 'الفقه والعبادات', href: 'fiqh'),
  ]),
  _Group('مجالس العلم', 'دروس العلماء والشيوخ', 'assets/img/grp3.png', [
    (label: 'مجالس العلم', href: 'majalis'),
    (label: 'دروس مرئية', href: 'videos'),
    (label: 'دروس الشيوخ', href: 'sheikhs'),
    (label: 'سير العلماء', href: 'scholars'),
  ]),
  _Group('الصوتيات والإنشاد', 'إذاعة وتلاوات وتسجيلات', 'assets/img/grp4.png', [
    (label: 'القرّاء والتلاوات', href: 'reciters'),
    (label: 'إذاعة القرآن الكريم', href: 'radio'),
    (label: 'مدرسة التلاوة المصرية', href: 'oldschool'),
    (label: 'الابتهالات والمبتهلون', href: 'ibtihalat'),
  ]),
  _Group('الأنشطة الدينية', 'أسئلة وبطاقات وحفظ', 'assets/img/grp5.png', [
    (label: 'الأسئلة الدينية', href: 'quiz'),
    (label: 'بطاقات يومية', href: 'cards'),
    (label: 'مفكرتي', href: 'journal'),
    (label: 'المفضلة', href: 'favorites'),
    (label: 'مركز الأنشطة', href: 'activities'),
  ]),
  _Group('المكتبة الإسلامية', 'كتب وقصص ومعارف وأدوات', 'assets/img/grp6.png', [
    (label: 'الكتب الإسلامية', href: 'library'),
    (label: 'القصص والحكايات', href: 'storyhub'),
    (label: 'الأنبياء', href: 'prophets'),
    (label: 'قاموس المصطلحات', href: 'glossary'),
    (label: 'أسماء الله الحسنى', href: 'names'),
    (label: 'ركن الأطفال', href: 'kids'),
    (label: 'المسلم الجديد', href: 'newmuslim'),
  ]),
  _Group('العبادات والأذكار', 'أذكار وأدعية ومواقيت', 'assets/img/grp7.png', [
    (label: 'الأذكار', href: 'azkar'),
    (label: 'الأدعية', href: 'duas'),
    (label: 'ورد يومي', href: 'wird'),
    (label: 'مواقيت الصلاة', href: 'salah'),
    (label: 'اتجاه القبلة', href: 'qibla'),
    (label: 'التقويم الهجري', href: 'hijri'),
    (label: 'شهر رمضان المبارك', href: 'zad'),
  ]),
  _Group('أدوات وإعدادات', 'أدوات إضافية وإعدادات وتواصل', 'assets/img/grp8.png', [
    (label: 'معرض الصور', href: 'images'),
    (label: 'مركز الخلفيات', href: 'wallpapers'),
    (label: 'صانع الفيديو', href: 'videomaker'),
    (label: 'رفّ كتبي', href: 'shelf'),
    (label: 'المصادر', href: 'sources'),
    (label: 'الإعدادات', href: 'settings'),
    (label: 'تواصل مع المطور', href: 'contact'),
    (label: 'إبلاغ عن خطأ', href: 'report'),
  ]),
];

/// زرّ «جميع الأقسام والبحث» — `.cs-all a.btn.gold`
class SiteAllSectionsButton extends StatelessWidget {
  const SiteAllSectionsButton({super.key});

  @override
  Widget build(BuildContext context) {
    final p = MaabTheme.paletteOf(context);
    return Center(
      child: Material(
        color: p.isDark ? const Color(0xFFC5A66A) : const Color(0xFF172B46),
        borderRadius: BorderRadius.circular(12),
        child: InkWell(
          borderRadius: BorderRadius.circular(12),
          onTap: () => Navigator.of(context).push(
            MaterialPageRoute<void>(builder: (_) => const AllSectionsScreen()),
          ),
          child: Container(
            constraints: const BoxConstraints(minHeight: 44),
            alignment: Alignment.center,
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: const Color(0xFFC5A66A)),
            ),
            child: Text(
              'جميع الأقسام والبحث',
              style: TextStyle(
                fontFamily: MaabFonts.ui,
                fontSize: 14.72,
                fontWeight: FontWeight.w600,
                color: p.isDark ? const Color(0xFF0E1A2B) : Colors.white,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// الأقسام الثمانية — كل واحد `details` في الموقع (`.cs`)، مقفول في الأصل.
class SiteSections extends StatelessWidget {
  const SiteSections({super.key});

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        for (var i = 0; i < _groups.length; i++)
          Padding(
            padding: EdgeInsets.only(top: i == 0 ? 0 : 10),
            child: _SectionTile(group: _groups[i]),
          ),
      ],
    );
  }
}

class _SectionTile extends StatelessWidget {
  const _SectionTile({required this.group});

  final _Group group;

  @override
  Widget build(BuildContext context) {
    final p = MaabTheme.paletteOf(context);
    final dark = p.isDark;
    return Theme(
      data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
      child: Container(
        decoration: BoxDecoration(
          color: dark ? const Color(0xFF172B46) : Colors.white,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(
            color: dark
                ? const Color(0xFFDDC99D).withValues(alpha: 0.25)
                : const Color(0xFFE7E0D3),
          ),
        ),
        clipBehavior: Clip.antiAlias,
        child: ExpansionTile(
          tilePadding: const EdgeInsets.symmetric(horizontal: 14),
          childrenPadding: const EdgeInsets.fromLTRB(12, 0, 12, 14),
          minTileHeight: 86,
          shape: const Border(),
          collapsedShape: const Border(),
          iconColor: const Color(0xFFC5A66A),
          collapsedIconColor: const Color(0xFFC5A66A),
          expandedCrossAxisAlignment: CrossAxisAlignment.stretch,
          leading: Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: const Color(0xFFDDC99D).withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(
                color: const Color(0xFFDDC99D).withValues(alpha: 0.28),
              ),
            ),
            padding: const EdgeInsets.all(9),
            child: Image.asset(group.icon, filterQuality: FilterQuality.high),
          ),
          title: Text(
            group.title,
            style: TextStyle(
              fontFamily: MaabFonts.ui,
              fontSize: 16.8,
              height: 1.9,
              fontWeight: FontWeight.w600,
              color: dark ? const Color(0xFFF5F0E6) : const Color(0xFF263449),
            ),
          ),
          subtitle: Text(
            group.sub,
            style: TextStyle(
              fontFamily: MaabFonts.ui,
              fontSize: 12.8,
              height: 1.9,
              color: dark ? const Color(0xFFB8BFC9) : const Color(0xFF77808C),
            ),
          ),
          children: [
            for (var i = 0; i < group.items.length; i++)
              Padding(
                padding: EdgeInsets.only(top: i == 0 ? 4 : 8),
                child: _ItemTile(item: group.items[i]),
              ),
          ],
        ),
      ),
    );
  }
}

class _ItemTile extends StatelessWidget {
  const _ItemTile({required this.item});

  final _Item item;

  @override
  Widget build(BuildContext context) {
    final p = MaabTheme.paletteOf(context);
    final dark = p.isDark;
    return Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: () => _open(context, item.href),
        child: Container(
          constraints: const BoxConstraints(minHeight: 44),
          padding: const EdgeInsets.all(10),
          alignment: Alignment.centerRight,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: dark
                  ? const Color(0xFFDDC99D).withValues(alpha: 0.25)
                  : const Color(0xFFE7E0D3),
            ),
            color: dark ? Colors.white.withValues(alpha: 0.04) : null,
          ),
          child: Text(
            item.label,
            style: TextStyle(
              fontFamily: MaabFonts.ui,
              fontSize: 14.4,
              color: dark ? const Color(0xFFF5F0E6) : const Color(0xFF263449),
            ),
          ),
        ),
      ),
    );
  }
}

void _open(BuildContext context, String href) {
  Widget? page;
  switch (href) {
    case 'tafsir':
      page = const TafsirScreen();
    case 'hadith':
      page = const HadithScreen();
    case 'library':
      page = const LibraryScreen();
    case 'seerah':
      page = const SeerahScreen();
    case 'sahaba':
      page = const SahabaScreen();
    case 'fiqh':
      page = const FiqhScreen(
        title: 'فقه العبادات',
        needles: ['الطهارة', 'الصلاة', 'الصوم', 'الزكاة', 'الحج والعمرة', 'العبادات'],
      );
    case 'majalis':
      page = const MajalisScreen();
    case 'scholars':
      page = const ScholarsScreen();
    case 'radio':
      page = const RadioScreen();
    case 'ibtihalat':
      page = const IbtihalatScreen();
    case 'quiz':
      page = const QuizScreen();
    case 'cards':
      page = const CardsScreen();
    case 'journal':
      page = const JournalScreen();
    case 'names':
      page = const NamesScreen();
    case 'glossary':
      page = const GlossaryScreen();
    case 'duas':
      page = const DuasScreen();
    case 'khatm':
      page = const KhatmScreen();
    case 'tasmee':
      page = const TasmeeScreen();
    case 'shelf':
      page = const ShelfScreen();
    case 'sources':
      page = const SourcesScreen();
    case 'contact':
      page = const ContactScreen();
    case 'salah':
      page = const PrayerScreen();
    case 'qibla':
      page = const QiblaScreen();
    case 'hijri':
      page = const HijriScreen();
    case 'remind':
      page = const RemindersScreen();
  }
  if (page == null) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(builder: (_) => const AllSectionsScreen()),
    );
    return;
  }
  Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => page!));
}

Future<void> _openUrl(String url) async {
  final u = Uri.parse(url);
  await launchUrl(u, mode: LaunchMode.externalApplication);
}

String _clock(DateTime t) {
  final h = t.hour % 12 == 0 ? 12 : t.hour % 12;
  final m = t.minute.toString().padLeft(2, '0');
  return '${ar(h)}:$m ${t.hour < 12 ? 'ص' : 'م'}';
}

String _left(DateTime next, DateTime now) {
  final d = next.difference(now);
  if (d.isNegative) return 'الوقت';
  final h = d.inHours;
  final m = d.inMinutes % 60;
  if (h == 0) return '${ar(m)} دقيقة';
  if (m == 0) return '${ar(h)} ساعة';
  return '${ar(h)} ساعة و${ar(m)} دقيقة';
}
