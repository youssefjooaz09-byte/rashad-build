import 'dart:async';

import 'package:flutter/material.dart';

import '../../core/app_state.dart';
import '../../core/reminders.dart';
import '../../core/format.dart';
import '../../core/clock.dart';

import '../../data/prayer_times.dart';
import '../../theme/maab_theme.dart';
import '../../theme/maab_widgets.dart';
import 'place_picker.dart';
import 'qibla_screen.dart';

class PrayerScreen extends StatelessWidget {
  const PrayerScreen({super.key});

  @override
  Widget build(BuildContext context) => const _PrayerTicker();
}

/// الشاشة بتعيد بناء نفسها كل ثانية: العدّاد بينزل والصلاة القادمة بتتغيّر
/// لوحدها لما يعدّي وقت الصلاة والشاشة مفتوحة.
class _PrayerTicker extends StatefulWidget {
  const _PrayerTicker();

  @override
  State<_PrayerTicker> createState() => _PrayerTickerState();
}

class _PrayerTickerState extends State<_PrayerTicker> {
  Timer? _t;

  @override
  void initState() {
    super.initState();
    _t = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted) setState(() {});
    });
  }

  @override
  void dispose() {
    _t?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => const _PrayerBody();
}

class _PrayerBody extends StatelessWidget {
  const _PrayerBody();

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    final theme = Theme.of(context);
    final p = MaabTheme.paletteOf(context);
    final city = state.city;
    final now = appNow();
    final times = PrayerTimes.forDate(now, city);
    final next = PrayerTimes.nextFor(now, city);
    // بداية الفترة الحالية: آخر صلاة عدّت — بيها بنحسب حلقة العدّاد
    var prevTime = times.ordered.first.time;
    for (final p in times.ordered) {
      if (!p.time.isAfter(now)) prevTime = p.time;
    }

    final progress = () {
      final total = next.time.difference(prevTime).inSeconds;
      if (total <= 0) return 0.0;
      return (now.difference(prevTime).inSeconds / total).clamp(0.0, 1.0);
    }();
    final left = next.time.difference(now);
    final leftTxt =
        '${ar(left.inMinutes ~/ 60)}:${ar((left.inMinutes % 60).toString().padLeft(2, '0'))}';

    return Scaffold(
      backgroundColor: p.bg,
      body: ListView(
        padding: const EdgeInsets.fromLTRB(18, 10, 18, 26),
        children: [
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('أوقات الصلاة',
                  style: TextStyle(
                    fontFamily: MaabFonts.ui,
                    fontSize: 24,
                    fontWeight: FontWeight.w700,
                    color: p.text,
                  )),
              const SizedBox(height: 2),
              GestureDetector(
                onTap: () async {
                  final picked = await pickPlace(context);
                  if (picked != null) {
                    await state.setCity(picked);
                    await Reminders.i.rescheduleAll(state);
                  }
                },
                child: Text('${arabicDate(now)} · ${city.name}',
                    style: TextStyle(
                      fontFamily: MaabFonts.ui,
                      fontSize: 12,
                      color: p.muted,
                    )),
              ),
            ],
          ),
          const SizedBox(height: 10),
          MaabCard(
            hero: true,
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 8, vertical: 3),
                      decoration: BoxDecoration(
                        color: MaabColors.gold400.withValues(alpha: 0.2),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(Icons.notifications_active_rounded,
                              size: 12, color: MaabColors.gold400),
                          const SizedBox(width: 4),
                          Text('الصلاة القادمة',
                              style: TextStyle(
                                fontFamily: MaabFonts.ui,
                                fontSize: 10,
                                fontWeight: FontWeight.w600,
                                color: MaabColors.gold400,
                              )),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    MaabRing(
                      value: progress,
                      size: 86,
                      strokeWidth: 6,
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          // الوقت بيتكتب مرة واحدة بس، في السطر الذهبي تحت.
                          Text('بعد $leftTxt',
                              style: TextStyle(
                                fontFamily: MaabFonts.ui,
                                fontSize: 9,
                                color: MaabColors.onGreen
                                    .withValues(alpha: 0.8),
                              )),
                        ],
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(next.name,
                              style: const TextStyle(
                                fontFamily: MaabFonts.scripture,
                                fontSize: 28,
                                height: 1.15,
                                color: MaabColors.onGreen,
                              )),
                          const SizedBox(height: 2),
                          Text(
                              '${_sameDay(next.time, now) ? 'اليوم' : 'غدًا'} · ${arabicDate(next.time)}',
                              style: TextStyle(
                                fontFamily: MaabFonts.ui,
                                fontSize: 11,
                                color: MaabColors.onGreen
                                    .withValues(alpha: 0.78),
                              )),
                          const SizedBox(height: 6),
                          Text(clockText(next.time),
                              style: const TextStyle(
                                fontFamily: MaabFonts.ui,
                                fontSize: 18,
                                fontWeight: FontWeight.w700,
                                color: MaabColors.gold400,
                              )),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Row(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 8, vertical: 3),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(
                            color: MaabColors.gold400.withValues(alpha: 0.9)),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(Icons.notifications_active_rounded,
                              size: 11, color: MaabColors.gold400),
                          const SizedBox(width: 4),
                          Text('تنبيه قبل ١٠ دقائق مفعل',
                              style: TextStyle(
                                fontFamily: MaabFonts.ui,
                                fontSize: 9.5,
                                fontWeight: FontWeight.w600,
                                color: MaabColors.gold400,
                              )),
                        ],
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          Container(
            decoration: BoxDecoration(
              color: p.surface,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: p.border),
            ),
            clipBehavior: Clip.antiAlias,
            child: Column(
              children: [
                for (final pr in times.ordered) ...[
                  Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 16, vertical: 13),
                    // الصف الذهبي بيشيل حبر غامق: النصّ الكريمي على الذهبي
                    // كان ١.٤٥:١، والحبر green900 عليه ٧.٨٥:١.
                    // المقارنة بالوقت نفسه مش بالاسم: بعد العشاء «الفجر»
                    // القادم بتاع بكرة، فالصف بتاع النهاردة ما يتعلّمش غلط.
                    color: pr.time == next.time
                        ? MaabColors.gold400
                        : null,
                    child: Row(
                      children: [
                        Text(
                          pr.name,
                          style: TextStyle(
                            fontFamily: MaabFonts.ui,
                            fontSize: 16,
                            fontWeight: pr.time == next.time
                                ? FontWeight.w700
                                : FontWeight.w600,
                            color: pr.time == next.time
                                ? MaabColors.green900
                                : p.text,
                          ),
                        ),
                        if (pr.time == next.time) ...[
                          const SizedBox(width: 6),
                          Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 6, vertical: 1),
                            decoration: BoxDecoration(
                              color: p.surface,
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Text('القادمة',
                                style: TextStyle(
                                  fontFamily: MaabFonts.ui,
                                  fontSize: 9.5,
                                  fontWeight: FontWeight.w700,
                                  color: p.goldInk,
                                )),
                          ),
                        ],
                        const Spacer(),
                        Text(
                          clockText(pr.time),
                          textDirection: TextDirection.rtl,
                          style: TextStyle(
                            fontFamily: MaabFonts.ui,
                            fontSize: 17,
                            fontWeight: FontWeight.w700,
                            color: pr.time == next.time
                                ? MaabColors.green900
                                : p.text,
                          ),
                        ),
                      ],
                    ),
                  ),
                  if (pr != times.ordered.last)
                    Divider(height: 1, thickness: 1, color: p.border),
                ],
              ],
            ),
          ),
          const SizedBox(height: 10),
          _QiblaCard(city: city),
          const SizedBox(height: 14),
          Text('الأيام القادمة', style: theme.textTheme.titleMedium),
          const SizedBox(height: 8),
          _Upcoming(city: city, from: now),
          const SizedBox(height: 10),
          Text(
            'الطريقة: ${state.calcMethod.label}. العصر: ${state.madhab == Madhab.hanafi ? 'حنفي (مثلان)' : 'مثل الشيء'}. تُحسب داخل التطبيق بدون إنترنت بتوقيت المدينة المختارة مع التوقيت الصيفي. المواقيت تقديرية وقد تختلف دقيقة أو دقيقتين عن تقويم مسجدك، فاعتمد على الجهة الرسمية في بلدك. يمكن تغيير الطريقة والتعديل اليدوي من زر الإعدادات أعلاه.',
            style: theme.textTheme.bodySmall,
          ),
        ],
      ),
    );
  }
}

String clockText(DateTime t) {
  final h12 = t.hour % 12 == 0 ? 12 : t.hour % 12;
  final suffix = t.hour < 12 ? 'ص' : 'م';
  return '${ar(h12)}:${ar(t.minute.toString().padLeft(2, '0'))} $suffix';
}

class _Countdown extends StatefulWidget {
  const _Countdown({required this.target, required this.start});
  final DateTime target;
  final DateTime start;
  @override
  State<_Countdown> createState() => _CountdownState();
}

class _CountdownState extends State<_Countdown> {
  Timer? _t;
  @override
  void initState() {
    super.initState();
    _t = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted) setState(() {});
    });
  }

  @override
  void dispose() {
    _t?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    var d = widget.target.difference(appNow());
    if (d.isNegative) d = Duration.zero;
    final total = widget.target.difference(widget.start).inSeconds;
    final left = d.inSeconds;
    final progress =
        total <= 0 ? 0.0 : (1 - left / total).clamp(0.0, 1.0).toDouble();
    return Row(
      children: [
        MaabRing(
          value: progress,
          size: 76,
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: FittedBox(
              child: Text(
                clock(d),
                style: const TextStyle(
                  fontFamily: MaabFonts.ui,
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                  color: MaabColors.onGreen,
                ),
              ),
            ),
          ),
        ),
        const SizedBox(width: 14),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('وقتها',
                  style: Theme.of(context).textTheme.labelSmall?.copyWith(
                      color: MaabColors.gold400)),
              const SizedBox(height: 2),
              Text(
                nextName(context),
                style: Theme.of(context).textTheme.titleLarge?.copyWith(
                    color: MaabColors.onGreen, fontWeight: FontWeight.w700),
              ),
            ],
          ),
        ),
      ],
    );
  }

  String nextName(BuildContext context) => clockText(widget.target);
}

class _Upcoming extends StatelessWidget {
  const _Upcoming({required this.city, required this.from});
  final City city;
  final DateTime from;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final p = MaabTheme.paletteOf(context);
    final days = <Widget>[];
    for (var i = 1; i <= 7; i++) {
      final date = DateTime(from.year, from.month, from.day + i);
      final t = PrayerTimes.forDate(date, city);
      days.add(MaabCard(
        margin: const EdgeInsets.only(bottom: 6),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(arabicDate(date), style: theme.textTheme.labelMedium?.copyWith(color: p.goldInk)),
            const SizedBox(height: 4),
            Wrap(
              spacing: 12,
              runSpacing: 2,
              children: [
                for (final pr in t.ordered) Text('${pr.name} ${clockText(pr.time)}', style: theme.textTheme.labelSmall),
              ],
            ),
          ],
        ),
      ));
    }
    return Column(children: days);
  }
}

String _qiblaDir(double bearing) {
  const names = ['الشمال', 'الشمال الشرقي', 'الشرق', 'الجنوب الشرقي', 'الجنوب', 'الجنوب الغربي', 'الغرب', 'الشمال الغربي'];
  final i = (((bearing % 360) + 22.5) ~/ 45) % 8;
  return names[i];
}

class _QiblaCard extends StatelessWidget {
  const _QiblaCard({required this.city});
  final City city;

  @override
  Widget build(BuildContext context) {
    final p = MaabTheme.paletteOf(context);
    final theme = Theme.of(context);
    final bearing = PrayerTimes.qiblaBearing(city);
    return MaabCard(
      onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const QiblaScreen())),
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
      child: Row(
        children: [
          Container(
            width: 46,
            height: 46,
            decoration: BoxDecoration(color: p.surfaceAlt, shape: BoxShape.circle),
            child: Icon(Icons.explore_rounded, color: p.goldInk),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('اتجاه القبلة', style: theme.textTheme.titleMedium),
                const SizedBox(height: 2),
                Text('${ar(bearing.round())}° · ${_qiblaDir(bearing)} من الشمال',
                    style: theme.textTheme.bodySmall),
              ],
            ),
          ),
          Icon(Icons.chevron_right_rounded, color: p.muted),
        ],
      ),
    );
  }
}

/// شريط سفلي بأربع وجهات زي شاشة المرجع: الرئيسية، أوقات الصلاة، الأذكار، الإعدادات.

/// نفس اليوم؟ (لتمييز صلاة بكرة في الكارت).
bool _sameDay(DateTime a, DateTime b) =>
    a.year == b.year && a.month == b.month && a.day == b.day;
