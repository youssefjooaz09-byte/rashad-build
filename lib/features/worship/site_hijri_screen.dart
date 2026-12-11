import 'package:flutter/material.dart';

import '../../core/format.dart';
import '../../data/hijri.dart';
import '../../theme/maab_theme.dart';
import '../home/site_hero.dart';
import '../more/site_page.dart';

/// «التقويم الهجري» بنفس صفحة الموقع: اليوم، ملاحظة أم القرى، تنقّل الشهور،
/// وشبكة أيام الأسبوع بالهجري تحت كل يوم ميلادي.
class SiteHijriScreen extends StatefulWidget {
  const SiteHijriScreen({super.key});

  @override
  State<SiteHijriScreen> createState() => _SiteHijriScreenState();
}

class _SiteHijriScreenState extends State<SiteHijriScreen> {
  late DateTime _month = DateTime(DateTime.now().year, DateTime.now().month);

  static const _weekdays = ['أحد', 'اثنين', 'ثلاثاء', 'أربعاء', 'خميس', 'جمعة', 'سبت'];
  static const _gMonths = [
    'يناير', 'فبراير', 'مارس', 'أبريل', 'مايو', 'يونيو',
    'يوليو', 'أغسطس', 'سبتمبر', 'أكتوبر', 'نوفمبر', 'ديسمبر',
  ];

  void _shift(int delta) {
    setState(() => _month = DateTime(_month.year, _month.month + delta));
  }

  @override
  Widget build(BuildContext context) {
    final p = MaabTheme.paletteOf(context);
    final now = DateTime.now();
    final today = HijriDate.fromGregorian(now);
    final first = DateTime(_month.year, _month.month, 1);
    final days = DateTime(_month.year, _month.month + 1, 0).day;
    // الموقع يبدأ الأسبوع من الأحد، والـDateTime.weekday: الاثنين = ١.
    final lead = first.weekday % 7;
    return Scaffold(
      backgroundColor: p.bg,
      body: Stack(
        children: [
          const SitePageBackdrop(),
          SafeArea(
            bottom: false,
            child: ListView(
              padding: EdgeInsets.only(
                bottom: MediaQuery.of(context).padding.bottom +
                    MaabSize.navBar +
                    24,
              ),
              children: [
                const SiteHeader(),
                Padding(
                  padding: const EdgeInsets.fromLTRB(18, 18, 18, 0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      const SiteCrumbs(current: 'التقويم الهجري'),
                      const SiteSecTitle('التقويم الهجري'),
                      _todayCard(p, today, now),
                      const SizedBox(height: 10),
                      const SiteNoticeCard(
                        'التحويل بتقويم أم القرى عبر واجهة Intl في المتصفح. '
                        'بدايات الشهور الفعلية تعتمد على رؤية الهلال وقد تختلف يومًا '
                        'عن هذا الحساب، فتأكد من الجهة الرسمية في بلدك لرمضان والأعياد.',
                      ),
                      const SizedBox(height: 12),
                      Row(
                        children: [
                          _navBtn(p, '›', () => _shift(-1)),
                          Expanded(
                            child: Center(
                              child: Text(
                                '${_gMonths[_month.month - 1]} ${ar(_month.year)}',
                                style: TextStyle(
                                  fontFamily: MaabFonts.heading,
                                  fontSize: 16,
                                  fontWeight: FontWeight.w700,
                                  color: p.text,
                                ),
                              ),
                            ),
                          ),
                          _navBtn(p, '‹', () => _shift(1)),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Row(
                        children: [
                          for (final w in _weekdays)
                            Expanded(
                              child: Center(
                                child: Text(
                                  w,
                                  style: TextStyle(
                                    fontFamily: MaabFonts.ui,
                                    fontSize: 12.5,
                                    color: p.muted,
                                  ),
                                ),
                              ),
                            ),
                        ],
                      ),
                      const SizedBox(height: 4),
                      _grid(p, lead, days, now),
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

  Widget _todayCard(MaabPalette p, HijriDate today, DateTime now) => Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: p.surface,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: p.border),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'اليوم',
              style: TextStyle(
                fontFamily: MaabFonts.ui,
                fontSize: 13.12,
                color: p.muted,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              '${ar(today.day)} ${today.monthName} ${ar(today.year)} هـ',
              style: TextStyle(
                fontFamily: MaabFonts.scripture,
                fontSize: 26,
                height: 1.6,
                fontWeight: FontWeight.w700,
                color: p.goldInk,
              ),
            ),
            Text(
              '${_weekdays[now.weekday % 7]}، ${ar(now.day)} ${_gMonths[now.month - 1]} ${ar(now.year)}',
              style: TextStyle(
                fontFamily: MaabFonts.ui,
                fontSize: 14.4,
                color: p.text,
              ),
            ),
          ],
        ),
      );

  Widget _navBtn(MaabPalette p, String glyph, VoidCallback onTap) =>
      GestureDetector(
        onTap: onTap,
        child: Container(
          width: 44,
          height: 44,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: p.surface,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: p.border),
          ),
          child: Text(
            glyph,
            style: TextStyle(fontSize: 18, color: p.goldInk),
          ),
        ),
      );

  Widget _grid(MaabPalette p, int lead, int days, DateTime now) {
    final cells = <Widget>[];
    for (var i = 0; i < lead; i++) {
      cells.add(const SizedBox.shrink());
    }
    for (var d = 1; d <= days; d++) {
      final date = DateTime(_month.year, _month.month, d);
      final h = HijriDate.fromGregorian(date);
      final isToday = date.year == now.year &&
          date.month == now.month &&
          date.day == now.day;
      cells.add(Container(
        height: 58,
        margin: const EdgeInsets.all(2),
        decoration: BoxDecoration(
          color: isToday ? p.goldInk : p.surface,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: isToday ? p.goldInk : p.border),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(
              ar(d),
              style: TextStyle(
                fontFamily: MaabFonts.ui,
                fontSize: 13.5,
                fontWeight: FontWeight.w700,
                color: isToday ? p.bg : p.text,
              ),
            ),
            Text(
              '${ar(h.day)} ${h.monthName}',
              style: TextStyle(
                fontFamily: MaabFonts.ui,
                fontSize: 10.5,
                color: isToday ? p.bg : p.muted,
              ),
            ),
          ],
        ),
      ));
    }
    return GridView.count(
      crossAxisCount: 7,
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      childAspectRatio: 0.72,
      children: cells,
    );
  }
}
