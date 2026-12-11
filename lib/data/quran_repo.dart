import 'dart:convert';

import 'package:flutter/foundation.dart' show compute;
import 'package:flutter/services.dart';

import 'models.dart';

class QuranRepo {
  QuranRepo._();
  static final QuranRepo i = QuranRepo._();

  bool _loaded = false;
  List<Surah> surahs = const [];
  List<JuzStart> juzStarts = const [];

  Future<void> load() async {
    if (_loaded) return;
    final raw = await rootBundle.loadString('assets/quran/quran_ar.json');
    // التحليل (١.٥ ميجا JSON + تنضيف البسملة لكل آية) في isolate منفصل،
    // فالواجهة ما تتلخّش أثناءه.
    final parsed = await compute(parseQuranFile, raw);
    surahs = parsed.surahs;
    juzStarts = parsed.juzStarts;
    _normalized = null;
    _loaded = true;
  }

  /// يزيل البسملة من أول نص الآية (بأي رسم من رسومها) مع أي BOM أو مسافات.
  static String _stripLeadingBasmala(String text) {
    var t = text.replaceAll('\uFEFF', '').trimLeft();
    final target = normalize('بِسْمِ ٱللَّهِ ٱلرَّحْمَٰنِ ٱلرَّحِيمِ');
    if (!normalize(t).startsWith(target)) return text;
    var i = 0;
    var count = 0;
    while (i < t.length && count < target.length) {
      count += normalize(t[i]).length;
      i++;
    }
    // الحركات التابعة لآخر حرف في البسملة بتيجي بعده في النص.
    while (i < t.length && normalize(t[i]).isEmpty) {
      i++;
    }
    return t.substring(i).trimLeft();
  }

  /// سورة برقمها (١..١١٤). الرقم بيتفحص قبل الوصول للقايمة، فمفيش RangeError
  /// غامض لو رقم جاي من تخزين قديم أو من رابط.
  Surah surah(int n) {
    if (surahs.isEmpty) {
      throw StateError('QuranRepo.surah قبل تحميل البيانات');
    }
    if (n < 1 || n > surahs.length) {
      throw ArgumentError.value(n, 'n', 'رقم السورة لازم يكون بين ١ و${surahs.length}');
    }
    return surahs[n - 1];
  }

  /// زي [surah] بس بترجّع null بدل ما ترمي، للحتت اللي بتمرّر رقم محفوظ.
  Surah? surahOrNull(int? n) {
    if (n == null || n < 1 || n > surahs.length) return null;
    return surahs[n - 1];
  }

  int get totalAyahs => surahs.fold(0, (a, s) => a + s.ayahCount);

  /// Arabic-aware normalisation: strips diacritics and unifies letter shapes.
  static String normalize(String input) {
    var out = input;
    out = out.replaceAll(
      RegExp(r'[\u0610-\u061A\u064B-\u065F\u0670\u06D6-\u06ED]'),
      '',
    );
    out = out.replaceAll('\u0640', '');
    out = out.replaceAll(RegExp(r'[أإآٱ]'), 'ا');
    out = out.replaceAll('ى', 'ي');
    out = out.replaceAll('ؤ', 'و');
    out = out.replaceAll('ئ', 'ي');
    out = out.replaceAll('ة', 'ه');
    return out;
  }

  /// نصوص الآيات بعد التنضيف، محسوبة مرة واحدة. البحث كان بيعيد تنضيف
  /// ٦٢٣٦ آية مع كل حرف بيتكتب في خانة البحث.
  List<String>? _normalized;

  void _buildIndex() {
    final out = <String>[];
    for (final s in surahs) {
      for (final a in s.ayahs) {
        out.add(normalize(a.text));
      }
    }
    _normalized = out;
  }

  List<SearchHit> search(String query, {int limit = 200}) {
    final q = normalize(query.trim());
    if (q.length < 2) return const [];
    final index = _normalized ?? (() {
      _buildIndex();
      return _normalized!;
    })();
    final hits = <SearchHit>[];
    var k = 0;
    for (final s in surahs) {
      for (final a in s.ayahs) {
        if (k < index.length && index[k].contains(q)) {
          hits.add(SearchHit(surah: s, ayah: a));
          if (hits.length >= limit) return hits;
        }
        k++;
      }
    }
    return hits;
  }
}

/// تحليل ملف القرآن في isolate منفصل. بيتنادى من [QuranRepo.load] بس.
({List<Surah> surahs, List<JuzStart> juzStarts}) parseQuranFile(String raw) {
  final map = jsonDecode(raw) as Map<String, dynamic>;
  final surahs = (map['surahs'] as List)
      .map((e) => Surah.fromJson(e as Map<String, dynamic>))
      .toList();
  // ١) إزالة BOM من أي نص. ٢) البسملة مكرّرة داخل نص الآية الأولى في ١١٢
  // سورة، والشاشة بترسمها في الترويسة، فنشيلها من النص مرة واحدة هنا بدل ما
  // تتكرر في المصحف والمشغل والتسميع.
  for (final s in surahs) {
    for (var i = 0; i < s.ayahs.length; i++) {
      final a = s.ayahs[i];
      var t = a.text;
      if (t.contains('\uFEFF')) t = t.replaceAll('\uFEFF', '');
      if (i == 0 && s.n != 1 && s.n != 9) {
        t = QuranRepo._stripLeadingBasmala(t);
      }
      if (t != a.text) {
        s.ayahs[i] = a.copyWith(text: t);
      }
    }
  }
  final juzStarts = (map['juz'] as List)
      .map((e) => JuzStart.fromJson(e as Map<String, dynamic>))
      .toList();
  return (surahs: surahs, juzStarts: juzStarts);
}
