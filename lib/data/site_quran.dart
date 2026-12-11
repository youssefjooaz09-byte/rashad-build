import 'dart:convert';
import 'dart:isolate';

import 'package:flutter/services.dart';

import '../core/xz.dart';

/// سورة من نصّ الموقع نفسه (`data/quran.js`) — نفس ترتيب الآيات ونفس رسم
/// المصحف حرفًا بحرف، بدون أي نصّ مولَّد.
class SiteSurah {
  const SiteSurah({
    required this.n,
    required this.name,
    required this.en,
    required this.type,
    required this.count,
    required this.ayahs,
  });

  final int n;
  final String name;
  final String en;
  final String type;
  final int count;
  final List<String> ayahs;

  /// البسملة تُعرض قبل أول آية في كل سورة ما عدا الفاتحة والتوبة.
  bool get hasBasmala => n != 1 && n != 9;
}

/// مصحف الموقع: ١١٤ سورة و٦٢٣٦ آية + خريطة الجزء لكل سورة + التفسير الميسر.
/// الملفات هي نفسها ملفات الموقع (quran.js وtafsir-muyassar.js وjuz.js)
/// مضغوطة كما هي، فالنصّ مطابق للموقع حرفًا بحرف.
class SiteQuran {
  SiteQuran._();
  static final SiteQuran i = SiteQuran._();

  List<SiteSurah> surahs = const [];
  List<int> juz = const [];
  List<List<String>> _tafsir = const [];

  bool get ready => surahs.isNotEmpty;

  Future<void> load() async {
    if (ready) return;
    final bytes = (await rootBundle.load('assets/data/site_quran.json.xz'))
        .buffer
        .asUint8List();
    final map = await Isolate.run(
      () => jsonDecode(utf8.decode(unxz(bytes))) as Map<String, dynamic>,
    );
    final raw = map['surahs'] as List;
    surahs = [
      for (final s in raw.cast<Map<String, dynamic>>())
        SiteSurah(
          n: s['n'] as int,
          name: s['name'] as String,
          en: (s['en'] ?? '') as String,
          type: (s['type'] ?? '') as String,
          count: s['count'] as int,
          ayahs: (s['ayahs'] as List).cast<String>(),
        ),
    ];
    juz = (map['juz'] as List).cast<int>();
  }

  SiteSurah byNumber(int n) => surahs.firstWhere((s) => s.n == n, orElse: () => surahs.first);

  /// رقم الجزء اللي تبدأ فيه السورة (من خريطة الموقع).
  int juzOf(int n) => n >= 1 && n <= juz.length ? juz[n - 1] : 1;

  Future<void> _loadTafsir() async {
    if (_tafsir.isNotEmpty) return;
    final bytes = (await rootBundle.load('assets/data/site_tafsir.json.xz'))
        .buffer
        .asUint8List();
    final raw = await Isolate.run(
      () => jsonDecode(utf8.decode(unxz(bytes))) as List,
    );
    _tafsir = [for (final s in raw) (s as List).cast<String>()];
  }

  /// التفسير الميسر لآية واحدة، أو نصّ فاضي لو مش موجود.
  Future<String> tafsir(int surah, int ayah) async {
    await _loadTafsir();
    if (surah < 1 || surah > _tafsir.length) return '';
    final list = _tafsir[surah - 1];
    if (ayah < 1 || ayah > list.length) return '';
    return list[ayah - 1];
  }
}
