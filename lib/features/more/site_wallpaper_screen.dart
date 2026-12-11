import 'dart:convert';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:http/http.dart' as http;
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

import '../../core/format.dart';
import '../../data/adhkar_repo.dart';
import '../../data/content.dart';
import '../../data/models.dart';
import '../../data/quran_repo.dart';
import '../../theme/maab_theme.dart';
import '../home/site_hero.dart';
import 'site_page.dart';

/// تصميم خلفية من تصاميم الموقع الستة: تدرّج + نقش.
class WpDesign {
  const WpDesign(this.name, this.from, this.to, this.ink, this.pattern);
  final String name;
  final Color from;
  final Color to;
  final Color ink;
  final String pattern;
}

const List<WpDesign> kWpDesigns = [
  WpDesign('كحلي ونجمة', Color(0xFF0E1A2B), Color(0xFF0E1A2B), Color(0xFFC5A66A), 'star'),
  WpDesign('بنفسجي وأقواس', Color(0xFF0E1A2B), Color(0xFF0E1A2B), Color(0xFFDDC99D), 'arch'),
  WpDesign('دوائر ذهبية', Color(0xFF0E1A2B), Color(0xFF0E1A2B), Color(0xFFD8B65C), 'circ'),
  WpDesign('غروب', Color(0xFF0E1A2B), Color(0xFFA0602A), Color(0xFFF0D38A), 'dots'),
  WpDesign('ورق فاتح', Color(0xFFF7F0DE), Color(0xFFEADFC0), Color(0xFF8A6D1F), 'star'),
  WpDesign('كحلي هادئ', Color(0xFF0E1A2B), Color(0xFF0E1A2B), Color(0xFFC5A66A), 'none'),
];

/// «مركز الخلفيات الإسلامية» بنفس صفحة الموقع: خلفية (تصميم أو صورة مسجد أو
/// منظر أو صورة من الجهاز)، تعتيم، نص (آية أو نص حر)، خط ولون وحجم، ثم حفظ
/// الصورة. كل الرسم على الجهاز ومفيش رفع لأي خادم.
class SiteWallpaperScreen extends StatefulWidget {
  const SiteWallpaperScreen({super.key});

  @override
  State<SiteWallpaperScreen> createState() => _SiteWallpaperScreenState();
}

class _SiteWallpaperScreenState extends State<SiteWallpaperScreen> {
  final _key = GlobalKey();
  List<Map<String, dynamic>> _mosques = const [];
  List<Map<String, dynamic>> _nature = const [];

  int _design = 0;
  Map<String, dynamic>? _mosque;
  Map<String, dynamic>? _scene;
  String? _devicePath;
  double _dim = 0.4;

  String _textMode = 'آية أو عدة آيات';
  int _surah = 1;
  int _from = 1;
  int _to = 7;
  String _custom = '';
  double _size = 1;
  int _colorIndex = 0;
  bool _busy = false;
  String? _saved;

  // ذكر
  int _dhikrCat = 0;
  int _dhikrItem = 0;
  // حديث
  int _bookIdx = 0;
  int _chapterIdx = 0;
  int _rowIdx = 0;
  List<List<dynamic>> _rows = const [];

  static const _colors = <String, Color>{
    'أبيض': Color(0xFFFFFFFF),
    'ذهبي': Color(0xFFC5A66A),
    'كريمي': Color(0xFFF5F0E6),
    'كحلي': Color(0xFF172B46),
  };

  @override
  void initState() {
    super.initState();
    for (final a in ['assets/data/mosques.json', 'assets/data/nature.json']) {
      rootBundle.loadString(a).then((raw) {
        final list = (jsonDecode(raw) as List).cast<Map<String, dynamic>>();
        if (!mounted) return;
        setState(() {
          if (a.contains('mosques')) {
            _mosques = list;
          } else {
            _nature = list;
          }
        });
      }).catchError((Object _) {});
    }
    final s = QuranRepo.i.surah(1);
    _to = s.ayahs.length.clamp(1, 7);
    AdhkarRepo.i.load().then((_) {
      if (mounted) setState(() {});
    }).catchError((Object _) {});
    ContentRepo.i.load().then((_) {
      if (mounted) setState(() {});
    }).catchError((Object _) {});
    _loadChapter();
  }

  Future<void> _loadChapter() async {
    final books = ContentRepo.i.books;
    if (books.isEmpty) return;
    final book = books[_bookIdx.clamp(0, books.length - 1)];
    if (book.chapters.isEmpty) return;
    final ch = book.chapters[_chapterIdx.clamp(0, book.chapters.length - 1)];
    try {
      final rows = await ContentRepo.i.chapter(book, ch);
      if (!mounted) return;
      setState(() {
        _rows = rows;
        _rowIdx = _rowIdx.clamp(0, rows.isEmpty ? 0 : rows.length - 1);
      });
    } catch (_) {}
  }

  String get _dhikrText {
    final cats = AdhkarRepo.i.categories;
    if (cats.isEmpty) return '';
    final c = cats[_dhikrCat.clamp(0, cats.length - 1)];
    if (c.items.isEmpty) return '';
    return c.items[_dhikrItem.clamp(0, c.items.length - 1)].text;
  }

  String get _hadithText {
    if (_rows.isEmpty) return '';
    final row = _rows[_rowIdx.clamp(0, _rows.length - 1)];
    return '${row[1]}';
  }

  String get _body {
    if (_textMode == 'بدون نص') return '';
    if (_textMode == 'نص أكتبه بنفسي') return _custom.trim();
    if (_textMode == 'ذكر') return _dhikrText;
    if (_textMode == 'حديث') return _hadithText;
    final s = QuranRepo.i.surah(_surah);
    final a = _from.clamp(1, s.ayahs.length);
    final b = _to.clamp(a, s.ayahs.length);
    return [for (var i = a; i <= b; i++) '${s.ayahs[i - 1].text} ﴿${ar(i)}﴾'].join(' ');
  }

  String get _credit {
    final m = _mosque;
    if (m != null) return '${m['t']} — ${m['by']} — ${m['lic']}';
    final n = _scene;
    if (n != null) return '${n['title']} — ${n['by']} — ${n['lic']}';
    return '';
  }

  Future<String?> _imagePath() async {
    if (_devicePath != null) return _devicePath;
    final url = _mosque?['src'] ?? _scene?['src'];
    if (url == null) return null;
    final dir = await getTemporaryDirectory();
    final f = File('${dir.path}/wp_${url.hashCode}.jpg');
    if (await f.exists() && await f.length() > 20000) return f.path;
    final r = await http.get(Uri.parse('$url'));
    if (r.statusCode != 200 || r.bodyBytes.length < 20000) {
      throw 'تعذّر تنزيل الصورة (${r.statusCode})';
    }
    await f.writeAsBytes(r.bodyBytes);
    return f.path;
  }

  Future<void> _save() async {
    setState(() {
      _busy = true;
      _saved = null;
    });
    try {
      await Future<void>.delayed(const Duration(milliseconds: 50));
      final boundary = _key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
      final image = await boundary.toImage(pixelRatio: 3);
      final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
      final dir = await getApplicationDocumentsDirectory();
      final f = File('${dir.path}/rashad-bg-${DateTime.now().millisecondsSinceEpoch}.png');
      await f.writeAsBytes(bytes!.buffer.asUint8List());
      if (!mounted) return;
      setState(() {
        _busy = false;
        _saved = f.path;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => _busy = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('تعذّر حفظ الصورة: $e')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = MaabTheme.paletteOf(context);
    return Stack(
      children: [
        const SitePageBackdrop(),
        ListView(
        padding: const EdgeInsets.fromLTRB(14, 8, 14, 28),
        children: [
          const SiteCrumbs(current: 'مركز الخلفيات الإسلامية'),
          const SiteSecTitle('مركز الخلفيات الإسلامية'),
          const SiteNoticeCard(
            'صمّم صورتك: اختر الخلفية (تصميم هندسي، أو صورة حقيقية من معرض '
            'المساجد، أو صورة من جهازك)، ثم النص والخط واللون والحجم. كل شيء '
            'يُرسم داخل جهازك ولا يُرفع أي شيء. عند استخدام صورة من المعرض '
            'يُكتب اسم المصور والترخيص على الصورة كما تشترط التراخيص.',
          ),
          AspectRatio(
            aspectRatio: 9 / 16,
            child: RepaintBoundary(
              key: _key,
              child: _preview(p),
            ),
          ),
          const SizedBox(height: 12),
          const SiteGroupTitle('١ · الخلفية'),
          SizedBox(
            height: 74,
            child: ListView(
              scrollDirection: Axis.horizontal,
              children: [
                for (var i = 0; i < kWpDesigns.length; i++)
                  _designTile(p, i),
              ],
            ),
          ),
          const SizedBox(height: 8),
          _picker(p, _sourceLabel, _sourceLabels, _pickSource),
          const SizedBox(height: 6),
          _sliderRow(p, 'تعتيم الصورة (لوضوح الكتابة)', _dim, 0, 0.85,
              (v) => setState(() => _dim = v)),
          const SiteGroupTitle('٢ · النص'),
          _picker(p, _textMode,
              const ['بدون نص', 'آية أو عدة آيات', 'ذكر', 'حديث', 'نص أكتبه بنفسي'],
              (v) => setState(() => _textMode = v)),
          if (_textMode == 'ذكر') ...[
            const SizedBox(height: 8),
            _picker(
                p,
                AdhkarRepo.i.categories.isEmpty
                    ? '—'
                    : AdhkarRepo.i.categories[_dhikrCat].title,
                [
                  for (final c in AdhkarRepo.i.categories) c.title,
                ], (v) {
              final i = AdhkarRepo.i.categories.indexWhere((c) => c.title == v);
              setState(() {
                _dhikrCat = i < 0 ? 0 : i;
                _dhikrItem = 0;
              });
            }),
            const SizedBox(height: 8),
            _picker(
                p,
                'الذكر ${ar(_dhikrItem + 1)}',
                [
                  if (AdhkarRepo.i.categories.isNotEmpty)
                    for (var i = 0;
                        i < AdhkarRepo.i.categories[_dhikrCat].items.length;
                        i++)
                      'الذكر ${ar(i + 1)}',
                ],
                (v) => setState(() => _dhikrItem =
                    AdhkarRepo.i.categories[_dhikrCat].items.indexWhere((it) =>
                                'الذكر ${ar(AdhkarRepo.i.categories[_dhikrCat].items.indexOf(it) + 1)}' ==
                                v) >=
                            0
                        ? AdhkarRepo.i.categories[_dhikrCat].items
                            .indexWhere((it) => 'الذكر ${ar(AdhkarRepo.i.categories[_dhikrCat].items.indexOf(it) + 1)}' == v)
                        : 0)),
          ],
          if (_textMode == 'حديث') ...[
            const SizedBox(height: 8),
            _picker(
                p,
                ContentRepo.i.books.isEmpty
                    ? '—'
                    : ContentRepo.i.books[_bookIdx].name,
                [for (final b in ContentRepo.i.books) b.name], (v) {
              final i = ContentRepo.i.books.indexWhere((b) => b.name == v);
              setState(() {
                _bookIdx = i < 0 ? 0 : i;
                _chapterIdx = 0;
                _rowIdx = 0;
              });
              _loadChapter();
            }),
            const SizedBox(height: 8),
            _picker(
                p,
                ContentRepo.i.books.isEmpty ||
                        ContentRepo.i.books[_bookIdx].chapters.isEmpty
                    ? '—'
                    : ContentRepo.i.books[_bookIdx].chapters[_chapterIdx].t,
                [
                  if (ContentRepo.i.books.isNotEmpty)
                    for (final c in ContentRepo.i.books[_bookIdx].chapters) c.t,
                ], (v) {
              final chs = ContentRepo.i.books[_bookIdx].chapters;
              final i = chs.indexWhere((c) => c.t == v);
              setState(() {
                _chapterIdx = i < 0 ? 0 : i;
                _rowIdx = 0;
              });
              _loadChapter();
            }),
          ],
          if (_textMode == 'آية أو عدة آيات') ...[
            const SizedBox(height: 8),
            _picker(p, QuranRepo.i.surah(_surah).name,
                [for (final s in QuranRepo.i.surahs) s.name], (v) {
              final s = QuranRepo.i.surahs.firstWhere((x) => x.name == v);
              setState(() {
                _surah = s.n;
                _from = 1;
                _to = s.ayahs.length.clamp(1, 7);
              });
            }),
            const SizedBox(height: 8),
            Row(children: [
              Expanded(child: _numField(p, 'من آية', _from, (v) => _from = v)),
              const SizedBox(width: 8),
              Expanded(child: _numField(p, 'إلى آية', _to, (v) => _to = v)),
            ]),
          ],
          if (_textMode == 'نص أكتبه بنفسي')
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              decoration: BoxDecoration(
                color: p.surface,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: p.border),
              ),
              child: TextField(
                maxLines: 4,
                onChanged: (v) => setState(() => _custom = v),
                style: TextStyle(fontFamily: MaabFonts.ui, fontSize: 14, color: p.text),
                decoration: InputDecoration(
                  isCollapsed: true,
                  border: InputBorder.none,
                  enabledBorder: InputBorder.none,
                  focusedBorder: InputBorder.none,
                  hintText: 'اكتب النص هنا',
                  hintStyle: TextStyle(color: p.muted),
                ),
              ),
            ),
          const SiteGroupTitle('٣ · الخط واللون والحجم'),
          Wrap(
            spacing: 6,
            children: [
              for (var i = 0; i < _colors.length; i++)
                GestureDetector(
                  onTap: () => setState(() => _colorIndex = i),
                  child: Container(
                    height: 40,
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: _colorIndex == i ? const Color(0xFF172B46) : p.surface,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: _colorIndex == i ? const Color(0xFFC5A66A) : p.border,
                      ),
                    ),
                    child: Text(
                      _colors.keys.elementAt(i),
                      style: TextStyle(
                        fontFamily: MaabFonts.ui,
                        fontSize: 13,
                        color: _colorIndex == i ? Colors.white : p.text,
                      ),
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 8),
          _sliderRow(p, 'حجم الخط', _size, 0.6, 1.8, (v) => setState(() => _size = v)),
          const SizedBox(height: 14),
          GestureDetector(
            onTap: _busy ? null : _save,
            child: Container(
              height: 52,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: p.isDark ? const Color(0xFFC5A66A) : const Color(0xFF172B46),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: const Color(0xFFC5A66A)),
              ),
              child: Text(
                _busy ? 'بنحفظ…' : 'حفظ الصورة',
                style: TextStyle(
                  fontFamily: MaabFonts.heading,
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                  color: p.isDark ? const Color(0xFF0E1A2B) : Colors.white,
                ),
              ),
            ),
          ),
          if (_saved != null) ...[
            const SizedBox(height: 10),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: p.surface,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: p.border),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text('الصورة محفوظة في:', style: TextStyle(fontSize: 12.5, color: p.muted)),
                  const SizedBox(height: 4),
                  SelectableText(_saved!,
                      textAlign: TextAlign.right,
                      style: TextStyle(fontSize: 11.5, color: p.text)),
                  Align(
                    alignment: Alignment.centerLeft,
                    child: TextButton.icon(
                      onPressed: () => SharePlus.instance.share(
                        ShareParams(files: [XFile(_saved!)], text: 'خلفية من رشاد'),
                      ),
                      icon: const Icon(Icons.ios_share, size: 18),
                      label: const Text('مشاركة / فتح الصورة'),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ],
        ),
      ],
    );
  }

  Future<void> _pickSource(String v) async {
    if (v == '— بدون صورة —') {
      setState(() {
        _mosque = null;
        _scene = null;
        _devicePath = null;
      });
      return;
    }
    if (v == 'صورة من جهازي') {
      final picked = await FilePicker.pickFiles(type: FileType.image);
      final path = picked.isEmpty ? null : picked.first.path;
      if (path == null || !mounted) return;
      setState(() {
        _devicePath = path;
        _mosque = null;
        _scene = null;
      });
      return;
    }
    if (v.startsWith('مسجد: ')) {
      final t = v.substring(6);
      setState(() {
        _mosque = _mosques.firstWhere((m) => m['t'] == t, orElse: () => _mosques.first);
        _scene = null;
        _devicePath = null;
      });
      return;
    }
    if (v.startsWith('منظر: ')) {
      final t = v.substring(6);
      setState(() {
        _scene = _nature.firstWhere((m) => m['title'] == t, orElse: () => _nature.first);
        _mosque = null;
        _devicePath = null;
      });
    }
  }

  String get _sourceLabel {
    if (_devicePath != null) return 'صورة من جهازي';
    if (_mosque != null) return 'مسجد: ${_mosque!['t']}';
    if (_scene != null) return 'منظر: ${_scene!['title']}';
    return '— بدون صورة —';
  }

  List<String> get _sourceLabels => [
        '— بدون صورة —',
        'صورة من جهازي',
        for (final m in _mosques) 'مسجد: ${m['t']}',
        for (final n in _nature) 'منظر: ${n['title']}',
      ];

  Widget _preview(MaabPalette p) {
    final d = kWpDesigns[_design];
    final text = _body;
    return Container(
      decoration: BoxDecoration(borderRadius: BorderRadius.circular(12)),
      clipBehavior: Clip.antiAlias,
      child: Stack(
        fit: StackFit.expand,
        children: [
          CustomPaint(painter: _WpPainter(d)),
          if (_devicePath != null || _mosque != null || _scene != null)
            FutureBuilder<String?>(
              future: _imagePath(),
              builder: (c, snap) {
                final path = snap.data;
                if (path == null) return const SizedBox.shrink();
                return Image.file(File(path), fit: BoxFit.cover);
              },
            ),
          if (_devicePath != null || _mosque != null || _scene != null)
            Container(color: Colors.black.withValues(alpha: _dim)),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 24),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                if (text.isNotEmpty)
                  Text(
                    text,
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontFamily: 'Amiri',
                      fontFamilyFallback: const ['QuranMushaf'],
                      fontSize: 18 * _size,
                      height: 1.9,
                      decoration: TextDecoration.none,
                      color: _colors.values.elementAt(_colorIndex),
                    ),
                  ),
                if (_credit.isNotEmpty) ...[
                  const Spacer(),
                  Text(
                    _credit,
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                        fontSize: 7.5,
                        color: Color(0xFFB9C2CE),
                        decoration: TextDecoration.none),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _designTile(MaabPalette p, int i) {
    final d = kWpDesigns[i];
    final on = _design == i && _mosque == null && _scene == null && _devicePath == null;
    return Padding(
      padding: const EdgeInsets.only(left: 6),
      child: GestureDetector(
        onTap: () => setState(() {
          _design = i;
          _mosque = null;
          _scene = null;
          _devicePath = null;
        }),
        child: Container(
          width: 92,
          padding: const EdgeInsets.all(6),
          decoration: BoxDecoration(
            color: p.surface,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: on ? const Color(0xFFC5A66A) : p.border, width: on ? 2 : 1),
          ),
          child: Column(
            children: [
              Container(
                height: 34,
                decoration: BoxDecoration(
                  gradient: LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter,
                      colors: [d.from, d.to]),
                  borderRadius: BorderRadius.circular(6),
                ),
              ),
              const SizedBox(height: 4),
              Text(d.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(fontFamily: MaabFonts.ui, fontSize: 9.5, color: p.text)),
            ],
          ),
        ),
      ),
    );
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
            value: items.contains(value) ? value : items.first,
            isExpanded: true,
            dropdownColor: p.surface,
            style: TextStyle(fontFamily: MaabFonts.ui, fontSize: 13.33, color: p.text),
            items: [
              for (final i in items)
                DropdownMenuItem<String>(value: i, child: Text(i, overflow: TextOverflow.ellipsis)),
            ],
            onChanged: (v) {
              if (v != null) onPick(v);
            },
          ),
        ),
      );

  Widget _numField(MaabPalette p, String hint, int value, ValueChanged<int> onSet) =>
      Container(
        padding: const EdgeInsets.symmetric(horizontal: 12),
        decoration: BoxDecoration(
          color: p.surface,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: p.border),
        ),
        child: TextFormField(
          initialValue: '$value',
          keyboardType: TextInputType.number,
          style: TextStyle(fontFamily: MaabFonts.ui, fontSize: 13.33, color: p.text),
          decoration: InputDecoration(
            isCollapsed: true,
            border: InputBorder.none,
            enabledBorder: InputBorder.none,
            focusedBorder: InputBorder.none,
            contentPadding: const EdgeInsets.symmetric(vertical: 12),
            hintText: hint,
            hintStyle: TextStyle(color: p.muted),
          ),
          onChanged: (v) {
            final n = int.tryParse(v);
            if (n != null) setState(() => onSet(n));
          },
        ),
      );

  Widget _sliderRow(MaabPalette p, String label, double value, double min, double max,
          ValueChanged<double> onSet) =>
      Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        decoration: BoxDecoration(
          color: p.surface,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: p.border),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(label,
                style: TextStyle(fontFamily: MaabFonts.ui, fontSize: 12.5, color: p.text)),
            Slider(value: value, min: min, max: max, onChanged: (v) => setState(() => onSet(v))),
          ],
        ),
      );
}

class _WpPainter extends CustomPainter {
  const _WpPainter(this.d);
  final WpDesign d;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    canvas.drawRect(
      rect,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [d.from, d.to],
        ).createShader(rect),
    );
    if (d.pattern == 'none') return;
    final ink = Paint()
      ..color = d.ink.withValues(alpha: 0.18)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.2;
    final u = size.shortestSide / 9;
    for (double y = 0; y < size.height + u; y += u) {
      for (double x = 0; x < size.width + u; x += u) {
        switch (d.pattern) {
          case 'star':
            canvas.save();
            canvas.translate(x, y);
            canvas.drawRect(Rect.fromCenter(center: Offset.zero, width: u * 0.64, height: u * 0.64), ink);
            canvas.rotate(0.785);
            canvas.drawRect(Rect.fromCenter(center: Offset.zero, width: u * 0.64, height: u * 0.64), ink);
            canvas.restore();
          case 'circ':
            canvas.drawCircle(Offset(x, y), u * 0.5, ink);
            canvas.drawCircle(Offset(x, y), u * 0.25, ink);
          case 'arch':
            final r = Rect.fromCenter(center: Offset(x, y), width: u * 0.9, height: u * 1.3);
            canvas.drawArc(r, 3.14159, 3.14159, false, ink);
          case 'dots':
            canvas.drawCircle(Offset(x, y), u * 0.12, ink..style = PaintingStyle.fill);
            ink.style = PaintingStyle.stroke;
        }
      }
    }
  }

  @override
  bool shouldRepaint(covariant _WpPainter old) => old.d != d;
}
