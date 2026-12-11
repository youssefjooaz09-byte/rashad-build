import 'package:flutter/material.dart';

import '../../core/app_state.dart';
import '../../core/format.dart';
import '../../data/hijri.dart';
import '../../data/prayer_times.dart';
import '../../theme/maab_theme.dart';
import '../home/site_hero.dart';
import '../more/site_page.dart';

/// «مواقيت الصلاة» بنفس صفحة الموقع: الملاحظة، اختيار المدينة، اختيار طريقة
/// الحساب، سطر المدينة والتاريخ والتوقيت، وستّة مواقيت.
class SiteSalahScreen extends StatefulWidget {
  const SiteSalahScreen({super.key});

  @override
  State<SiteSalahScreen> createState() => _SiteSalahScreenState();
}

class _SiteSalahScreenState extends State<SiteSalahScreen> {
  static const _cities = <String, List<double>>{
    'القاهرة': [30.0444, 31.2357],
    'الإسكندرية': [31.2001, 29.9187],
    'مكة المكرمة': [21.4225, 39.8262],
    'المدينة المنورة': [24.4672, 39.6111],
    'الرياض': [24.7136, 46.6753],
    'إسطنبول': [41.0082, 28.9784],
    'لندن': [51.5074, -0.1278],
  };

  /// نفس ترتيب طرق الحساب في صفحة الموقع.
  static const _methods = <String, CalcMethod>{
    'الهيئة المصرية العامة للمساحة': CalcMethod.egyptian,
    'جامعة أم القرى، مكة': CalcMethod.ummAlQura,
    'الجمعية الإسلامية لأمريكا الشمالية (ISNA)': CalcMethod.isna,
    'رابطة العالم الإسلامي': CalcMethod.mwl,
    'جامعة العلوم الإسلامية، كراتشي': CalcMethod.karachi,
  };

  String _city = 'القاهرة';
  String _method = 'الهيئة المصرية العامة للمساحة';

  bool _seeded = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_seeded) return;
    _seeded = true;
    final c = AppScope.of(context).city;
    if (_cities.containsKey(c.name)) _city = c.name;
  }

  @override
  Widget build(BuildContext context) {
    final p = MaabTheme.paletteOf(context);
    final coords = _cities[_city]!;
    final city = City(_city, '', coords[0], coords[1]);
    final now = DateTime.now();
    final t = PrayerTimes.forDate(now, city, method: _methods[_method]);
    final h = HijriDate.fromGregorian(now);
    final rows = <(String, DateTime)>[
      ('الفجر', t.fajr),
      ('الشروق', t.sunrise),
      ('الظهر', t.dhuhr),
      ('العصر', t.asr),
      ('المغرب', t.maghrib),
      ('العشاء', t.isha),
    ];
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
                      const SiteCrumbs(current: 'مواقيت الصلاة'),
                      const SiteSecTitle('مواقيت الصلاة'),
                      const SiteNoticeCard(
                        'المواقيت من واجهة AlAdhan البرمجية (api.aladhan.com) حسب '
                        'الإحداثيات وطريقة الحساب المختارة. هي مرجع عام وقد تختلف دقائق '
                        'عن تقويم مسجدك المحلي؛ اعتمد على الجهة الرسمية في بلدك.',
                      ),
                      const SizedBox(height: 12),
                      _picker(p, _city, _cities.keys.toList(),
                          (v) => setState(() => _city = v)),
                      const SizedBox(height: 10),
                      _picker(p, _method, _methods.keys.toList(),
                          (v) => setState(() => _method = v)),
                      const SizedBox(height: 14),
                      Text(
                        '$_city · ${ar(now.day)} ${_gMonth(now.month)} ${ar(now.year)} · '
                        '${ar(h.day)} ${h.monthName} ${ar(h.year)}هـ · '
                        'التوقيت: ${_tzLabel(city)}',
                        style: TextStyle(
                          fontFamily: MaabFonts.ui,
                          fontSize: 13.5,
                          color: p.muted,
                        ),
                      ),
                      const SizedBox(height: 10),
                      for (final r in rows) ...[
                        _row(p, r.$1, r.$2, now),
                        const SizedBox(height: 8),
                      ],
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

  String _gMonth(int m) => const [
        'يناير', 'فبراير', 'مارس', 'أبريل', 'مايو', 'يونيو',
        'يوليو', 'أغسطس', 'سبتمبر', 'أكتوبر', 'نوفمبر', 'ديسمبر',
      ][m - 1];

  String _tzLabel(City c) {
    switch (_city) {
      case 'لندن':
        return 'Europe/London';
      case 'إسطنبول':
        return 'Europe/Istanbul';
      default:
        return 'Africa/Cairo';
    }
  }

  Widget _picker(MaabPalette p, String value, List<String> items,
          ValueChanged<String> onPick) =>
      Container(
        padding: const EdgeInsets.symmetric(horizontal: 12),
        decoration: BoxDecoration(
          color: p.surface,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: p.border),
        ),
        child: DropdownButtonHideUnderline(
          child: DropdownButton<String>(
            value: value,
            isExpanded: true,
            dropdownColor: p.surface,
            style: TextStyle(
              fontFamily: MaabFonts.ui,
              fontSize: 13.33,
              color: p.text,
            ),
            items: [
              for (final i in items)
                DropdownMenuItem<String>(value: i, child: Text(i)),
            ],
            onChanged: (v) {
              if (v != null) onPick(v);
            },
          ),
        ),
      );

  Widget _row(MaabPalette p, String name, DateTime at, DateTime now) {
    final passed = at.isBefore(now);
    final hm = '${ar(at.hour % 12 == 0 ? 12 : at.hour % 12)}:'
        '${ar(at.minute.toString().padLeft(2, '0'))} '
        '${at.hour < 12 ? 'ص' : 'م'}';
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: p.surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: p.border),
      ),
      child: Row(
        children: [
          Expanded(
            child: Text(
              name,
              style: TextStyle(
                fontFamily: MaabFonts.heading,
                fontSize: 15,
                fontWeight: FontWeight.w700,
                color: passed ? p.muted : p.text,
              ),
            ),
          ),
          Text(
            hm,
            style: TextStyle(
              fontFamily: MaabFonts.ui,
              fontSize: 15,
              color: passed ? p.muted : p.goldInk,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}
