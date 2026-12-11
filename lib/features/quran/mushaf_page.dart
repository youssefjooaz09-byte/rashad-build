import 'dart:convert';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart' show compute;
import 'package:flutter/services.dart' show rootBundle;

import '../../core/format.dart';
import '../../data/quran_repo.dart';
import '../../theme/maab_theme.dart';

/// بيانات أسطر مصحف المدينة المطبوع: ٦٠٤ صفحة × ١٥ سطرًا.
///
/// المصدر: بيانات كلمات مصحف المدينة من quran.com (QPC Hafs). كل كلمة فيها رقم
/// صفحتها ورقم سطرها كما في المطبوع، فالتقسيم لأسطر جاهز من المصدر ولا نبني
/// سطرًا بالعين، ولا نحذف ولا نغيّر أي حرف. الملف: assets/quran/pages.json.
class MushafData {
  MushafData._();
  static final MushafData i = MushafData._();

  bool loaded = false;
  List<List<List<Object>>> pages = const [];
  List<List<List<int>>> ayahKeys = const [];
  String basmala = '';

  int get pageCount => pages.length;

  Future<void> load() async {
    if (loaded) return;
    final raw = await rootBundle.loadString('assets/quran/pages.json');
    // تحليل ١.٥ ميجا JSON وبناء مفاتيح الكلمات في isolate منفصل: الإقلاع
    // بيستنى النتيجة بس، والواجهة ما بتتلخّش في النص الطويل ده.
    final parsed = await compute(parseMushafPages, raw);
    basmala = parsed.basmala;
    pages = parsed.pages;
    ayahKeys = parsed.ayahKeys;
    loaded = true;
  }

  /// مفتاح (سورة × ١٠٠٠ + آية) لكل كلمة، عشان تلوين الآية في المشغّل.
  static List<List<List<int>>> _keys(List<List<List<Object>>> pages) {
    var surah = 1, ayah = 1;
    final out = <List<List<int>>>[];
    for (final page in pages) {
      final pl = <List<int>>[];
      for (final line in page) {
        final ll = <int>[];
        for (final t in line) {
          if (t is Map) {
            if (t.containsKey('h')) {
              surah = t['h'] as int;
              ayah = 1;
            }
            ll.add(0);
          } else if (t is int) {
            ll.add(surah * 1000 + t);
            ayah = t + 1;
          } else {
            ll.add(surah * 1000 + ayah);
          }
        }
        pl.add(ll);
      }
      out.add(pl);
    }
    return out;
  }

  /// أرقام السور اللي على الصفحة، بترتيب ظهورها.
  List<int> surahsOn(int page) {
    final out = <int>[];
    for (final key in ayahKeys[page - 1].expand((l) => l)) {
      final s = key ~/ 1000;
      if (s > 0 && !out.contains(s)) out.add(s);
    }
    return out;
  }

  /// رقم صفحة آية معيّنة (١ لو مش موجودة).
  int pageOf(int surah, int ayah) {
    final key = surah * 1000 + ayah;
    for (var p = 0; p < ayahKeys.length; p++) {
      for (final line in ayahKeys[p]) {
        if (line.contains(key)) return p + 1;
      }
    }
    return 1;
  }
}

/// صفحة واحدة من المصحف: ١٥ سطرًا مضبوطة على الحافتين، وأرقام الآيات في
/// زخرفة آخر الآية، وترويسة السورة في هامش الصفحة.
class MushafPage extends StatelessWidget {
  const MushafPage({
    super.key,
    required this.page,
    this.highlight,
    this.continuous = false,
    this.fill = false,
    this.height,
    this.onTapAyah,
    this.onNextSurah,
  });

  final int page;

  /// (سورة، آية) تتلوّن في وضع التشغيل.
  final (int, int)? highlight;

  /// قراءة متصلة: بدون إطار للصفحة، عشان الصفحات تتلاحم في نص واحد.
  final bool continuous;

  /// الصفحة تملأ المساحة المتاحة (طول الشاشة) بدل ما تاخد نسبة ثابتة من العرض.
  final bool fill;

  /// الطول المتاح للصفحة في وضع [fill] (بيجي من الشاشة).
  final double? height;

  /// الضغط على سطر يفتح المشغّل على آيته.
  final void Function(int surah, int ayah)? onTapAyah;

  /// سهم «السورة التالية» في آخر صفحة من السورة.
  final void Function(int surah)? onNextSurah;

  static const double ratio = 17 / 24;
  static final Map<String, double> _fitCache = {};

  @override
  Widget build(BuildContext context) {
    final p = MaabTheme.paletteOf(context);
    final data = MushafData.i;
    if (!data.loaded || page < 1 || page > data.pageCount) {
      return const AspectRatio(aspectRatio: ratio, child: SizedBox.shrink());
    }
    // ورق المصحف من اللوحة: paper في الفاتح، سطح أخضر غامق في الغامق.
    final paper = p.surface;
    final ink = p.text;
    final lines = data.pages[page - 1];

    if (page == 1) {
      return LayoutBuilder(
        builder: (context, c) {
          final w = c.maxWidth;
          final h = fill && c.maxHeight.isFinite ? c.maxHeight : w / ratio;
          return SizedBox(
            height: h,
            child: _openingPage(lines, paper, ink, p, w, h),
          );
        },
      );
    }

    final body = LayoutBuilder(
      builder: (context, c) {
        final w = c.maxWidth;
        final h = fill && c.maxHeight.isFinite
            ? c.maxHeight
            : (continuous ? w / ratio : c.maxHeight);
        // في وضع ملء الشاشة الهوامش الجانبية بتتشال، والنص بيكبر مع العرض.
        final padX = w * (fill ? 0.012 : 0.05);
        final bandH = h * 0.042;
        final footH = h * 0.038;
        final innerW = w - padX * 2;
        final lineH = (h - bandH - footH) / 15;
        final fs = math.min(_fit(page, innerW), lineH * 0.66);
        return Column(
          children: [
            if (!continuous)
              SizedBox(height: bandH, child: _band(page, w, ink, p)),
            if (continuous)
              SizedBox(
                height: h - footH,
                child: Padding(
                  padding: EdgeInsets.symmetric(horizontal: padX),
                  child: Column(
                    children: [
                      for (var i = 0; i < 15; i++)
                        SizedBox(
                          height: lineH,
                          child: _line(page, i, lines[i], fs, ink, p,
                              centre: _centreLine(lines, i)),
                        ),
                    ],
                  ),
                ),
              )
            else
              Expanded(
                child: Padding(
                  padding: EdgeInsets.symmetric(horizontal: padX),
                  child: Column(
                    children: [
                      for (var i = 0; i < 15; i++)
                        SizedBox(
                          height: lineH,
                          child: _line(page, i, lines[i], fs, ink, p,
                              centre: _centreLine(lines, i)),
                        ),
                    ],
                  ),
                ),
              ),
            SizedBox(
              height: footH,
              child: Center(child: _pageNo(ink, p)),
            ),
          ],
        );
      },
    );

    if (continuous) {
      final head = _firstHeader(lines);
      final ends = onNextSurah == null ? 0 : _surahEndingHere(lines);
      final col = Column(
        children: [
          if (head > 0)
            Padding(
              padding: const EdgeInsets.only(top: 10, bottom: 2),
              child: SizedBox(
                height: 34,
                child: _headerLine(head, false, 20, ink, p),
              ),
            ),
          // في وضع ملء الشاشة الجسم بياخد الباقي بالظبط، فالطول مبيتقطعش.
          if (fill) Expanded(child: body) else body,
          if (ends > 0 && ends < 114) _nextSurah(ends, p),
        ],
      );
      final h = height;
      return fill && h != null && h.isFinite
          ? SizedBox(height: h, child: col)
          : col;
    }

    return AspectRatio(
      aspectRatio: ratio,
      child: Container(
        decoration: BoxDecoration(
          color: paper,
          border: Border.all(
            color: p.gold.withValues(alpha: p.isDark ? 0.32 : 0.42),
          ),
          borderRadius: BorderRadius.circular(3),
        ),
        child: body,
      ),
    );
  }

  /// آخر سورة في الصفحة لو الصفحة دي خلّصتها (آخر آية فيها)، وإلا صفر.
  int _surahEndingHere(List<List<Object>> lines) {
    final surahs = MushafData.i.surahsOn(page);
    if (surahs.isEmpty) return 0;
    final s = surahs.last;
    final count = QuranRepo.i.surah(s).ayahCount;
    for (final k in MushafData.i.ayahKeys[page - 1].expand((l) => l)) {
      if (k == s * 1000 + count) return s;
    }
    return 0;
  }

  Widget _nextSurah(int surah, MaabPalette p) {
    final name = _plain(QuranRepo.i.surah(surah + 1).name);
    return Padding(
      padding: const EdgeInsets.only(bottom: 18, top: 2),
      child: Center(
        child: TextButton.icon(
          onPressed: () => onNextSurah!(surah + 1),
          icon: Icon(Icons.arrow_forward, size: 16, color: p.gold),
          label: Text(
            'السورة التالية: $name',
            style: TextStyle(
              fontFamily: MaabFonts.mushaf,
              fontSize: 16,
              color: p.goldInk,
            ),
          ),
        ),
      ),
    );
  }

  static String _plain(String name) => name.replaceFirst('سُورَةُ ', '');

  static int _firstHeader(List<List<Object>> lines) {
    for (final line in lines) {
      for (final t in line) {
        if (t is Map && t.containsKey('h')) return t['h'] as int;
      }
    }
    return 0;
  }

  Widget _band(int page, double w, Color ink, MaabPalette p) {
    final surahs = MushafData.i.surahsOn(page);
    final names = surahs
        .map((s) => QuranRepo.i.surah(s).name)
        .where((n) => n.isNotEmpty)
        .join('  •  ');
    return Row(
      children: [
        Expanded(child: _rule(p)),
        if (names.isNotEmpty) ...[
          const SizedBox(width: 8),
          Flexible(
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                names,
                maxLines: 1,
                textDirection: TextDirection.rtl,
                style: TextStyle(
                  fontFamily: MaabFonts.mushaf,
                  fontSize: w * 0.030,
                  color: p.goldInk,
                  height: 1.0,
                ),
              ),
            ),
          ),
          const SizedBox(width: 8),
        ],
        Expanded(child: _rule(p)),
      ],
    );
  }

  Widget _rule(MaabPalette p) =>
      Container(height: 1, color: p.gold.withValues(alpha: 0.5));

  Widget _pageNo(Color ink, MaabPalette p) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 1),
      decoration: BoxDecoration(
        border: Border.all(color: p.gold.withValues(alpha: 0.6)),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        ar(page),
        style: TextStyle(
          fontFamily: MaabFonts.ui,
          fontSize: 9,
          color: p.goldInk,
          height: 1.1,
        ),
      ),
    );
  }

  /// السطر بيتوسّط في حالتين بس زي المطبوع: آخر سطر فيه كلام في الصفحة،
  /// وآخر سطر في سورة (اللي بعده ترويسة سورة جديدة). باقي السطور مضبوطة على
  /// الحافتين، حتى القصيرة، لأن المطبوع بيشدّها لعرض الصفحة.
  static bool _centreLine(List<List<Object>> lines, int i) {
    var lastWordLine = -1;
    for (var j = 0; j < lines.length; j++) {
      if (lines[j].any((t) => t is! Map)) lastWordLine = j;
    }
    if (i == lastWordLine) return true;
    if (i + 1 >= lines.length) return true;
    final next = lines[i + 1];
    return next.any((t) => t is Map && t.containsKey('h'));
  }

  Widget _line(
    int page,
    int index,
    List<Object> tokens,
    double fs,
    Color ink,
    MaabPalette p, {
    bool centre = false,
  }) {
    var header = 0;
    var basmala = false;
    final words = <Object>[];
    final wordKeys = <int>[];
    final rawKeys = MushafData.i.ayahKeys[page - 1][index];
    for (var i = 0; i < tokens.length; i++) {
      final t = tokens[i];
      if (t is Map) {
        if (t.containsKey('h')) header = t['h'] as int;
        if (t.containsKey('b')) basmala = true;
      } else {
        words.add(t);
        // مفتاح الآية لكل كلمة على حدة، عشان الضغط يفتح الآية اللي تحت
        // الصباع مش أول آية في السطر.
        wordKeys.add(i < rawKeys.length ? rawKeys[i] : 0);
      }
    }
    if (words.isNotEmpty) {
      return _words(words, wordKeys, fs, ink, p, centre);
    }
    // ترويسة السورة بتتكتب في هامش الصفحة العلوي لوحدها (زي المطبوع)، فالسطر
    // اللي فيه ترويسة + بسملة بيرسم البسملة بس.
    if (basmala) return _basmalaLine(fs, p);
    // ترويسة في وسط الصفحة (سورة بتبدأ في نص الصفحة): شريط زي المطبوع.
    if (header > 0) {
      if (index == 0) return const SizedBox.shrink();
      return _headerLine(header, false, fs, ink, p);
    }
    return const SizedBox.shrink();
  }

  Widget _words(
    List<Object> words,
    List<int> keys,
    double fs,
    Color ink,
    MaabPalette p,
    bool centre,
  ) {
    final mark = highlight == null ? 0 : highlight!.$1 * 1000 + highlight!.$2;
    final texts = <String>[
      for (final t in words) t is int ? '\u06DD${ar(t)}' : t as String,
    ];
    return LayoutBuilder(
      builder: (context, c) {
        // [centre] جاي من [_centreLine]: آخر سطر في الصفحة أو آخر سطر في
        // سورة. الباقي بيتشدّ على الحافتين (spaceBetween) زي سطر المطبوع.
        final full = !centre && c.maxWidth.isFinite;
        final parts = <Widget>[];
        for (var i = 0; i < texts.length; i++) {
          final key = i < keys.length ? keys[i] : 0;
          final on = mark != 0 && key == mark;
          final bg = on ? p.gold.withValues(alpha: 0.22) : null;
          final word = Text(
            texts[i],
            textDirection: TextDirection.rtl,
            style: TextStyle(
              fontFamily: MaabFonts.mushaf,
              fontSize: fs,
              height: 1.0,
              color: ink,
              backgroundColor: bg,
            ),
          );
          parts.add(onTapAyah == null || key <= 0
              ? word
              : GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: () => onTapAyah!(key ~/ 1000, key % 1000),
                  child: word,
                ));
        }
        return Row(
          mainAxisAlignment:
              full ? MainAxisAlignment.spaceBetween : MainAxisAlignment.center,
          crossAxisAlignment: CrossAxisAlignment.baseline,
          textBaseline: TextBaseline.alphabetic,
          textDirection: TextDirection.rtl,
          children: parts,
        );
      },
    );
  }

  Widget _headerLine(
    int surah,
    bool basmala,
    double fs,
    Color ink,
    MaabPalette p,
  ) {
    final name = QuranRepo.i.surah(surah).name;
    return Container(
      decoration: BoxDecoration(
        border: Border.all(color: p.gold.withValues(alpha: 0.55)),
        borderRadius: BorderRadius.circular(3),
        color: p.gold.withValues(alpha: 0.06),
      ),
      alignment: Alignment.center,
      padding: const EdgeInsets.symmetric(horizontal: 6),
      child: FittedBox(
        fit: BoxFit.scaleDown,
        child: Row(
          textDirection: TextDirection.rtl,
          children: [
            Text(
              name,
              textDirection: TextDirection.rtl,
              style: TextStyle(
                fontFamily: MaabFonts.mushaf,
                fontSize: fs * 0.86,
                height: 1.0,
                color: p.goldInk,
              ),
            ),
            if (basmala) ...[
              const SizedBox(width: 14),
              Text(
                MushafData.i.basmala,
                textDirection: TextDirection.rtl,
                style: TextStyle(
                  fontFamily: MaabFonts.mushaf,
                  fontSize: fs * 0.62,
                  height: 1.0,
                  color: ink,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _basmalaLine(double fs, MaabPalette p) {
    return Center(
      child: FittedBox(
        fit: BoxFit.scaleDown,
        child: Text(
          MushafData.i.basmala,
          textDirection: TextDirection.rtl,
          style: TextStyle(
            fontFamily: MaabFonts.mushaf,
            fontSize: fs * 0.95,
            height: 1.0,
            color: p.text,
          ),
        ),
      ),
    );
  }

  /// أكبر مقاس خط يخلي أعرض سطر في الصفحة يدخل في عرضها.
  static double _fit(int page, double innerW) {
    final key = '$page:${innerW.toStringAsFixed(1)}';
    final cached = _fitCache[key];
    if (cached != null) return cached;
    var maxW = 1.0;
    for (final line in MushafData.i.pages[page - 1]) {
      final buffer = StringBuffer();
      for (final t in line) {
        if (t is Map) continue;
        buffer.write(t is int ? ' \u06DD${ar(t)} ' : '$t ');
      }
      final text = buffer.toString().trim();
      if (text.isEmpty) continue;
      final tp = TextPainter(
        text: TextSpan(
          text: text,
          style: TextStyle(
            fontFamily: MaabFonts.mushaf,
            fontSize: 100,
            height: 1.0,
          ),
        ),
        textDirection: TextDirection.rtl,
      )..layout();
      if (tp.width > maxW) maxW = tp.width;
    }
    final fs = 100 * innerW / maxW * 0.985;
    _fitCache[key] = fs;
    return fs;
  }

  /// صفحة الفاتحة: في المطبوع صفحة افتتاحية مزخرفة، آياتها في وسط إطار.
  Widget _openingPage(
    List<List<Object>> lines,
    Color paper,
    Color ink,
    MaabPalette p,
    double w,
    double h,
  ) {
    final fs = math.min(w * 0.072, h * 0.054);
    final rows = <Widget>[];
    for (var i = 0; i < lines.length; i++) {
      final line = lines[i];
      final tokens = <Object>[];
      final keys = <int>[];
      final rawKeys = MushafData.i.ayahKeys[0][i];
      for (var j = 0; j < line.length; j++) {
        if (line[j] is Map) continue;
        tokens.add(line[j]);
        keys.add(j < rawKeys.length ? rawKeys[j] : 0);
      }
      if (tokens.isEmpty) continue;
      rows.add(
        Padding(
          padding: EdgeInsets.symmetric(vertical: fs * 0.22),
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: _centeredWords(tokens, keys, fs, ink, p),
          ),
        ),
      );
    }
    Widget rule() => Container(
      width: w * 0.20,
      height: 1,
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            p.gold.withValues(alpha: 0.0),
            p.gold.withValues(alpha: 0.85),
          ],
        ),
      ),
    );
    return Container(
      padding: EdgeInsets.symmetric(horizontal: w * 0.08, vertical: h * 0.02),
      decoration: BoxDecoration(
        color: paper,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: p.gold.withValues(alpha: 0.55)),
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Transform(
                alignment: Alignment.center,
                transform: Matrix4.diagonal3Values(-1, 1, 1),
                child: rule(),
              ),
              const SizedBox(width: 6),
              Icon(Icons.auto_awesome, size: fs * 0.34, color: p.gold),
              const SizedBox(width: 6),
              rule(),
            ],
          ),
          SizedBox(height: fs * 0.5),
          ...rows,
        ],
      ),
    );
  }

  /// سطر الفاتحة: وسط الصفحة، كل كلمة لوحدها عشان الضغط يفتح آيتها،
  /// والتظليل بيشتغل زي باقي الصفحات.
  Widget _centeredWords(
    List<Object> tokens,
    List<int> keys,
    double fs,
    Color ink,
    MaabPalette p,
  ) {
    final mark = highlight == null ? 0 : highlight!.$1 * 1000 + highlight!.$2;
    final parts = <Widget>[];
    for (var i = 0; i < tokens.length; i++) {
      final t = tokens[i];
      final key = i < keys.length ? keys[i] : 0;
      final on = mark != 0 && key == mark;
      final text = t is int ? '\u06DD${ar(t)}' : t as String;
      final word = Text(
        text,
        textDirection: TextDirection.rtl,
        style: TextStyle(
          fontFamily: MaabFonts.mushaf,
          fontSize: fs,
          height: 1.35,
          color: ink,
          backgroundColor: on ? p.gold.withValues(alpha: 0.22) : null,
        ),
      );
      parts.add(onTapAyah == null || key <= 0
          ? word
          : GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: () => onTapAyah!(key ~/ 1000, key % 1000),
              child: word,
            ));
    }
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      crossAxisAlignment: CrossAxisAlignment.baseline,
      textBaseline: TextBaseline.alphabetic,
      textDirection: TextDirection.rtl,
      children: parts,
    );
  }

}

/// تحليل صفحات المصحف في isolate منفصل. بيتنادى من [MushafData.load] بس.
({
  String basmala,
  List<List<List<Object>>> pages,
  List<List<List<int>>> ayahKeys,
})
parseMushafPages(String raw) {
  final map = jsonDecode(raw) as Map<String, dynamic>;
  final pages = [
    for (final p in map['pages'] as List)
      [for (final l in p as List) (l as List).cast<Object>()],
  ];
  return (
    basmala: map['basmala'] as String,
    pages: pages,
    ayahKeys: MushafData._keys(pages),
  );
}
