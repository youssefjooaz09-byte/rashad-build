import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/app_state.dart';
import '../../core/format.dart';
import '../../core/reminders.dart';
import '../../data/hijri.dart';
import '../../data/prayer_times.dart';
import '../../theme/maab_theme.dart';
import '../../theme/maab_widgets.dart';
import '../act/act_screens.dart';
import '../content/fatwa_screen.dart';
import '../settings/reminders_screen.dart';
import '../worship/adhkar_screen.dart';
import '../worship/duas_screen.dart';

const _gregMonths = [
  'يناير', 'فبراير', 'مارس', 'أبريل', 'مايو', 'يونيو',
  'يوليو', 'أغسطس', 'سبتمبر', 'أكتوبر', 'نوفمبر', 'ديسمبر',
];

/// الأيام المتبقية على أول رمضان، وتاريخ بدايته.
({int days, DateTime start}) ramadanInfo([DateTime? from]) {
  final base = from ?? DateTime.now();
  if (HijriDate.fromGregorian(base).month == 9) return (days: 0, start: base);
  var day = base;
  for (var i = 1; i <= 400; i++) {
    day = day.add(const Duration(days: 1));
    if (HijriDate.fromGregorian(day).month == 9) return (days: i, start: day);
  }
  return (days: 0, start: base);
}

int daysUntilRamadan() => ramadanInfo().days;

String _greg(DateTime d) =>
    ar('${d.day} ${_gregMonths[d.month - 1]} ${d.year}');

String _clock(DateTime t) {
  final h = t.hour % 12 == 0 ? 12 : t.hour % 12;
  final m = t.minute.toString().padLeft(2, '0');
  return '${ar('$h:$m')}${t.hour < 12 ? ' ص' : ' م'}';
}

class RamadanScreen extends StatelessWidget {
  const RamadanScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    final now = DateTime.now();
    final hijri = HijriDate.fromGregorian(now);
    final info = ramadanInfo(now);
    final inRamadan = hijri.month == 9;
    final times = PrayerTimes.forDate(now, state.city);
    final done = state.khatmDone.length;
    final ramadanYear = hijri.month > 9 ? hijri.year + 1 : hijri.year;

    // الشاشة خضراء غامقة في الوضعين — زي تصميم رمضان.
    return Theme(
      data: MaabTheme.dark(),
      child: Builder(
        builder: (context) {
          final p = MaabTheme.paletteOf(context);
          final tt = Theme.of(context).textTheme;

          return Scaffold(
            appBar: AppBar(
              centerTitle: true,
              leading: IconButton(
                // رجوع: arrow_back بيتعكس في RTL فيشاور يمين.
                icon: const Icon(Icons.arrow_back_rounded),
                onPressed: () => Navigator.of(context).maybePop(),
              ),
              actions: [
                IconButton(
                  icon: const Icon(Icons.ios_share_rounded),
                  onPressed: () async {
                    final text = inRamadan
                        ? 'رمضان مبارك — اليوم ${ar(hijri.day)} من رمضان ${ar(hijri.year)}'
                        : 'باقي ${ar(info.days)} يومًا على رمضان ${ar(ramadanYear)}';
                    await Clipboard.setData(ClipboardData(text: text));
                    if (context.mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(content: Text('تم النسخ')),
                      );
                    }
                  },
                ),
              ],
              title: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    'شهر رمضان المبارك',
                    style: tt.titleLarge?.copyWith(color: p.onGreen),
                  ),
                  Text(
                    'رمضان ${ar(ramadanYear)}',
                    style: tt.labelSmall?.copyWith(color: p.muted),
                  ),
                ],
              ),
            ),
            body: ListView(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 30),
              children: [
                _hero(context, p, tt, inRamadan, hijri, info),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: _timeCard(context, p, tt, 'الإفطار اليوم',
                          _clock(times.maghrib), Icons.wb_twilight_rounded),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: _timeCard(context, p, tt, 'السحور',
                          _clock(times.fajr), Icons.nightlight_round),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                _khatmaCard(context, p, tt, done),
                MaabSectionHeader(
                  title: 'أقسام رمضان',
                  trailing: Text(
                    'الكل',
                    style: tt.labelMedium?.copyWith(color: p.goldInk),
                  ),
                ),
                _grid(context, p, tt),
                const SizedBox(height: 14),
                _quote(context, p, tt),
                MaabSectionHeader(
                  title: 'أعمال تُستحب',
                  trailing: Text(
                    'المزيد',
                    style: tt.labelMedium?.copyWith(color: p.goldInk),
                  ),
                ),
                _deed(context, p, tt, Icons.fastfood_rounded, 'الصيام وقيام الليل',
                    'أفضل ما يُبدأ به الشهر'),
                const SizedBox(height: 10),
                _deed(context, p, tt, Icons.volunteer_activism_rounded,
                    'الصدقة وإفطار الصائم', 'أجر مضاعف في رمضان'),
                const SizedBox(height: 16),
                _reminderCard(context, p, tt, state),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _hero(BuildContext context, MaabPalette p, TextTheme tt,
      bool inRamadan, HijriDate hijri, ({int days, DateTime start}) info) {
    return Container(
      padding: const EdgeInsets.fromLTRB(20, 20, 20, 22),
      decoration: BoxDecoration(
        gradient: MaabGradients.cardGreen,
        borderRadius: BorderRadius.circular(MaabRadius.card),
        border: Border.all(color: p.gold.withValues(alpha: 0.30)),
      ),
      child: Column(
        children: [
          const Icon(Icons.nightlight_round,
              color: MaabColors.gold400, size: 32),
          const SizedBox(height: 4),
          Text(
            ar(inRamadan ? hijri.day : info.days),
            style: tt.headlineLarge?.copyWith(
              fontSize: 62,
              height: 1.15,
              color: p.onGreen,
            ),
          ),
          Text(
            inRamadan ? 'يومًا من رمضان' : 'يومًا على رمضان',
            style: tt.titleMedium?.copyWith(color: MaabColors.gold400),
          ),
          const SizedBox(height: 8),
          Text(
            inRamadan
                ? 'اليوم ${hijri.formatted}'
                : 'يبدأ ${_greg(info.start)} · تقديري',
            textAlign: TextAlign.center,
            style: tt.labelSmall?.copyWith(color: p.muted),
          ),
        ],
      ),
    );
  }

  Widget _timeCard(BuildContext context, MaabPalette p, TextTheme tt,
      String label, String value, IconData icon) {
    return MaabCard(
      padding: const EdgeInsets.fromLTRB(14, 14, 14, 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, size: 16, color: p.goldInk),
              const SizedBox(width: 6),
              Expanded(
                child: Text(label,
                    style: tt.labelMedium?.copyWith(color: p.muted)),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            value,
            style: tt.titleLarge?.copyWith(fontSize: 24, color: p.text),
          ),
        ],
      ),
    );
  }

  Widget _khatmaCard(
      BuildContext context, MaabPalette p, TextTheme tt, int done) {
    final active = done > 0;
    return MaabCard(
      onTap: () => Navigator.of(context).push(
        MaterialPageRoute(builder: (_) => const KhatmScreen()),
      ),
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.menu_book_rounded, size: 18, color: p.goldInk),
              const SizedBox(width: 8),
              Expanded(
                child: Text('ختمة القرآن',
                    style: tt.titleMedium?.copyWith(color: p.text)),
              ),
              Text(
                active ? 'الجزء ${ar(done.clamp(1, 30))} من ٣٠' : 'لم تبدأ',
                style: tt.labelSmall?.copyWith(color: p.muted),
              ),
            ],
          ),
          const SizedBox(height: 10),
          MaabProgressBar(value: done.clamp(0, 30) / 30),
          const SizedBox(height: 8),
          Text(
            active
                ? 'تابع أجزاءك · تتبّع تقدّمك قبل العيد'
                : 'ابدأ ختمة في رمضان · حدّد عدد الأيام وتابع أجزاءك',
            style: tt.labelSmall?.copyWith(color: p.muted),
          ),
        ],
      ),
    );
  }

  Widget _grid(BuildContext context, MaabPalette p, TextTheme tt) {
    final items = <({String label, IconData icon, Widget Function() page})>[
      (label: 'أذكار رمضان', icon: Icons.wb_sunny_rounded, page: () => const AdhkarScreen()),
      (label: 'الأدعية', icon: Icons.volunteer_activism_rounded, page: () => const DuasScreen()),
      (label: 'فتاوى الصيام', icon: Icons.help_outline_rounded, page: () => const FatwaScreen()),
      (label: 'جدول الختمة', icon: Icons.menu_book_rounded, page: () => const KhatmScreen()),
    ];
    return GridView.count(
      crossAxisCount: 2,
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      mainAxisSpacing: 12,
      crossAxisSpacing: 12,
      childAspectRatio: 1.95,
      children: [
        for (final it in items)
          MaabCard(
            onTap: () => Navigator.of(context)
                .push(MaterialPageRoute(builder: (_) => it.page())),
            padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
            child: Row(
              children: [
                MaabIconBox(icon: it.icon),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    it.label,
                    style: tt.titleSmall?.copyWith(color: p.text),
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }

  Widget _quote(BuildContext context, MaabPalette p, TextTheme tt) {
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 14),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(MaabRadius.card),
        border: Border.all(color: p.gold.withValues(alpha: 0.35)),
      ),
      child: Column(
        children: [
          Text(
            '«مَن صامَ رمضانَ إيمانًا واحتسابًا غُفِرَ له ما تقدّم من ذنبه»',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontFamily: 'Amiri',
              fontSize: 19,
              height: 1.8,
              color: MaabColors.gold400,
            ),
          ),
          const SizedBox(height: 6),
          Text('متفق عليه', style: tt.labelSmall?.copyWith(color: p.muted)),
        ],
      ),
    );
  }

  Widget _deed(BuildContext context, MaabPalette p, TextTheme tt,
      IconData icon, String title, String subtitle) {
    return MaabCard(
      padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
      child: Row(
        children: [
          MaabIconBox(icon: icon),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: tt.titleSmall?.copyWith(color: p.onGreen)),
                const SizedBox(height: 2),
                Text(subtitle,
                    style: tt.labelSmall?.copyWith(color: p.muted)),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _reminderCard(
      BuildContext context, MaabPalette p, TextTheme tt, AppState state) {
    return MaabCard(
      padding: const EdgeInsets.fromLTRB(14, 6, 8, 6),
      child: Row(
        children: [
          MaabIconBox(icon: Icons.notifications_active_rounded),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('تنبيه رمضان',
                    style: tt.titleSmall?.copyWith(color: p.onGreen)),
                Text(
                  'يوميًا الساعة ${state.reminderTime('ramadan', '16:30')}',
                  style: tt.labelSmall?.copyWith(color: p.muted),
                ),
              ],
            ),
          ),
          Switch(
            value: state.reminderOn('ramadan'),
            onChanged: (v) async {
              await state.setReminderOn('ramadan', v);
              if (v) await Reminders.i.requestPermissions();
              await Reminders.i.rescheduleAll(state);
            },
          ),
          IconButton(
            icon: Icon(Icons.tune_rounded, size: 20, color: p.goldInk),
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute(builder: (_) => const RemindersScreen()),
            ),
          ),
        ],
      ),
    );
  }
}

