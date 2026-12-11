import 'dart:convert';

import 'package:flutter/services.dart';

/// «آية اليوم» و«حديث اليوم» من مصدر الموقع نفسه.
///
/// الموقع (js/p22.js) بيختار الآية كده:
///   dayIdx = floor(تاريخ منتصف الليل المحلي / 86400000)
///   ref    = VR[dayIdx % VR.length]
/// والحديث (js/core.js):
///   day = floor(Date.now() / 86400000)   // يوم UTC
///   حديث = nawawi[day % nawawi.length]
///
/// الأرقام دي متأكدين منها: النهاردة ١١ ديسمبر ٢٠٢٦ الموقع بيعرض آل عمران ١٨٥
/// وحديث رقم ٩، والاتنين طلعوا من نفس المعادلتين دول.
class SiteDaily {
  SiteDaily._();

  static SiteDaily? _i;
  static SiteDaily get i => _i ??= SiteDaily._();

  List<List<int>> _vr = const [];
  List<({int n, String text})> _nawawi = const [];
  String _book = 'الأربعون النووية';
  bool _loaded = false;

  bool get isLoaded => _loaded;
  String get book => _book;

  Future<void> load() async {
    if (_loaded) return;
    final raw = await rootBundle.loadString('assets/data/site_daily.json');
    final m = jsonDecode(raw) as Map<String, dynamic>;
    _vr = (m['vr'] as List)
        .map((e) => (e as List).map((x) => x as int).toList())
        .toList();
    _nawawi = (m['nawawi'] as List)
        .map((e) => (
              n: (e as List)[0] as int,
              text: e[1] as String,
            ))
        .toList();
    _book = (m['book'] as String?) ?? _book;
    _loaded = true;
  }

  static int _localMidnightDay(DateTime now) =>
      DateTime(now.year, now.month, now.day).millisecondsSinceEpoch ~/
          Duration.millisecondsPerDay;

  static int _utcDay(DateTime now) =>
      now.millisecondsSinceEpoch ~/ Duration.millisecondsPerDay;

  /// (سورة، آية) زي ما الموقع بيختارها.
  ({int surah, int ayah}) ayahRef([DateTime? at]) {
    final now = at ?? DateTime.now();
    if (_vr.isEmpty) return (surah: 1, ayah: 1);
    final r = _vr[_localMidnightDay(now) % _vr.length];
    return (surah: r[0], ayah: r[1]);
  }

  ({int n, String text}) hadithOfDay([DateTime? at]) {
    final now = at ?? DateTime.now();
    if (_nawawi.isEmpty) return (n: 1, text: '');
    return _nawawi[_utcDay(now) % _nawawi.length];
  }
}
