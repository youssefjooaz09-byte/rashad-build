import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

import '../../core/format.dart';
import '../../data/site_quran.dart';
import '../../theme/maab_theme.dart';

/// كارت صورة للآية — نفس تصميم مولّد الصور في الموقع (`js/p6.js`):
/// خلفية خضراء غامقة بتدرّج، نقش نجمة ذهبية شفّاف، إطار ذهبي مزدوج، «رشاد» فوق،
/// الآية في النص، والمصدر تحت. الأحجام هي أحجام الموقع نفسها.
///
/// ألوان الكارت المصدَّر نفسه ثابتة في الوضعين (أخضر غامق + ذهبي + كريمي)
/// لأنها صورة تُشارَك وتتحفظ، مش واجهة تتبع ثيم الوضع؛ واجهة الشاشة حولها
/// (الخلفية وشريط التطبيق والأزرار) بتستخدم لوحة الوضع الحالي [MaabPalette].

class AyahCardSize {
  const AyahCardSize(this.label, this.w, this.h);
  final String label;
  final int w;
  final int h;
}

const kAyahCardSizes = <AyahCardSize>[
  AyahCardSize('مربع للمشاركة ١٠٨٠×١٠٨٠', 1080, 1080),
  AyahCardSize('موبايل ١٠٨٠×١٩٢٠', 1080, 1920),
  AyahCardSize('كمبيوتر ١٩٢٠×١٠٨٠', 1920, 1080),
];

class AyahCardScreen extends StatefulWidget {
  const AyahCardScreen({
    super.key,
    required this.surah,
    required this.ayah,
  });

  final int surah;
  final int ayah;

  @override
  State<AyahCardScreen> createState() => _AyahCardScreenState();
}

class _AyahCardScreenState extends State<AyahCardScreen> {
  final GlobalKey _cardKey = GlobalKey();
  int _size = 0;
  bool _busy = false;

  Future<File?> _png() async {
    final boundary =
        _cardKey.currentContext?.findRenderObject() as RenderRepaintBoundary?;
    if (boundary == null) return null;
    final image = await boundary.toImage(pixelRatio: 1);
    final data = await image.toByteData(format: ui.ImageByteFormat.png);
    if (data == null) return null;
    final dir = await getTemporaryDirectory();
    final file = File('${dir.path}/maab-ayah-${widget.surah}-${widget.ayah}.png');
    await file.writeAsBytes(data.buffer.asUint8List());
    return file;
  }

  Future<void> _share() async {
    setState(() => _busy = true);
    try {
      final f = await _png();
      if (f != null && mounted) {
        await SharePlus.instance.share(ShareParams(files: [XFile(f.path)]));
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _save() async {
    setState(() => _busy = true);
    try {
      final f = await _png();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(f == null
              ? 'تعذّر إنشاء الصورة'
              : 'تم حفظ الصورة في ${f.path}'),
        ),
      );
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = MaabTheme.paletteOf(context);
    final q = SiteQuran.i;
    if (!q.ready) {
      return Scaffold(
        backgroundColor: p.bg,
        body: Center(child: CircularProgressIndicator(color: p.gold)),
      );
    }
    final s = q.byNumber(widget.surah);
    final size = kAyahCardSizes[_size];
    // رقم الآية وحدة واحدة بعد آخر كلمة، زي ما بيظهر في قارئ الموقع
    // (`span.en` جوه `.ay`)، مش قوسين حوالين الآية كلها.
    final text = '${s.ayahs[widget.ayah - 1]} ﴿${ar(widget.ayah)}﴾';
    final src = 'سورة ${s.name} · الآية ${ar(widget.ayah)} · مصحف المدينة (حفص)';

    return Scaffold(
      backgroundColor: p.bg,
      appBar: AppBar(
        backgroundColor: p.bg,
        surfaceTintColor: Colors.transparent,
        foregroundColor: p.text,
        iconTheme: IconThemeData(color: p.goldInk),
        title: const Text('صورة للمشاركة'),
      ),
      body: Column(
        children: [
          Expanded(
            child: Center(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: AspectRatio(
                  aspectRatio: size.w / size.h,
                  child: FittedBox(
                    child: RepaintBoundary(
                      key: _cardKey,
                      child: SizedBox(
                        width: size.w.toDouble(),
                        height: size.h.toDouble(),
                        child: CustomPaint(
                          painter: _AyahCardPainter(text: text, src: src),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
            child: Wrap(
              spacing: 8,
              runSpacing: 8,
              alignment: WrapAlignment.center,
              children: [
                for (var i = 0; i < kAyahCardSizes.length; i++)
                  ChoiceChip(
                    label: Text(kAyahCardSizes[i].label,
                        style: const TextStyle(fontSize: 12)),
                    selected: _size == i,
                    onSelected: (_) => setState(() => _size = i),
                    selectedColor: p.gold,
                    backgroundColor: p.surface,
                    labelStyle: TextStyle(
                        // نص غامق ثابت على الشريحة الذهبية المختارة في الوضعين.
                        color: _size == i ? MaabColors.green900 : p.text, fontSize: 12),
                    side: BorderSide(color: p.gold, width: 0.6),
                  ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 20),
            child: Row(
              children: [
                Expanded(
                  child: FilledButton.icon(
                    onPressed: _busy ? null : _share,
                    icon: const Icon(Icons.share_rounded),
                    label: const Text('مشاركة'),
                    style: FilledButton.styleFrom(
                      backgroundColor: p.gold,
                      // نص غامق ثابت على الذهبي في الوضعين، مثل MaabGoldButton.
                      foregroundColor: MaabColors.green900,
                      minimumSize: const Size.fromHeight(48),
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: _busy ? null : _save,
                    icon: const Icon(Icons.download_rounded),
                    label: const Text('تنزيل'),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: p.text,
                      side: BorderSide(color: p.gold),
                      minimumSize: const Size.fromHeight(48),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// تباعد السطور: الموقع في القارئ بيستخدم 2.6، والكارت عنده 1.75 — بس
/// 1.75 بيخلّي تشكيل السطر يلمس اللي بعده، فبنستخدم 2.6 زي القارئ.
const double _lh = 2.6;

class _AyahCardPainter extends CustomPainter {
  _AyahCardPainter({required this.text, required this.src});
  final String text;
  final String src;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final minSide = w < h ? w : h;

    // ١ · الخلفية: تدرّج خطّي + وهج مركزي (زي الموقع بالظبط).
    final bg = Paint()
      ..shader = ui.Gradient.linear(
        Offset.zero,
        Offset(w * 0.4, h),
        [MaabColors.green900, MaabColors.green900],
      );
    canvas.drawRect(Rect.fromLTWH(0, 0, w, h), bg);
    final glow = Paint()
      ..shader = ui.Gradient.radial(
        Offset(w / 2, h * 0.4),
        (w > h ? w : h) * 0.7,
        [const Color(0x1AFFFFFF), const Color(0x40000000)],
        [0, 1],
      );
    canvas.drawRect(Rect.fromLTWH(0, 0, w, h), glow);

    // ٢ · نقش النجمة: مربّعين متقاطعين في كل خلية، ذهبي شفّاف.
    final u = (w > h ? w : h) / 14;
    final star = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2
      ..color = MaabColors.gold500.withValues(alpha: 0.18);
    for (var y = 0.0; y < h + u; y += u) {
      for (var x = 0.0; x < w + u; x += u) {
        canvas.save();
        canvas.translate(x, y);
        canvas.drawRect(
            Rect.fromCenter(center: Offset.zero, width: u * 0.64, height: u * 0.64),
            star);
        canvas.rotate(0.7853981634);
        canvas.drawRect(
            Rect.fromCenter(center: Offset.zero, width: u * 0.64, height: u * 0.64),
            star);
        canvas.restore();
      }
    }

    // ٣ · الإطار الذهبي المزدوج.
    final m = minSide * 0.04;
    final frame = Paint()
      ..style = PaintingStyle.stroke
      ..color = MaabColors.gold500.withValues(alpha: 0.9);
    canvas.drawRect(
        Rect.fromLTWH(m, m, w - 2 * m, h - 2 * m), frame..strokeWidth = 6);
    canvas.drawRect(
        Rect.fromLTWH(m * 1.6, m * 1.6, w - 3.2 * m, h - 3.2 * m),
        frame..strokeWidth = 2);

    // حشو أقل شوية من الموقع (0.12) عشان الخط يبقى أكبر والكارت المربع
    // هو الافتراضي اللي بيتشارك.
    final pad = minSide * 0.095;

    // ٤ · «رشاد» فوق.
    _drawText(
      canvas,
      'رشاد',
      family: 'Tajawal',
      weight: FontWeight.w700,
      fontSize: minSide * 0.035,
      color: MaabColors.gold500,
      maxWidth: w - pad * 2,
      centerX: w / 2,
      baseline: pad * 0.85,
    );

    // ٥ · الآية: أكبر حجم يخلّي النصّ داخل الكارت، بخط المصحف.
    final maxW = w - pad * 2;
    final maxH = h - pad * 2.6;
    var fs = minSide * 0.07;
    List<String> lines = const [];
    while (fs >= 26) {
      lines = _wrap(text, fs, maxW);
      if (lines.length * fs * _lh <= maxH) break;
      fs -= 2;
    }
    if (fs < 26) {
      // مش هنقصّ النصّ: نعرضه كامل بأصغر حجم مقبول.
      fs = 26;
      lines = _wrap(text, fs, maxW);
    }
    final lh = fs * _lh;
    final total = lines.length * lh;
    final first = (h - total) / 2 + lh * 0.7 + pad * 0.1;
    for (var i = 0; i < lines.length; i++) {
      _drawText(
        canvas,
        lines[i],
        family: 'QuranMushaf',
        fontSize: fs,
        color: MaabColors.onGreen,
        maxWidth: maxW,
        centerX: w / 2,
        baseline: first + i * lh,
      );
    }

    // ٦ · المصدر تحت.
    _drawText(
      canvas,
      src,
      family: 'Tajawal',
      fontSize: minSide * 0.032,
      color: MaabColors.gold500,
      maxWidth: w - pad * 2,
      centerX: w / 2,
      baseline: h - pad * 0.8,
    );
  }

  void _drawText(
    Canvas canvas,
    String text, {
    required String family,
    required double fontSize,
    required Color color,
    required double maxWidth,
    required double centerX,
    required double baseline,
    FontWeight weight = FontWeight.w400,
  }) {
    final tp = TextPainter(
      text: TextSpan(
        text: text,
        style: TextStyle(
          fontFamily: family,
          fontSize: fontSize,
          color: color,
          fontWeight: weight,
        ),
      ),
      textDirection: TextDirection.rtl,
      textAlign: TextAlign.center,
    )..layout(maxWidth: maxWidth);
    final top = baseline -
        tp.computeDistanceToActualBaseline(TextBaseline.alphabetic);
    tp.paint(canvas, Offset(centerX - tp.width / 2, top));
  }

  List<String> _wrap(String text, double fontSize, double maxWidth) {
    final words = text.split(RegExp(r'\s+'));
    final lines = <String>[];
    var cur = '';
    for (final word in words) {
      final candidate = cur.isEmpty ? word : '$cur $word';
      final tp = TextPainter(
        text: TextSpan(
          text: candidate,
          style: TextStyle(fontFamily: 'QuranMushaf', fontSize: fontSize),
        ),
        textDirection: TextDirection.rtl,
      )..layout();
      if (tp.width > maxWidth && cur.isNotEmpty) {
        lines.add(cur);
        cur = word;
      } else {
        cur = candidate;
      }
    }
    if (cur.isNotEmpty) lines.add(cur);
    return lines;
  }

  @override
  bool shouldRepaint(_AyahCardPainter old) =>
      old.text != text || old.src != src;
}

