import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:sensors_plus/sensors_plus.dart';

import '../../core/app_state.dart';
import '../../core/format.dart';
import '../../data/prayer_times.dart';
import '../../theme/maab_theme.dart';
import '../home/site_hero.dart';
import '../more/site_page.dart';

const _kaabaLat = 21.4225;
const _kaabaLon = 39.8262;

/// «اتجاه القبلة» بنفس صفحة الموقع: الملاحظة بنصها، زرّي «استخدم موقعي»
/// و«شغّل البوصلة»، اختيار المدينة، الإحداثيات اليدوية، «احسب»، والبوصلة.
class SiteQiblaScreen extends StatefulWidget {
  const SiteQiblaScreen({super.key});

  @override
  State<SiteQiblaScreen> createState() => _SiteQiblaScreenState();
}

class _SiteQiblaScreenState extends State<SiteQiblaScreen> {
  /// نفس قائمة المدن اللي في صفحة الموقع، بإحداثياتها.
  static const _cities = <String, List<double>>{
    'القاهرة': [30.0444, 31.2357],
    'الإسكندرية': [31.2001, 29.9187],
    'أسوان': [24.0889, 32.8998],
    'الرياض': [24.7136, 46.6753],
    'جدة': [21.4858, 39.1925],
    'المدينة المنورة': [24.4672, 39.6111],
    'عمّان': [31.9539, 35.9106],
    'بغداد': [33.3152, 44.3661],
    'الخرطوم': [15.5007, 32.5599],
    'تونس': [36.8065, 10.1815],
    'الجزائر': [36.7538, 3.0588],
    'الدار البيضاء': [33.5731, -7.5898],
    'دبي': [25.2048, 55.2708],
    'إسطنبول': [41.0082, 28.9784],
    'كراتشي': [24.8607, 67.0011],
    'كوالالمبور': [3.139, 101.6869],
    'لندن': [51.5074, -0.1278],
    'باريس': [48.8566, 2.3522],
    'نيويورك': [40.7128, -74.006],
  };

  StreamSubscription<AccelerometerEvent>? _accSub;
  StreamSubscription<MagnetometerEvent>? _magSub;
  AccelerometerEvent? _acc;
  MagnetometerEvent? _mag;
  double? _heading;
  bool _noSensors = false;

  final _lat = TextEditingController();
  final _lon = TextEditingController();
  final _decl = TextEditingController(text: '0');
  String? _cityName;
  City? _manual;

  bool _seeded = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // AppScope مش متاح في initState، فبنقرأ المدينة هنا مرة واحدة.
    if (_seeded) return;
    _seeded = true;
    final c = AppScope.of(context).city;
    _lat.text = c.lat.toStringAsFixed(4);
    _lon.text = c.lon.toStringAsFixed(4);
  }

  @override
  void dispose() {
    _accSub?.cancel();
    _magSub?.cancel();
    _lat.dispose();
    _lon.dispose();
    _decl.dispose();
    super.dispose();
  }

  void _startCompass() {
    if (_accSub != null) return;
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

  /// أقصر مسار على سطح الكرة من الإحداثيات للكعبة.
  double _bearing(double lat, double lon) {
    final p1 = lat * math.pi / 180;
    final p2 = _kaabaLat * math.pi / 180;
    final dl = (_kaabaLon - lon) * math.pi / 180;
    final y = math.sin(dl) * math.cos(p2);
    final x = math.cos(p1) * math.sin(p2) - math.sin(p1) * math.cos(p2) * math.cos(dl);
    var b = math.atan2(y, x) * 180 / math.pi;
    if (b < 0) b += 360;
    return b;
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

  void _useCity(String name) {
    final coords = _cities[name];
    if (coords == null) return;
    setState(() {
      _cityName = name;
      _manual = City(name, '', coords[0], coords[1]);
      _lat.text = coords[0].toStringAsFixed(4);
      _lon.text = coords[1].toStringAsFixed(4);
    });
  }

  void _compute() {
    final lat = double.tryParse(_lat.text.trim());
    final lon = double.tryParse(_lon.text.trim());
    if (lat == null || lon == null) return;
    setState(() => _manual = City(_cityName ?? 'موقع مخصّص', '', lat, lon));
  }

  @override
  Widget build(BuildContext context) {
    final p = MaabTheme.paletteOf(context);
    final city = _manual ?? AppScope.of(context).city;
    final bearing = _bearing(city.lat, city.lon);
    final decl = double.tryParse(_decl.text.trim()) ?? 0;
    final heading = _heading;
    final needle = heading == null ? bearing : bearing - (heading - decl);
    final km = _distanceKm(city.lat, city.lon);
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
                      const SiteCrumbs(current: 'اتجاه القبلة'),
                      const SiteSecTitle('اتجاه القبلة'),
                      const SiteNoticeCard(
                        'يُحسب اتجاه القبلة رياضيًا (أقصر مسار على سطح الكرة الأرضية) '
                        'من موقعك إلى الكعبة (٢١.٤٢٢٥°ش، ٣٩.٨٢٦٢°ق)، ثم تدور البوصلة مع هاتفك. '
                        'الموقع يبقى في جهازك ولا يُرسل لأي خادم. حدود صريحة: البوصلة تعتمد '
                        'على حساس المغناطيس في الهاتف، وقد تنحرف بقرب المعادن والمغناطيس '
                        'وحافظات الهاتف المغناطيسية، ولا تعمل على أغلب أجهزة الكمبيوتر. يلزم '
                        'فتح الموقع عبر HTTPS (روابط GitHub Pages تفي بذلك). استخدمها للتقريب '
                        'وتحقق من علامات المسجد إن وُجدت.',
                      ),
                      const SizedBox(height: 12),
                      Row(
                        children: [
                          Expanded(
                            child: _btn(p, '📍 استخدم موقعي', () => _useCity(
                                  AppScope.of(context).city.name,
                                )),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: _btn(p, '🧭 شغّل البوصلة', _startCompass,
                                primary: true),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 12),
                        decoration: BoxDecoration(
                          color: p.surface,
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(color: p.border),
                        ),
                        child: DropdownButtonHideUnderline(
                          child: DropdownButton<String>(
                            value: _cityName,
                            isExpanded: true,
                            dropdownColor: p.surface,
                            hint: Text(
                              'أو اختر مدينتك…',
                              style: TextStyle(
                                fontFamily: MaabFonts.ui,
                                fontSize: 13.33,
                                color: p.muted,
                              ),
                            ),
                            style: TextStyle(
                              fontFamily: MaabFonts.ui,
                              fontSize: 13.33,
                              color: p.text,
                            ),
                            items: [
                              for (final c in _cities.keys)
                                DropdownMenuItem<String>(
                                  value: c,
                                  child: Text(c),
                                ),
                            ],
                            onChanged: (v) {
                              if (v != null) _useCity(v);
                            },
                          ),
                        ),
                      ),
                      const SizedBox(height: 10),
                      Row(
                        children: [
                          Expanded(child: _field(p, 'خط العرض', _lat)),
                          const SizedBox(width: 8),
                          Expanded(child: _field(p, 'خط الطول', _lon)),
                        ],
                      ),
                      const SizedBox(height: 10),
                      _btn(p, 'احسب', _compute),
                      const SizedBox(height: 16),
                      _compass(p, needle, bearing, km),
                      const SizedBox(height: 12),
                      if (_noSensors)
                        Text(
                          'حساس البوصلة مش متاح على الجهاز ده — الاتجاه محسوب من '
                          'إحداثياتك، ويقدر يتأكد بالشمس أو بعلامات المسجد.',
                          style: TextStyle(
                            fontFamily: MaabFonts.ui,
                            fontSize: 13,
                            color: p.muted,
                          ),
                        ),
                      const SizedBox(height: 12),
                      _field(p, 'انحراف الشمال المغناطيسي (درجات، شرقًا +)', _decl),
                      const SizedBox(height: 8),
                      Text(
                        'البوصلة المغناطيسية تشير للشمال المغناطيسي، والقبلة تُحسب من '
                        'الشمال الحقيقي. الفرق (الانحراف) يختلف بحسب البلد ويصل لعدة '
                        'درجات؛ إن عرفت انحراف بلدك أدخله هنا للتصحيح، وإلا فاتركه صفرًا.',
                        style: TextStyle(
                          fontFamily: MaabFonts.ui,
                          fontSize: 13,
                          height: 1.7,
                          color: p.muted,
                        ),
                      ),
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

  Widget _btn(MaabPalette p, String label, VoidCallback onTap,
          {bool primary = false}) =>
      GestureDetector(
        onTap: onTap,
        child: Container(
          constraints: const BoxConstraints(minHeight: 44),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
          decoration: BoxDecoration(
            color: primary
                ? (p.isDark ? const Color(0xFFBFC8D3) : const Color(0xFF263D58))
                : p.surface,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
                color: primary ? const Color(0xFFBFC8D3) : p.border),
          ),
          child: Align(
            widthFactor: 1,
            heightFactor: 1,
            child: Text(
              label,
              style: TextStyle(
                fontFamily: MaabFonts.heading,
                fontSize: 14.7,
                fontWeight: FontWeight.w700,
                color: primary
                    ? (p.isDark ? const Color(0xFF101C2C) : Colors.white)
                    : (p.isDark ? p.text : const Color(0xFF263D58)),
              ),
            ),
          ),
        ),
      );

  Widget _field(MaabPalette p, String hint, TextEditingController c) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
        decoration: BoxDecoration(
          color: p.surface,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: p.border),
        ),
        child: TextField(
          controller: c,
          keyboardType: const TextInputType.numberWithOptions(
            decimal: true,
            signed: true,
          ),
          cursorColor: p.goldInk,
          style: TextStyle(
            fontFamily: MaabFonts.ui,
            fontSize: 13.33,
            color: p.text,
          ),
          decoration: InputDecoration(
            isCollapsed: true,
            filled: false,
            border: InputBorder.none,
            contentPadding: const EdgeInsets.symmetric(vertical: 8),
            hintText: hint,
            hintStyle: TextStyle(
              fontFamily: MaabFonts.ui,
              fontSize: 13.33,
              color: p.muted,
            ),
          ),
        ),
      );

  Widget _compass(MaabPalette p, double needle, double bearing, double km) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: p.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: p.border),
      ),
      child: Column(
        children: [
          SizedBox(
            width: 240,
            height: 240,
            child: Stack(
              alignment: Alignment.center,
              children: [
                Container(
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    border: Border.all(color: p.gold, width: 2),
                  ),
                ),
                Positioned(
                  top: 6,
                  child: Text('N',
                      style: TextStyle(
                          fontFamily: MaabFonts.ui, color: p.muted, fontSize: 12)),
                ),
                Positioned(
                  bottom: 6,
                  child: Text('S',
                      style: TextStyle(
                          fontFamily: MaabFonts.ui, color: p.muted, fontSize: 12)),
                ),
                Positioned(
                  right: 6,
                  child: Text('E',
                      style: TextStyle(
                          fontFamily: MaabFonts.ui, color: p.muted, fontSize: 12)),
                ),
                Positioned(
                  left: 6,
                  child: Text('W',
                      style: TextStyle(
                          fontFamily: MaabFonts.ui, color: p.muted, fontSize: 12)),
                ),
                Transform.rotate(
                  angle: needle * math.pi / 180,
                  child: Icon(
                    Icons.navigation_rounded,
                    size: 96,
                    color: p.goldInk,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          Text(
            'القبلة ${ar(bearing.round())}° · المسافة ${ar(km.round())} كم',
            style: TextStyle(
              fontFamily: MaabFonts.ui,
              fontSize: 14.4,
              color: p.text,
            ),
          ),
        ],
      ),
    );
  }
}
