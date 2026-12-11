import 'package:flutter/material.dart';

import '../../core/format.dart';
import '../../data/hijri.dart';
import '../../theme/maab_theme.dart';
import '../../theme/maab_widgets.dart';

/// التقويم الهجري — بطاقة شهر كاملة حسب التصميم المعتمد: شبكة ٧ أعمدة،
/// اليوم بذهب، وتنقّل بين الشهور بالسهمين.
class HijriScreen extends StatefulWidget {
  const HijriScreen({super.key});

  static const weekdays = ['سبت', 'أحد', 'اثن', 'ثلا', 'أرب', 'خمي', 'جمع'];

  @override
  State<HijriScreen> createState() => _HijriScreenState();
}

class _HijriScreenState extends State<HijriScreen> {
  int _offset = 0;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final p = MaabTheme.paletteOf(context);
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);

    // الشهر المعروض: بنتحرّك ٣٠ يوم لكل شهر ونجمع أيام الشهر الهجري نفسه.
    final probe = today.add(Duration(days: _offset * 30));
    final target = HijriDate.fromGregorian(probe);
    final days = <DateTime>[];
    for (var i = -40; i <= 40; i++) {
      final d = probe.add(Duration(days: i));
      final h = HijriDate.fromGregorian(d);
      if (h.year == target.year && h.month == target.month) days.add(d);
    }
    final first = days.isEmpty ? probe : days.first;
    // DateTime.weekday: الاثنين=1 … الأحد=7، والشبكة تبدأ بالسبت،
    // فعمود السبت = 0 والجمعة = 6.
    final leading = (first.weekday + 1) % 7;

    return Scaffold(
      appBar: AppBar(
        title: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text('التقويم الهجري'),
            Text('المناسبات والأشهر',
                style: theme.textTheme.labelSmall?.copyWith(color: p.muted)),
          ],
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(18, 8, 18, 28),
        children: [
          MaabCard(
            padding: const EdgeInsets.fromLTRB(12, 12, 12, 16),
            child: Column(
              children: [
                Row(
                  children: [
                    _NavButton(
                      // في RTL الـchevron بيتعكس: left بيترسم يمين = الشهر اللي فات.
                      icon: Icons.chevron_left_rounded,
                      onTap: () => setState(() => _offset--),
                    ),
                    Expanded(
                      child: Column(
                        children: [
                          Text('${target.monthName} ${ar(target.year)} هـ',
                              style: theme.textTheme.titleLarge
                                  ?.copyWith(fontWeight: FontWeight.w700)),
                          Text(
                            arabicDate(first),
                            style: theme.textTheme.labelSmall
                                ?.copyWith(color: p.muted),
                          ),
                        ],
                      ),
                    ),
                    _NavButton(
                      icon: Icons.chevron_right_rounded,
                      onTap: () => setState(() => _offset++),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    for (final w in HijriScreen.weekdays)
                      Expanded(
                        child: Center(
                          child: Text(w,
                              style: theme.textTheme.labelSmall
                                  ?.copyWith(fontSize: 10, color: p.muted)),
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 6),
                GridView.count(
                  crossAxisCount: 7,
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  mainAxisSpacing: 2,
                  crossAxisSpacing: 2,
                  children: [
                    for (var i = 0; i < leading; i++) const SizedBox.shrink(),
                    for (final d in days)
                      Builder(builder: (context) {
                        final h = HijriDate.fromGregorian(d);
                        final isToday = d == today;
                        return Container(
                          margin: const EdgeInsets.all(1.5),
                          decoration: BoxDecoration(
                            color: isToday ? MaabColors.gold500 : null,
                            borderRadius: BorderRadius.circular(10),
                          ),
                          alignment: Alignment.center,
                          child: Text(
                            ar(h.day),
                            style: theme.textTheme.bodyMedium?.copyWith(
                              fontSize: 13,
                              color: isToday ? MaabColors.green900 : p.text,
                              fontWeight:
                                  isToday ? FontWeight.w700 : FontWeight.w400,
                            ),
                          ),
                        );
                      }),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          MaabSectionHeader(
            title: 'أشهر السنة',
            padding: const EdgeInsets.fromLTRB(4, 0, 4, 10),
          ),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (var m = 1; m <= 12; m++)
                MaabChip(
                  label: _monthName(m),
                  selected: m == target.month,
                  onTap: () => setState(() => _offset += m - target.month),
                ),
            ],
          ),
          const SizedBox(height: 16),
          Text(
            'التاريخ الهجري محسوب داخل التطبيق بالتقويم الحسابي، وقد يفرق يومًا عن التقويم الرسمي المعتمد على رؤية الهلال في بلدك.',
            style: theme.textTheme.bodySmall?.copyWith(color: p.muted),
          ),
        ],
      ),
    );
  }

  static String _monthName(int m) {
    // الأسماء من نفس محرّك التاريخ في التطبيق
    final ref = HijriDate(1447, m, 1);
    return ref.monthName;
  }
}

class _NavButton extends StatelessWidget {
  const _NavButton({required this.icon, required this.onTap});
  final IconData icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final p = MaabTheme.paletteOf(context);
    return InkResponse(
      onTap: onTap,
      radius: 22,
      child: Container(
        width: 36,
        height: 36,
        decoration: BoxDecoration(
          color: p.surfaceAlt,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: p.border),
        ),
        child: Icon(icon, size: 18, color: p.text2),
      ),
    );
  }
}

