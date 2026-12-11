import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:wakelock_plus/wakelock_plus.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../core/app_state.dart';
import '../../data/ayah_extras.dart';
import '../../data/quran_repo.dart';
import '../../data/reciters_repo.dart';
import 'ayah_player_screen.dart';
import '../../core/format.dart';
import '../../data/site_quran.dart';
import 'ayah_card_screen.dart';
import 'mushaf_page.dart';
import 'mushaf_reader_screen.dart';
import '../../core/keep_awake.dart';
import '../../theme/maab_theme.dart';

/// قارئ الموقع سابقًا كان بألوانه الخاصة (`css/style.css` في مستودع الموقع).
/// بعد الهجرة بيستخدم لوحة رشاد [MaabPalette] في الوضعين: خلفية عاجية/خضراء
/// غامقة، وسطح ورقي/أخضر، ونص حبر/كريمي، وذهبي للتمييز فقط.

const _fsKey = 'siteReaderFs';
const _lastSurahKey = 'siteLastSurah';
const _lastAyahKey = 'siteLastAyah';

/// فهرس سور مصحف الموقع.
class SiteQuranIndexScreen extends StatefulWidget {
  const SiteQuranIndexScreen({super.key, this.pick = false});

  /// لما تكون true الشاشة بترجع رقم السورة بدل ما تفتحها (اختيار سورة).
  final bool pick;

  @override
  State<SiteQuranIndexScreen> createState() => _SiteQuranIndexScreenState();
}

class _SiteQuranIndexScreenState extends State<SiteQuranIndexScreen> {
  String _query = '';
  int? _lastSurah;
  int? _lastAyah;

  @override
  void initState() {
    super.initState();
    applyKeepAwake();
    SiteQuran.i.load().then((_) {
      if (mounted) setState(() {});
    });
    SharedPreferences.getInstance().then((p) {
      if (!mounted) return;
      setState(() {
        _lastSurah = p.getInt(_lastSurahKey);
        _lastAyah = p.getInt(_lastAyahKey);
      });
    });
  }

  void _open(int n) {
    if (widget.pick) {
      Navigator.of(context).pop(n);
      return;
    }
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => MushafReaderScreen(initialSurah: n),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final p = MaabTheme.paletteOf(context);
    final theme = Theme.of(context);
    final q = SiteQuran.i;
    final list = q.ready
        ? q.surahs
            .where((s) =>
                _query.isEmpty ||
                s.name.contains(_query) ||
                s.n.toString() == _query)
            .toList()
        : const <SiteSurah>[];
    return Scaffold(
      backgroundColor: p.bg,
      appBar: AppBar(
        backgroundColor: p.bg,
        surfaceTintColor: Colors.transparent,
        foregroundColor: p.text,
        iconTheme: IconThemeData(color: p.goldInk),
        title: const Text('المصحف'),
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(58),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(18, 0, 18, 12),
            child: TextField(
              textAlign: TextAlign.right,
              style: TextStyle(color: p.text),
              onChanged: (v) => setState(() => _query = v.trim()),
              decoration: InputDecoration(
                hintText: 'ابحث باسم السورة أو رقمها',
                hintStyle: TextStyle(color: p.muted),
                prefixIcon: Icon(Icons.search_rounded, color: p.goldInk),
                filled: true,
                fillColor: p.surface,
                contentPadding: const EdgeInsets.symmetric(vertical: 4),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(16),
                  borderSide: BorderSide.none,
                ),
              ),
            ),
          ),
        ),
      ),
      body: !q.ready
          ? Center(child: CircularProgressIndicator(color: p.gold))
          : ListView.separated(
              padding: const EdgeInsets.fromLTRB(20, 4, 20, 28),
              itemCount: list.length + (_lastSurah != null && _query.isEmpty ? 1 : 0),
              separatorBuilder: (_, i) => const SizedBox(height: 8),
              itemBuilder: (context, i) {
                if (_lastSurah != null && _query.isEmpty) {
                  if (i == 0) return _resumeCard(q);
                  i -= 1;
                }
                final s = list[i];
                return Material(
                  color: p.surface,
                  borderRadius: BorderRadius.circular(16),
                  child: InkWell(
                    borderRadius: BorderRadius.circular(16),
                    onTap: () => _open(s.n),
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
                      child: Row(
                        children: [
                          Container(
                            width: 40,
                            height: 40,
                            decoration: BoxDecoration(
                              color: p.gold.withValues(alpha: 0.14),
                              borderRadius: BorderRadius.circular(12),
                            ),
                            alignment: Alignment.center,
                            child: Text(
                              ar(s.n),
                              style: TextStyle(
                                color: p.goldInk,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  s.name,
                                  style: theme.textTheme.titleMedium?.copyWith(color: p.text),
                                ),
                                Text(
                                  '${s.type} · ${ar(s.count)} آية · الجزء ${ar(q.juzOf(s.n))}',
                                  style: theme.textTheme.bodySmall?.copyWith(color: p.muted),
                                ),
                              ],
                            ),
                          ),
                          Icon(Icons.chevron_right_rounded, color: p.goldInk),
                        ],
                      ),
                    ),
                  ),
                );
              },
            ),
    );
  }

  Widget _resumeCard(SiteQuran q) {
    final p = MaabTheme.paletteOf(context);
    final theme = Theme.of(context);
    final s = q.byNumber(_lastSurah!);
    return Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: () => _open(s.n),
        child: Container(
          padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: p.gold.withValues(alpha: 0.5)),
          ),
          child: Row(
            children: [
              Icon(Icons.play_circle_outline_rounded, color: p.goldInk),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('متابعة القراءة',
                        style: theme.textTheme.labelSmall?.copyWith(color: p.muted)),
                    Text(
                      '${s.name} · الآية ${ar(_lastAyah ?? 1)}',
                      style: theme.textTheme.titleMedium?.copyWith(color: p.text),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// قارئ السورة بنفس شكل قارئ الموقع: نصّ متصل، رقم كل آية بين ﴿ ﴾،
/// بسملة قبل أول آية (ما عدا الفاتحة والتوبة)، وحجم خط محفوظ.
class SiteSurahReaderScreen extends StatefulWidget {
  const SiteSurahReaderScreen({super.key, required this.surah, this.ayah});
  final int surah;
  final int? ayah;

  @override
  State<SiteSurahReaderScreen> createState() => _SiteSurahReaderScreenState();
}

class _SiteSurahReaderScreenState extends State<SiteSurahReaderScreen> {
  final List<TapGestureRecognizer> _recs = [];
  double _fs = 2.0;
  String _query = '';
  bool _searching = false;
  final TextEditingController _searchCtrl = TextEditingController();
  int? _selected;

  // ---- الانتقال لآية
  final ScrollController _scroll = ScrollController();
  final GlobalKey _textKey = GlobalKey();

  /// مدى الحروف (بداية، نهاية) لكل آية جوه النصّ الواحد، للانتقال والتظليل.
  final List<(int, int)> _ranges = <(int, int)>[];

  @override
  void initState() {
    super.initState();
    SiteQuran.i.load().then((_) {
      if (mounted) setState(() {});
    });
    SharedPreferences.getInstance().then((p) {
      if (!mounted) return;
      setState(() => _fs = p.getDouble(_fsKey) ?? 2.0);
    });
    if (widget.ayah != null) {
      _savePosition(widget.ayah!);
    }
  }

  @override
  void dispose() {
    WakelockPlus.disable();
    for (final r in _recs) {
      r.dispose();
    }
    _searchCtrl.dispose();
    _scroll.dispose();
    super.dispose();
  }

  /// التلاوة آية بآية بتتفتح في مشغّل الآيات الموجود أصلًا (نفس اللي في قارئ
  /// المصحف): بيشغّل ملف كل آية من everyayah ويظلّل الآية اللي بتتقرأ.
  Future<void> _openPlayer() async {
    final list = RecitersRepo.i.list;
    if (list.isEmpty) return;
    final key = AppScope.of(context).reciterKey;
    final reciter = list.firstWhere((r) => r.key == key, orElse: () => list.first);
    await Navigator.of(context).push(MaterialPageRoute(
      builder: (_) => AyahPlayerScreen(
        reciter: reciter,
        surah: QuranRepo.i.surah(widget.surah),
        startAyah: _selected ?? 1,
      ),
    ));
  }

  /// بينزّل الشاشة على الآية المطلوبة بنفس حساب تخطيط النصّ، مش بتخمين.
  void _scrollToAyah(int num) {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || !_scroll.hasClients) return;
      final ctx = _textKey.currentContext;
      if (ctx == null) return;
      final ro = ctx.findRenderObject();
      if (ro is! RenderParagraph || num < 1 || num > _ranges.length) return;
      final (start, end) = _ranges[num - 1];
      final boxes = ro.getBoxesForSelection(
        TextSelection(baseOffset: start, extentOffset: end),
      );
      if (boxes.isEmpty) return;
      final vp = RenderAbstractViewport.maybeOf(ro);
      if (vp == null) return;
      final base = vp.getOffsetToReveal(ro, 0.0).offset;
      final target = (base + boxes.first.top - 140)
          .clamp(0.0, _scroll.position.maxScrollExtent);
      _scroll.animateTo(target,
          duration: const Duration(milliseconds: 350), curve: Curves.easeOut);
    });
  }

  Future<void> _goToAyahDialog(SiteSurah s) async {
    final p = MaabTheme.paletteOf(context);
    final ctrl = TextEditingController();
    final n = await showDialog<int>(
      context: context,
      builder: (d) => AlertDialog(
        backgroundColor: p.surface,
        title: Text('اذهب لآية',
            style: Theme.of(d).textTheme.titleLarge?.copyWith(color: p.goldInk)),
        content: TextField(
          controller: ctrl,
          autofocus: true,
          keyboardType: TextInputType.number,
          textAlign: TextAlign.right,
          style: TextStyle(color: p.text),
          decoration: InputDecoration(
            hintText: 'رقم الآية من ١ إلى ${ar(s.ayahs.length)}',
            hintStyle: TextStyle(color: p.muted),
          ),
          onSubmitted: (v) => Navigator.of(d).pop(int.tryParse(v.trim())),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(d).pop(),
            child: Text('إلغاء', style: TextStyle(color: p.goldInk)),
          ),
          TextButton(
            onPressed: () => Navigator.of(d).pop(int.tryParse(ctrl.text.trim())),
            child: Text('انتقال', style: TextStyle(color: p.goldInk)),
          ),
        ],
      ),
    );
    if (n == null || n < 1 || n > s.ayahs.length) return;
    setState(() => _selected = n);
    _savePosition(n);
    _scrollToAyah(n);
  }

  Future<void> _setFs(double v) async {
    final next = v.clamp(1.2, 4.0);
    setState(() => _fs = next);
    final p = await SharedPreferences.getInstance();
    await p.setDouble(_fsKey, next);
  }

  Future<void> _savePosition(int ayah) async {
    final p = await SharedPreferences.getInstance();
    await p.setInt(_lastSurahKey, widget.surah);
    await p.setInt(_lastAyahKey, ayah);
    // نفس مخزن «أكمل من حيث وقفت» اللي كارت الاستئناف بيقرا منه، وإلا الكارت
    // ممكن يفتح صفحة غير اللي المستخدم وقف عليها.
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      if (!mounted) return;
      final st = AppScope.of(context);
      final name = QuranRepo.i.surah(widget.surah).shortName;
      // المصحف لازم يكون محمّل قبل الكتابة: من غيره بنعرف السورة والآية ومش
      // بنعرف الصفحة، فالصفحة تفضل قديمة والموضع بيضيع. بنحمّله هنا (نداء
      // تاني بيرجع فورًا) وبعدها بنكتب التلاتة مع بعض.
      try {
        if (!MushafData.i.loaded) await MushafData.i.load();
        await st.saveResume(
          page: MushafData.i.pageOf(widget.surah, ayah),
          surah: widget.surah,
          ayah: ayah,
          surahName: name,
        );
      } catch (_) {
        // لو التحميل فشل مش بنكتب نصّ موضع: أحسن من صفحة قديمة باسم جديد.
      }
    });
  }

  bool _matches(String ayahText) =>
      _query.isNotEmpty && _normalize(ayahText).contains(_normalize(_query));

  static String _normalize(String s) => s
      .replaceAll(RegExp(r'[\u064B-\u0652\u0670\u06D6-\u06ED\u0640]'), '')
      .replaceAll('أ', 'ا')
      .replaceAll('إ', 'ا')
      .replaceAll('آ', 'ا')
      .replaceAll('ٱ', 'ا')
      .replaceAll('ى', 'ي')
      .replaceAll('ة', 'ه')
      .replaceAll(' ', '');

  @override
  Widget build(BuildContext context) {
    final p = MaabTheme.paletteOf(context);
    final theme = Theme.of(context);
    final q = SiteQuran.i;
    if (!q.ready) {
      return Scaffold(
        backgroundColor: p.bg,
        body: Center(child: CircularProgressIndicator(color: p.gold)),
      );
    }
    final s = q.byNumber(widget.surah);
    final fsPx = _fs * 16;
    final hits = _query.isEmpty
        ? const <int>[]
        : [
            for (var i = 0; i < s.ayahs.length; i++)
              if (_matches(s.ayahs[i])) i + 1
          ];

    final base = TextStyle(
      fontFamily: 'QuranMushaf',
      fontSize: fsPx,
      height: 2.6,
      color: p.text,
    );

    final spans = <InlineSpan>[];
    final ranges = <(int, int)>[];
    var len = 0;
    for (var i = 0; i < s.ayahs.length; i++) {
      final num = i + 1;
      final hit = hits.contains(num);
      final sel = _selected == num;
      final bg = sel
          ? p.gold.withValues(alpha: 0.35)
          : hit
              ? p.gold.withValues(alpha: 0.28)
              : null;
      final rec = TapGestureRecognizer()..onTap = () => _onAyah(s, num);
      _recs.add(rec);
      final body = '${s.ayahs[i]} ';
      final numTxt = '﴿${ar(num)}﴾ ';
      ranges.add((len, len + body.length + numTxt.length));
      len += body.length + numTxt.length;
      spans.add(TextSpan(
        text: body,
        recognizer: rec,
        style: base.copyWith(
          backgroundColor: bg,
          decoration: sel ? TextDecoration.underline : null,
          decorationColor: p.gold,
        ),
      ));
      spans.add(TextSpan(
        text: numTxt,
        recognizer: rec,
        style: base.copyWith(
          fontSize: fsPx * 0.7,
          color: p.goldInk,
          backgroundColor: bg,
        ),
      ));
    }

    _ranges
      ..clear()
      ..addAll(ranges);

    return Scaffold(
      backgroundColor: p.bg,
      appBar: AppBar(
        backgroundColor: p.bg,
        surfaceTintColor: Colors.transparent,
        foregroundColor: p.text,
        iconTheme: IconThemeData(color: p.goldInk),
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(s.name),
            Text(
              '${s.type} · ${ar(s.count)} آية · الجزء ${ar(q.juzOf(s.n))}',
              style: theme.textTheme.labelSmall?.copyWith(color: p.muted),
            ),
          ],
        ),
        actions: [
          IconButton(
            tooltip: 'تلاوة آية بآية',
            icon: Icon(Icons.play_circle_outline_rounded, color: p.goldInk),
            onPressed: _openPlayer,
          ),
          IconButton(
            tooltip: 'اذهب لآية',
            icon: Icon(Icons.pin_rounded, color: p.goldInk),
            onPressed: () => _goToAyahDialog(s),
          ),
          IconButton(
            tooltip: 'بحث في السورة',
            icon: Icon(_searching ? Icons.close_rounded : Icons.search_rounded, color: p.goldInk),
            onPressed: () => setState(() {
              _searching = !_searching;
              if (!_searching) {
                _query = '';
                _searchCtrl.clear();
              }
            }),
          ),
          IconButton(
            tooltip: 'تصغير الخط',
            icon: Icon(Icons.text_decrease_rounded, color: p.goldInk),
            onPressed: _fs <= 1.2 ? null : () => _setFs(_fs - 0.2),
          ),
          IconButton(
            tooltip: 'تكبير الخط',
            icon: Icon(Icons.text_increase_rounded, color: p.goldInk),
            onPressed: _fs >= 4.0 ? null : () => _setFs(_fs + 0.2),
          ),
        ],
      ),
      body: Column(
        children: [
          if (_searching)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 4),
              child: TextField(
                controller: _searchCtrl,
                autofocus: true,
                textAlign: TextAlign.right,
                style: TextStyle(color: p.text),
                onChanged: (v) => setState(() => _query = v.trim()),
                decoration: InputDecoration(
                  hintText: 'ابحث داخل السورة',
                  hintStyle: TextStyle(color: p.muted),
                  filled: true,
                  fillColor: p.surfaceAlt,
                  isDense: true,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                    borderSide: BorderSide.none,
                  ),
                ),
              ),
            ),
          if (_query.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(bottom: 4),
              child: Text(
                hits.isEmpty ? 'مفيش نتيجة' : '${ar(hits.length)} نتيجة',
                style: theme.textTheme.labelSmall?.copyWith(color: p.goldInk),
              ),
            ),
          Expanded(
            child: SingleChildScrollView(
              controller: _scroll,
              padding: const EdgeInsets.fromLTRB(24, 8, 24, 40),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (s.hasBasmala)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 10),
                      child: Text(
                        'بِسْمِ ٱللَّهِ ٱلرَّحْمَٰنِ ٱلرَّحِيمِ',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontFamily: 'QuranMushaf',
                          fontSize: fsPx * 0.9,
                          color: p.goldInk,
                        ),
                      ),
                    ),
                  Directionality(
                    textDirection: TextDirection.rtl,
                    child: RichText(
                      key: _textKey,
                      textAlign: TextAlign.justify,
                      text: TextSpan(children: spans),
                    ),
                  ),
                ],
              ),
            ),
          ),
          _AudioBar(
            reciter: RecitersRepo.i.byKey(AppScope.of(context).reciterKey).name,
            onPlay: _openPlayer,
            onNextSurah: widget.surah >= 114
                ? null
                : () => Navigator.of(context).pushReplacement(
                      MaterialPageRoute(
                        builder: (_) =>
                            SiteSurahReaderScreen(surah: widget.surah + 1),
                      ),
                    ),
          ),
        ],
      ),
    );
  }

  /// الترجمة الإنجليزية لآية واحدة (وقت التشغيل، من alquran.cloud).
  Future<void> _showEnglish(SiteSurah s, int num) async {
    final p = MaabTheme.paletteOf(context);
    await showModalBottomSheet<void>(
      context: context,
      backgroundColor: p.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
      ),
      builder: (sheet) => SafeArea(
        child: FutureBuilder<List<String>?>(
          future: AyahExtras.englishSurah(s.n),
          builder: (c, snap) {
            if (snap.connectionState != ConnectionState.done) {
              return Padding(
                padding: const EdgeInsets.all(28),
                child: Center(child: CircularProgressIndicator(color: p.gold)),
              );
            }
            final list = snap.data;
            final text =
                (list != null && num - 1 < list.length) ? list[num - 1] : null;
            return SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    'الترجمة الإنجليزية — ${s.name} · ${ar(num)}',
                    style: Theme.of(c).textTheme.titleMedium?.copyWith(color: p.goldInk),
                  ),
                  const SizedBox(height: 12),
                  Directionality(
                    textDirection: TextDirection.ltr,
                    child: Text(
                      text ??
                          'مش متاح دلوقتي — الترجمة محتاجة اتصالًا بالإنترنت.',
                      style: Theme.of(c).textTheme.bodyLarge?.copyWith(
                        height: 1.9,
                        color: text == null ? p.goldInk : p.text,
                      ),
                    ),
                  ),
                  const SizedBox(height: 14),
                  Text(
                    '${AyahExtras.creditEnglish} — ترجمة معاني، مش القرآن نفسه.',
                    style: Theme.of(c).textTheme.labelSmall?.copyWith(height: 1.7, color: p.muted),
                  ),
                ],
              ),
            );
          },
        ),
      ),
    );
  }

  /// كلمة بكلمة: كارت لكل كلمة (النصّ، المعنى، النطق) — وقت التشغيل.
  Future<void> _showWords(SiteSurah s, int num) async {
    final p = MaabTheme.paletteOf(context);
    await showModalBottomSheet<void>(
      context: context,
      backgroundColor: p.surface,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
      ),
      builder: (sheet) => SafeArea(
        child: FutureBuilder<List<WordInfo>?>(
          future: AyahExtras.words(s.n, num),
          builder: (c, snap) {
            if (snap.connectionState != ConnectionState.done) {
              return Padding(
                padding: const EdgeInsets.all(28),
                child: Center(child: CircularProgressIndicator(color: p.gold)),
              );
            }
            final words = snap.data;
            return SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    'كلمة بكلمة — ${s.name} · ${ar(num)}',
                    style: Theme.of(c).textTheme.titleMedium?.copyWith(color: p.goldInk),
                  ),
                  const SizedBox(height: 12),
                  if (words == null)
                    Text(
                      'مش متاح دلوقتي — كلمة بكلمة محتاجة اتصالًا بالإنترنت.',
                      style: Theme.of(c).textTheme.bodyMedium?.copyWith(color: p.goldInk),
                    )
                  else
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        for (final w in words)
                          Container(
                            width: 112,
                            padding: const EdgeInsets.symmetric(
                                horizontal: 8, vertical: 8),
                            decoration: BoxDecoration(
                              color: p.bg,
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(
                                  color: p.gold.withValues(alpha: 0.35)),
                            ),
                            child: Column(
                              children: [
                                Text(
                                  w.text,
                                  textAlign: TextAlign.center,
                                  style: TextStyle(
                                    fontFamily: 'QuranMushaf',
                                    fontSize: 18,
                                    color: p.text,
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  w.meaning,
                                  textDirection: TextDirection.ltr,
                                  textAlign: TextAlign.center,
                                  style: Theme.of(c).textTheme.labelSmall?.copyWith(height: 1.5, color: p.goldInk),
                                ),
                                if (w.translit.isNotEmpty)
                                  Text(
                                    w.translit,
                                    textDirection: TextDirection.ltr,
                                    textAlign: TextAlign.center,
                                    style: Theme.of(c).textTheme.labelSmall?.copyWith(fontSize: 10, height: 1.5, color: p.muted),
                                  ),
                              ],
                            ),
                          ),
                      ],
                    ),
                  const SizedBox(height: 14),
                  Text(
                    AyahExtras.creditWords,
                    style: Theme.of(c).textTheme.labelSmall?.copyWith(color: p.muted),
                  ),
                ],
              ),
            );
          },
        ),
      ),
    );
  }

  Future<void> _onAyah(SiteSurah s, int num) async {
    final p = MaabTheme.paletteOf(context);
    setState(() => _selected = num);
    await _savePosition(num);
    if (!mounted) return;
    await showModalBottomSheet<void>(
      context: context,
      backgroundColor: p.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
      ),
      builder: (sheet) {
        final text = s.ayahs[num - 1];
        final fav = AppScope.of(context).isFavourite('quran', '${s.n}:$num');
        Widget item(IconData icon, String label, VoidCallback onTap) => ListTile(
              iconColor: p.goldInk,
              textColor: p.text,
              leading: Icon(icon, color: p.goldInk),
              title: Text(label),
              onTap: onTap,
            );
        return SafeArea(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 14, 20, 6),
                child: Text(
                  '${s.name} · الآية ${ar(num)}',
                  style: Theme.of(sheet).textTheme.titleMedium?.copyWith(color: p.goldInk),
                ),
              ),
              item(Icons.copy_rounded, 'نسخ', () async {
                await Clipboard.setData(
                    ClipboardData(text: '$text ﴿${ar(num)}﴾ — ${s.name}'));
                if (sheet.mounted) Navigator.of(sheet).pop();
                if (mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text('تم النسخ')));
                }
              }),
              item(Icons.share_rounded, 'مشاركة', () async {
                await Clipboard.setData(
                    ClipboardData(text: '$text ﴿${ar(num)}﴾ — ${s.name}'));
                if (sheet.mounted) Navigator.of(sheet).pop();
                if (mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text('تم النسخ للمشاركة')));
                }
              }),
              item(
                  fav ? Icons.bookmark_rounded : Icons.bookmark_border_rounded,
                  fav ? 'إزالة العلامة' : 'علامة', () {
                AppScope.of(context).toggleFavourite('quran', '${s.n}:$num');
                Navigator.of(sheet).pop();
              }),
              item(Icons.image_rounded, 'صورة للمشاركة', () {
                Navigator.of(sheet).pop();
                Navigator.of(context).push(MaterialPageRoute(
                  builder: (_) =>
                      AyahCardScreen(surah: s.n, ayah: num),
                ));
              }),
              item(Icons.translate_rounded, 'الترجمة الإنجليزية', () {
                Navigator.of(sheet).pop();
                _showEnglish(s, num);
              }),
              item(Icons.text_fields_rounded, 'كلمة بكلمة', () {
                Navigator.of(sheet).pop();
                _showWords(s, num);
              }),
              item(Icons.menu_book_rounded, 'التفسير الميسر', () async {
                Navigator.of(sheet).pop();
                final t = await SiteQuran.i.tafsir(s.n, num);
                if (!mounted) return;
                showDialog<void>(
                  context: context,
                  builder: (d) => Directionality(
                    textDirection: TextDirection.rtl,
                    child: AlertDialog(
                      backgroundColor: p.surface,
                      title: Text('التفسير الميسر — ${ar(num)}',
                          style: TextStyle(color: p.goldInk)),
                      content: SingleChildScrollView(
                        child: Text(
                          t.isEmpty ? 'التفسير غير متاح لهذه الآية.' : t,
                          style: TextStyle(
                              color: p.text, height: 2.0, fontSize: 15),
                        ),
                      ),
                      actions: [
                        TextButton(
                          onPressed: () => Navigator.of(d).pop(),
                          child: Text('إغلاق',
                              style: TextStyle(color: p.goldInk)),
                        ),
                      ],
                    ),
                  ),
                );
              }),
              const SizedBox(height: 8),
            ],
          ),
        );
      },
    );
  }
}


/// شريط التشغيل أسفل شاشة القراءة: القارئ الحالي، استماع، والسورة اللي بعدها.
class _AudioBar extends StatelessWidget {
  const _AudioBar({
    required this.reciter,
    required this.onPlay,
    this.onNextSurah,
  });

  final String reciter;
  final VoidCallback onPlay;
  final VoidCallback? onNextSurah;

  @override
  Widget build(BuildContext context) {
    final p = MaabTheme.paletteOf(context);
    final theme = Theme.of(context);
    return Container(
      padding: const EdgeInsets.fromLTRB(12, 8, 12, 10),
      decoration: BoxDecoration(
        color: p.surface,
        border: Border(top: BorderSide(color: p.gold.withValues(alpha: 0.2))),
      ),
      child: SafeArea(
        top: false,
        child: Row(
          children: [
            Material(
              color: p.gold,
              shape: const CircleBorder(),
              child: InkWell(
                customBorder: const CircleBorder(),
                onTap: onPlay,
                child: const SizedBox(
                  width: 42,
                  height: 42,
                  child: Icon(Icons.play_arrow_rounded,
                      // أيقونة غامقة ثابتة على الدائرة الذهبية في الوضعين.
                      color: MaabColors.green900, size: 26),
                ),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('الاستماع آية بآية',
                      style: theme.textTheme.labelMedium?.copyWith(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w600,
                          color: p.text)),
                  const SizedBox(height: 1),
                  Text(
                    reciter.isEmpty ? 'اختر قارئًا من الشريط' : reciter,
                    style: theme.textTheme.labelSmall?.copyWith(color: p.muted),
                  ),
                ],
              ),
            ),
            IconButton(
              tooltip: 'السورة التالية',
              onPressed: onNextSurah,
              icon: Icon(Icons.skip_next_rounded, color: p.goldInk),
            ),
          ],
        ),
      ),
    );
  }

}

