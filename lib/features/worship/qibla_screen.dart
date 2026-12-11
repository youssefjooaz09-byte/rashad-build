import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:sensors_plus/sensors_plus.dart';

import '../../core/app_state.dart';
import '../../core/format.dart';
import '../../core/reminders.dart';
import '../../data/prayer_times.dart';
import '../../theme/maab_theme.dart';
import '../../theme/maab_widgets.dart';
import 'place_picker.dart';

/// إحداثيات الكعبة — بتُستخدم لحساب المسافة فقط.
const _kaabaLat = 21.4225;
const _kaabaLon = 39.8262;

String _dirLabel(double bearing) {
  const names = [
    'شمال', 'شمال شرق', 'شرق', 'جنوب شرق',
    'جنوب', 'جنوب غرب', 'غرب', 'شمال غرب',
  ];
  final i = (((bearing % 360) + 22.5) ~/ 45) % 8;
  return names[i];
}

double _distanceKm(double lat, double lon) {
  const r = 6371.0;
  final dLat = (lat - _kaabaLat) * math.pi / 180;
  final dLon = (lon - _kaabaLon) * math.pi / 180;
  final a = math.sin(dLat / 2) * math.sin(dLat / 2) +
      math.cos(_kaabaLat * math.pi / 180) *
          math.cos(lat * math.pi / 180) *
          math.sin(dLon / 2) *
          math.sin(dLon / 2);
  return 2 * r * math.atan2(math.sqrt(a), math.sqrt(1 - a));
}

class QiblaScreen extends StatefulWidget {
  const QiblaScreen({super.key});

  @override
  State<QiblaScreen> createState() => _QiblaScreenState();
}

class _QiblaScreenState extends State<QiblaScreen> {
  StreamSubscription<AccelerometerEvent>? _accSub;
  StreamSubscription<MagnetometerEvent>? _magSub;
  AccelerometerEvent? _acc;
  MagnetometerEvent? _mag;
  double? _heading;
  bool _noSensors = false;

  @override
  void initState() {
    super.initState();
    // جهاز من غير حساسات (أو حساس مقفول) ما يكسرش الشاشة: بنقول للمستخدم
    // إن البوصلة مش متاحة بدل ما الشاشة ترمي استثناء.
    try {
      _accSub = accelerometerEventStream()
          .listen((e) => _update(acc: e), onError: (_) => _sensorsMissing());
      _magSub = magnetometerEventStream()
          .listen((e) => _update(mag: e), onError: (_) => _sensorsMissing());
    } catch (_) {
      _sensorsMissing();
    }
  }

  void _sensorsMissing() {
    if (!mounted || _noSensors) return;
    setState(() => _noSensors = true);
  }

  void _update({AccelerometerEvent? acc, MagnetometerEvent? mag}) {
    if (acc != null) _acc = acc;
    if (mag != null) _mag = mag;
    final a = _acc;
    final m = _mag;
    if (a == null || m == null) return;
    final roll = math.atan2(a.y, a.z);
    final pitch = math.atan2(-a.x, math.sqrt(a.y * a.y + a.z * a.z));
    final xh = m.x * math.cos(pitch) + m.z * math.sin(pitch);
    final yh = m.x * math.sin(roll) * math.sin(pitch) +
        m.y * math.cos(roll) -
        m.z * math.sin(roll) * math.cos(pitch);
    var heading = math.atan2(yh, xh) * 180 / math.pi;
    if (heading < 0) heading += 360;
    if (!mounted) return;
    final prev = _heading;
    if (prev != null && (prev - heading).abs() < 1.0) return;
    setState(() => _heading = heading);
  }

  @override
  void dispose() {
    _accSub?.cancel();
    _magSub?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    final city = state.city;
    final bearing = PrayerTimes.qiblaBearing(city);
    final heading = _heading;
    final needle = heading == null ? bearing : bearing - heading;
    final km = _distanceKm(city.lat, city.lon);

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
                icon: const Icon(Icons.arrow_back_rounded),
                onPressed: () => Navigator.of(context).maybePop(),
              ),
              actions: [
                IconButton(
                  icon: const Icon(Icons.help_outline_rounded),
                  onPressed: () => _tips(context, p, tt),
                ),
              ],
              title: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Text('اتجاه القبلة'),
                  Text('الكعبة · ${city.name}',
                      style: tt.labelSmall?.copyWith(color: p.muted)),
                ],
              ),
            ),
            body: ListView(
              padding: const EdgeInsets.fromLTRB(20, 6, 20, 28),
              children: [
                Center(
                  child: LayoutBuilder(
                    builder: (context, c) {
                      final side = math.min(360.0, c.maxWidth);
                      return SizedBox(
                        width: side,
                        height: side,
                        child: CustomPaint(
                          painter: _CompassPainter(
                            needleAngle: needle,
                            gold: MaabColors.gold400,
                            ink: p.onGreen,
                            muted: p.muted,
                          ),
                        ),
                      );
                    },
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  heading == null
                      ? (_noSensors
                          ? 'البوصلة مش متاحة على الجهاز ده (مفيش حساس اتجاه). الرقم محسوب من إحداثيات مدينتك.'
                          : 'وجّه أعلى الهاتف نحو الشمال، واتبع السهم الذهبي.')
                      : 'اتجاه الهاتف الآن ${ar(heading.round())}° — اتجه نحو السهم الذهبي.',
                  textAlign: TextAlign.center,
                  style: tt.labelSmall?.copyWith(color: p.muted),
                ),
                const SizedBox(height: 14),
                MaabCard(
                  padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
                  child: Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text('زاوية القبلة',
                                style: tt.labelSmall?.copyWith(color: p.muted)),
                            const SizedBox(height: 4),
                            Text(
                              ar(bearing.round()),
                              style: tt.displaySmall?.copyWith(
                                  fontSize: 34, color: p.onGreen),
                            ),
                            Text('درجة من الشمال · ${_dirLabel(bearing)}',
                                style:
                                    tt.labelSmall?.copyWith(color: p.muted)),
                          ],
                        ),
                      ),
                      Container(width: 1, height: 58, color: p.border),
                      const SizedBox(width: 16),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text('المسافة إلى الكعبة',
                                style: tt.labelSmall?.copyWith(color: p.muted)),
                            const SizedBox(height: 4),
                            FittedBox(
                              fit: BoxFit.scaleDown,
                              alignment: AlignmentDirectional.centerStart,
                              child: Row(
                                crossAxisAlignment: CrossAxisAlignment.baseline,
                                textBaseline: TextBaseline.alphabetic,
                                children: [
                                  Text(
                                    ar(km.round()),
                                    style: tt.displaySmall?.copyWith(
                                        fontSize: 34, color: p.onGreen),
                                  ),
                                  const SizedBox(width: 4),
                                  Text('كم',
                                      style: tt.labelMedium
                                          ?.copyWith(color: p.goldInk)),
                                ],
                              ),
                            ),
                            Text('اتجاه ثابت',
                                style:
                                    tt.labelSmall?.copyWith(color: p.muted)),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 10),
                MaabCard(
                  onTap: () async {
                    final picked = await pickPlace(context);
                    if (picked != null) {
                      await state.setCity(picked);
                      await Reminders.i.rescheduleAll(state);
                    }
                  },
                  padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
                  child: Row(
                    children: [
                      const MaabIconBox(icon: Icons.place_rounded),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text('${city.name}، ${city.country}',
                                style: tt.titleSmall
                                    ?.copyWith(color: p.onGreen)),
                            const SizedBox(height: 2),
                            Text(
                              'خط العرض ${ar(city.lat.toStringAsFixed(2))} · خط الطول ${ar(city.lon.toStringAsFixed(2))}',
                              style:
                                  tt.labelSmall?.copyWith(color: p.muted),
                            ),
                          ],
                        ),
                      ),
                      Icon(Icons.my_location_rounded,
                          size: 18, color: p.goldInk),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Container(
                      width: 52,
                      height: 52,
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: p.border),
                      ),
                      child: Icon(Icons.explore_outlined, color: p.goldInk),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: MaabGoldButton(
                        label: 'معايرة البوصلة',
                        icon: Icons.explore_rounded,
                        expand: true,
                        onTap: () => _calibrate(context, p),
                      ),
                    ),
                  ],
                ),
                MaabSectionHeader(title: 'كيف تضبط القبلة'),
                MaabCard(
                  padding: const EdgeInsets.fromLTRB(14, 6, 14, 6),
                  child: Column(
                    children: [
                      _tip(p, tt, Icons.smartphone_rounded,
                          'ضع الهاتف أفقيًا بعيدًا عن المعادن'),
                      _tip(p, tt, Icons.threesixty_rounded,
                          'حرّك الهاتف على شكل ٨ للمعايرة'),
                      _tip(p, tt, Icons.navigation_rounded,
                          'اتبع السهم الذهبي حتى يشير إلى الكعبة'),
                    ],
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _tip(MaabPalette p, TextTheme tt, IconData icon, String text) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        children: [
          MaabIconBox(icon: icon, size: 32),
          const SizedBox(width: 10),
          Expanded(
            child: Text(text,
                style: tt.bodyMedium?.copyWith(color: p.onGreen)),
          ),
        ],
      ),
    );
  }

  void _calibrate(BuildContext context, MaabPalette p) {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('حرّك الهاتف على شكل رقم ٨ بعيدًا عن المعادن والشواحن.'),
      ),
    );
  }

  void _tips(BuildContext context, MaabPalette p, TextTheme tt) {
    showDialog<void>(
      context: context,
      builder: (d) => AlertDialog(
        title: const Text('عن القبلة'),
        content: Text(
          'الزاوية محسوبة من إحداثيات مدينتك إلى الكعبة، وهي المرجع الأدق. '
          'البوصلة تقرأ حساسات الهاتف وقد تنحرف قرب المعادن أو الشواحن؛ '
          'حرّك الهاتف على شكل ٨ للمعايرة. داخل المسجد اتبع المحراب.',
          style: tt.bodyMedium?.copyWith(height: 1.9),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(d).pop(),
            child: const Text('تمام'),
          ),
        ],
      ),
    );
  }
}

class _CompassPainter extends CustomPainter {
  _CompassPainter({
    required this.needleAngle,
    required this.gold,
    required this.ink,
    required this.muted,
  });

  final double needleAngle;
  final Color gold;
  final Color ink;
  final Color muted;

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = math.min(size.width, size.height) / 2 - 4;

    // الحلقة الخارجية والداخلية
    final ring = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.2
      ..color = gold.withValues(alpha: 0.55);
    canvas.drawCircle(center, radius, ring);
    canvas.drawCircle(center, radius * 0.84, ring..color = gold.withValues(alpha: 0.22));

    // شرطات الاتجاهات: كل ٥ درجات، وطويلة كل ١٥
    for (var i = 0; i < 72; i++) {
      final deg = i * 5.0;
      final angle = deg * math.pi / 180 - math.pi / 2;
      final major = i % 3 == 0;
      final len = major ? radius * 0.075 : radius * 0.04;
      final p1 = center + Offset(math.cos(angle), math.sin(angle)) * (radius - len);
      final p2 = center + Offset(math.cos(angle), math.sin(angle)) * radius;
      canvas.drawLine(
        p1,
        p2,
        Paint()
          ..color = gold.withValues(alpha: major ? 0.75 : 0.35)
          ..strokeWidth = major ? 1.6 : 0.9,
      );
    }

    void label(String text, double deg) {
      final angle = deg * math.pi / 180 - math.pi / 2;
      final tp = TextPainter(
        text: TextSpan(
          text: text,
          style: TextStyle(
            color: gold,
            fontSize: 13,
            fontWeight: FontWeight.w600,
            fontFamily: 'PlexArabic',
          ),
        ),
        textDirection: TextDirection.rtl,
      )..layout();
      final pos =
          center + Offset(math.cos(angle), math.sin(angle)) * (radius - radius * 0.14);
      tp.paint(canvas, pos - Offset(tp.width / 2, tp.height / 2));
    }

    label('ش', 0);
    label('ق', 90);
    label('ج', 180);
    label('غ', 270);

    // السهم الذهبي ناحية القبلة
    final rad = needleAngle * math.pi / 180 - math.pi / 2;
    final dir = Offset(math.cos(rad), math.sin(rad));
    final tip = center + dir * (radius * 0.66);
    final tail = center - dir * (radius * 0.10);

    canvas.drawLine(
      tail,
      tip,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [gold.withValues(alpha: 0.75), gold],
        ).createShader(Rect.fromPoints(tail, tip))
        ..strokeWidth = radius * 0.045
        ..strokeCap = StrokeCap.round,
    );

    // علامة الكعبة عند رأس السهم
    final boxSize = radius * 0.12;
    final box = Rect.fromCenter(center: tip, width: boxSize, height: boxSize);
    canvas.drawRRect(
      RRect.fromRectAndRadius(box, Radius.circular(boxSize * 0.22)),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2
        ..color = gold,
    );
    canvas.drawLine(
      Offset(box.left + boxSize * 0.12, tip.dy - boxSize * 0.16),
      Offset(box.right - boxSize * 0.12, tip.dy - boxSize * 0.16),
      Paint()
        ..color = gold
        ..strokeWidth = 1.6,
    );

    // المركز
    canvas.drawCircle(center, radius * 0.075, Paint()..color = gold.withValues(alpha: 0.18));
    canvas.drawCircle(
      center,
      radius * 0.035,
      Paint()..color = gold,
    );
    // نقطة المركز الغامقة فوق الذهب: أخضر غامق من اللوحة (الشاشة غامقة دائمًا).
    canvas.drawCircle(
      center,
      radius * 0.018,
      Paint()..color = MaabColors.green900,
    );
  }

  @override
  bool shouldRepaint(covariant _CompassPainter old) =>
      old.needleAngle != needleAngle;
}

