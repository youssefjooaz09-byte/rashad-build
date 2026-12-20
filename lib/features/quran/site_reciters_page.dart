import 'package:flutter/material.dart';

import '../../core/format.dart';
import '../../data/models.dart';
import '../../data/reciters_repo.dart';
import '../../theme/maab_theme.dart';
import '../home/site_hero.dart';
import '../more/site_page.dart';
import '../../data/egypt_reciters.dart';
import 'egypt_reciters_screen.dart';
import 'reciters_screen.dart';
import 'site_reciters_notice.dart';

/// تبويب «التلاوات» بنفس تصميم صفحة «قرّاء القرآن الكريم» في الموقع:
/// مسار، عنوان Amiri، كارت المقدمة، حقل البحث، شرائح التصنيف بكلمات الموقع،
/// سطر العدد، وبطاقات القرّاء. المحتوى من كتالوج التطبيق نفسه.
class SiteRecitersPage extends StatefulWidget {
  const SiteRecitersPage({super.key});

  @override
  State<SiteRecitersPage> createState() => _SiteRecitersPageState();
}

class _SiteRecitersPageState extends State<SiteRecitersPage> {
  /// شرائح الموقع بكلماتها وترتيبها.
  static const _cats = <String>[
    'الكل',
    'مرتل',
    'المصحف المجود',
    'المصحف كاملًا',
    'تسجيلات غير مكتملة',
    'أئمة الحرمين',
    'مدرسة التلاوة المصرية القديمة',
  ];

  String _q = '';
  String _cat = 'الكل';
  bool _ready = false;

  /// شريحة «مدرسة التلاوة المصرية القديمة» بتفتح التسجيلات اللي كانت في
  /// التطبيق قبل إعادة البناء (مقتطفات القراء المصريين) — مش فلتر على كتالوج
  /// mp3quran.
  bool get _isEgypt => _cat == 'مدرسة التلاوة المصرية القديمة';

  void _ensureEgypt() {
    if (EgyptReciters.i.loaded || EgyptReciters.i.failed) return;
    EgyptReciters.i.load().then((_) {
      if (mounted) setState(() {});
    }).catchError((Object _) {});
  }

  @override
  void initState() {
    super.initState();
    RecitersRepo.i.load().then((_) {
      if (mounted) setState(() => _ready = true);
    }).catchError((Object _) {
      if (mounted) setState(() => _ready = true);
    });
  }

  /// التصنيف من بيانات الكتالوج نفسه (رواية القارئ وعدد سوره).
  bool _matches(Reciter r, String cat) {
    switch (cat) {
      case 'مرتل':
        return r.riwaya.contains('مرتل');
      case 'المصحف المجود':
        return r.riwaya.contains('مجود');
      case 'المصحف كاملًا':
        return r.available.length == 114;
      case 'تسجيلات غير مكتملة':
        return r.available.isNotEmpty && r.available.length < 114;
      case 'أئمة الحرمين':
        return r.riwaya.contains('المسجد النبوي') ||
            r.riwaya.contains('المسجد الحرام');
      default:
        return false;
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = MaabTheme.paletteOf(context);
    final all = RecitersRepo.i.list;
    final q = _q.trim();
    if (_isEgypt) return _buildEgypt(p, q);
    final list = [
      for (final r in all)
        if (_matches(r, _cat) &&
            (q.isEmpty || r.name.contains(q) || r.riwaya.contains(q)))
          r,
    ];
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
                const SiteCrumbs(current: 'قرّاء القرآن الكريم'),
                const SiteSecTitle('قرّاء القرآن الكريم'),
                const SiteNoticeCard(siteRecitersNotice),
                Padding(
                  padding: const EdgeInsets.only(top: 10),
                  child: SiteSearchField(
                    hint: 'ابحث باسم القارئ...',
                    radius: 10,
                    verticalPadding: 7,
                    fontSize: 13.33,
                    lineHeight: 19 / 13.33,
                    onChanged: (v) => setState(() => _q = v),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.only(top: 10),
                  child: Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    children: [
                      for (final c in _cats) _chip(p, c),
                    ],
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.only(top: 6, bottom: 12),
                  child: Text(
                    _ready
                        ? '${ar(list.length)} من ${ar(all.length)} قارئ'
                        : 'بنحمّل القرّاء…',
                    style: TextStyle(
                      fontFamily: MaabFonts.ui,
                      fontSize: 14.4,
                      height: 27.36 / 14.4,
                      color: p.muted,
                    ),
                  ),
                ),
                if (list.isEmpty && _ready)
                  Padding(
                    padding: const EdgeInsets.only(top: 20),
                    child: Center(
                      child: Text(
                        'لا يوجد قارئ بهذا الوصف.',
                        style: TextStyle(
                          fontFamily: MaabFonts.ui,
                          fontSize: 14.4,
                          color: p.muted,
                        ),
                      ),
                    ),
                  ),
                for (final r in list) ...[
                  _card(p, r),
                  const SizedBox(height: 14),
                ],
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

  Widget _chip(MaabPalette p, String c) {
    final active = _cat == c;
    final bg = active
        ? (p.isDark ? const Color(0xFFBFC8D3) : const Color(0xFF263D58))
        : p.surface;
    final fg = active
        ? (p.isDark ? const Color(0xFF101C2C) : Colors.white)
        : (p.isDark ? p.text : const Color(0xFF263D58));
    return GestureDetector(
      onTap: () {
        setState(() => _cat = c);
        if (_isEgypt) _ensureEgypt();
      },
      child: Container(
        constraints: const BoxConstraints(minHeight: 44),
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 2),
        decoration: BoxDecoration(
          color: bg,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: active ? const Color(0xFFBFC8D3) : p.border,
          ),
        ),
        child: Align(
          alignment: Alignment.center,
          widthFactor: 1,
          heightFactor: 1,
          child: Text(
            c,
            style: TextStyle(
              fontFamily: MaabFonts.heading,
              fontSize: 13.12,
              fontWeight: FontWeight.w700,
              color: fg,
            ),
          ),
        ),
      ),
    );
  }

  /// صفحة المدرسة المصرية القديمة: نفس شكل صفحة الموقع لكن البطاقات هي
  /// تسجيلات التطبيق المحمّلة (مقتطفات القراء المصريين) مع مصدرها.
  Widget _buildEgypt(MaabPalette p, String q) {
    final all = EgyptReciters.i.list;
    final list = [
      for (final r in all)
        if (q.isEmpty ||
            r.name.contains(q) ||
            r.tracks.any((t) => t.title.contains(q)))
          r,
    ];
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
                      const SiteCrumbs(current: 'قرّاء القرآن الكريم'),
                      const SiteSecTitle('قرّاء القرآن الكريم'),
                      const SiteNoticeCard(siteRecitersNotice),
                      Padding(
                        padding: const EdgeInsets.only(top: 10),
                        child: SiteSearchField(
                          hint: 'ابحث باسم القارئ...',
                          radius: 10,
                          verticalPadding: 7,
                          fontSize: 13.33,
                          lineHeight: 19 / 13.33,
                          onChanged: (v) => setState(() => _q = v),
                        ),
                      ),
                      Padding(
                        padding: const EdgeInsets.only(top: 10),
                        child: Wrap(
                          spacing: 6,
                          runSpacing: 6,
                          children: [for (final c in _cats) _chip(p, c)],
                        ),
                      ),
                      Padding(
                        padding: const EdgeInsets.only(top: 6, bottom: 12),
                        child: Text(
                          EgyptReciters.i.failed
                              ? 'مش قادرين نحمّل التسجيلات.'
                              : (!EgyptReciters.i.loaded
                                  ? 'بنحمّل التسجيلات…'
                                  : '${ar(list.length)} قارئ · '
                                      '${ar(list.fold<int>(0, (a, r) => a + r.tracks.length))} تلاوة'),
                          style: TextStyle(
                            fontFamily: MaabFonts.ui,
                            fontSize: 14.4,
                            height: 27.36 / 14.4,
                            color: p.muted,
                          ),
                        ),
                      ),
                      for (final r in list) ...[
                        _egyptCard(p, r),
                        const SizedBox(height: 14),
                      ],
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

  Widget _egyptCard(MaabPalette p, EgyptReciter r) {
    return GestureDetector(
      onTap: () => Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (_) => EgyptReciterTracksScreen(reciter: r),
        ),
      ),
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: p.surface,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: p.border),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              r.name,
              style: TextStyle(
                fontFamily: MaabFonts.scripture,
                fontSize: 21.6,
                height: 41.04 / 21.6,
                fontWeight: FontWeight.w700,
                color: p.text,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              '${ar(r.tracks.length)} تلاوة · ${r.tracks.isEmpty ? "" : r.tracks.first.source}',
              style: TextStyle(
                fontFamily: MaabFonts.ui,
                fontSize: 14.4,
                height: 27.36 / 14.4,
                color: p.muted,
              ),
            ),
            if (r.note.isNotEmpty) ...[
              const SizedBox(height: 6),
              Text(
                r.note,
                style: TextStyle(
                  fontFamily: MaabFonts.ui,
                  fontSize: 13,
                  color: p.muted,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _card(MaabPalette p, Reciter r) {
    final photo = RecitersRepo.i.photos[r.key]?['p'];
    final initial = r.name.replaceFirst('الشيخ ', '').characters.first;
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: p.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: p.border),
        boxShadow: [
          BoxShadow(
            color: p.isDark
                ? const Color(0x260E1A2B)
                : const Color(0x12172B46),
            blurRadius: p.isDark ? 24 : 20,
            offset: Offset(0, p.isDark ? 8 : 6),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              ClipOval(
                child: SizedBox(
                  width: 48,
                  height: 48,
                  child: photo == null
                      ? Container(
                          decoration: const BoxDecoration(
                            gradient: LinearGradient(
                              begin: Alignment.topRight,
                              end: Alignment.bottomLeft,
                              colors: [Color(0xFF263D58), Color(0xFFBFC8D3)],
                            ),
                          ),
                          alignment: Alignment.center,
                          child: Text(
                            initial,
                            style: const TextStyle(
                              fontFamily: MaabFonts.scripture,
                              fontSize: 24,
                              color: Colors.white,
                            ),
                          ),
                        )
                      : Image.asset(photo, fit: BoxFit.cover),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  r.name,
                  style: TextStyle(
                    fontFamily: MaabFonts.scripture,
                    fontSize: 21.6,
                    height: 41.04 / 21.6,
                    fontWeight: FontWeight.w700,
                    color: p.text,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            '${ar(r.available.length)} سورة متاحة · ${r.riwaya}',
            style: TextStyle(
              fontFamily: MaabFonts.ui,
              fontSize: 14.4,
              height: 27.36 / 14.4,
              color: p.muted,
            ),
          ),
          const SizedBox(height: 10),
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: GestureDetector(
              onTap: () => Navigator.of(context).push(
                MaterialPageRoute<void>(builder: (_) => ReciterScreen(reciter: r)),
              ),
              child: Container(
                constraints: const BoxConstraints(minHeight: 44),
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 2),
                decoration: BoxDecoration(
                  color: p.isDark
                      ? const Color(0xFFBFC8D3)
                      : const Color(0xFF263D58),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: const Color(0xFFBFC8D3)),
                ),
                child: Align(
                  alignment: Alignment.center,
                  widthFactor: 1,
                  heightFactor: 1,
                  child: Text(
                    'اذهب إلى تلاواته',
                    style: TextStyle(
                      fontFamily: MaabFonts.heading,
                      fontSize: 13.12,
                      fontWeight: FontWeight.w700,
                      color: p.isDark ? const Color(0xFF101C2C) : Colors.white,
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
