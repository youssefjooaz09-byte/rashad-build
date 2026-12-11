import 'dart:async';

import 'package:flutter/foundation.dart';

import '../../data/ayah_timing.dart';

/// يربط موضع التشغيل برقم الآية الجارية في سورة معيّنة لشيخ معيّن.
///
/// الشيخ اللي عنده توقيتات mp3quran: [currentAyah] بيتحدث مع الصوت.
/// الشيخ اللي مالوش توقيت: [hasTiming] بتبقى false والشاشة تعرض
/// «التزامن غير متاح لهذا الشيخ» بدل ما تخمّن.
class MoshafSync extends ChangeNotifier {
  MoshafSync({required this.reciterKey, required this.surah});

  final String reciterKey;
  final int surah;

  List<AyahTiming>? _timings;
  StreamSubscription<Duration>? _sub;
  int? _current;
  bool _loaded = false;

  bool get loaded => _loaded;
  bool get hasTiming => (_timings?.isNotEmpty ?? false);
  int? get currentAyah => _current;

  /// يحمّل التوقيتات (من الذاكرة أو الجهاز أو الشبكة) ويبدأ المتابعة.
  Future<void> attach(Stream<Duration> positions) async {
    _timings = await AyahTimingRepo.i.load(reciterKey: reciterKey, surah: surah);
    _loaded = true;
    notifyListeners();
    if (!hasTiming) return;
    _sub = positions.listen((pos) {
      final t = AyahTiming.at(_timings!, pos);
      final n = t?.ayah;
      if (n != null && n != _current) {
        _current = n;
        notifyListeners();
      }
    });
  }

  /// يقفز لمتابعة موضع معيّن فورًا (مثلًا بعد سحب شريط التقدم).
  void jumpTo(Duration pos) {
    final t = _timings;
    if (t == null || t.isEmpty) return;
    final n = AyahTiming.at(t, pos)?.ayah;
    if (n != null && n != _current) {
      _current = n;
      notifyListeners();
    }
  }

  @override
  void dispose() {
    _sub?.cancel();
    super.dispose();
  }
}
