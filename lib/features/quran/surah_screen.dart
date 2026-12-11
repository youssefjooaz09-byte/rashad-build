import 'dart:async';

import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:wakelock_plus/wakelock_plus.dart';
import 'package:scrollable_positioned_list/scrollable_positioned_list.dart';

import '../../core/app_state.dart';
import '../../core/format.dart';
import '../../core/strings.dart';
import '../../data/models.dart';
import '../../data/quran_repo.dart';
import 'mushaf_page.dart';
import '../../theme/app_theme.dart';
import '../../core/keep_awake.dart';
import '../../theme/maab_theme.dart';
import 'ayah_player_screen.dart';
import 'reciter_picker.dart';

/// One unit of the mushaf: either a surah header, or one mushaf page of ayahs
/// rendered as a single block of flowing text.
class _Row {
  const _Row.header(this.surah) : firstAyah = 1, ayahs = const [];

  const _Row.page(this.surah, this.firstAyah, this.ayahs);

  final Surah surah;
  final int firstAyah;
  final List<Ayah> ayahs;

  bool get isHeader => ayahs.isEmpty;
}

/// Flat index of the whole mushaf in reading order: 114 surah headers and 604
/// pages. Built once, so the reader runs from the first ayah of Al-Fatiha to the
/// last ayah of An-Nas in one uninterrupted scroll.
class _Mushaf {
  _Mushaf._() {
    for (final s in QuranRepo.i.surahs) {
      startRow.add(rows.length);
      rows.add(_Row.header(s));
      var page = <Ayah>[];
      int? pageNumber;
      for (final a in s.ayahs) {
        if (pageNumber != null && a.page != pageNumber) {
          rows.add(_Row.page(s, page.first.n, page));
          page = <Ayah>[];
        }
        pageNumber = a.page;
        page.add(a);
      }
      if (page.isNotEmpty) rows.add(_Row.page(s, page.first.n, page));
    }
  }

  static final _Mushaf i = _Mushaf._();

  final List<_Row> rows = <_Row>[];
  final List<int> startRow = <int>[];

  int headerRow(int surah) => startRow[surah - 1];

  /// Row of a given surah + ayah: the page that contains it.
  int rowFor(int surah, int ayah) {
    final start = startRow[surah - 1];
    var best = start;
    for (var i = start; i < rows.length && rows[i].surah.n == surah; i++) {
      final r = rows[i];
      if (r.isHeader) continue;
      if (r.firstAyah <= ayah) {
        best = i;
      } else {
        break;
      }
    }
    return best;
  }
}

/// Continuous mushaf reader.
///
/// The text is one unbroken column: no ayah cards, no boxes, no dividers. Each
/// ayah's number sits inline at the end of the ayah, and the scroll carries on
/// past the end of a surah straight into the next one. The reading position is
/// kept as surah + ayah.
class SurahScreen extends StatefulWidget {
  const SurahScreen({super.key, required this.surahNumber, this.initialAyah});

  final int surahNumber;
  final int? initialAyah;

  @override
  State<SurahScreen> createState() => _SurahScreenState();
}

class _SurahScreenState extends State<SurahScreen> {
  final ItemScrollController _scroll = ItemScrollController();
  final ItemPositionsListener _positions = ItemPositionsListener.create();

  late final int _initialRow;
  late int _surahNumber;
  (int, int)? _target;

  Timer? _saveTimer;
  (int, int)? _savedPosition;

  @override
  void initState() {
    super.initState();
    applyKeepAwake();
    _surahNumber = widget.surahNumber;
    _initialRow = widget.initialAyah == null
        ? _Mushaf.i.headerRow(widget.surahNumber)
        : _Mushaf.i.rowFor(widget.surahNumber, widget.initialAyah!);
    _target = widget.initialAyah == null ? null : (widget.surahNumber, widget.initialAyah!);
    _positions.itemPositions.addListener(_onPositions);
  }

  @override
  void dispose() {
    WakelockPlus.disable();
    _positions.itemPositions.removeListener(_onPositions);
    _saveTimer?.cancel();
    super.dispose();
  }

  void _onPositions() {
    final positions = _positions.itemPositions.value;
    if (positions.isEmpty) return;
    final first = positions.reduce((a, b) => a.index <= b.index ? a : b).index;
    final row = _Mushaf.i.rows[first];

    if (row.surah.n != _surahNumber) {
      setState(() => _surahNumber = row.surah.n);
    }
    final target = _target;
    if (target != null && row.surah.n != target.$1) {
      setState(() => _target = null);
    }
    _scheduleSave(row.surah.n, row.firstAyah);
  }

  /// The position is written once the reader settles, not on every frame.
  void _scheduleSave(int surah, int ayah) {
    if (_savedPosition == (surah, ayah)) return;
    _saveTimer?.cancel();
    _saveTimer = Timer(const Duration(milliseconds: 900), () async {
      if (!mounted) return;
      _savedPosition = (surah, ayah);
      final st = AppScope.of(context);
      final name = QuranRepo.i.surah(surah).shortName;
      // كتابة واحدة: الصفحة والسورة والآية والاسم. من غير الصفحة كارت
      // «أكمل من حيث وقفت» بيرجع لصفحة قديمة باسم سورة جديدة.
      try {
        if (!MushafData.i.loaded) await MushafData.i.load();
        await st.saveResume(
          page: MushafData.i.pageOf(surah, ayah),
          surah: surah,
          ayah: ayah,
          surahName: name,
        );
      } catch (_) {}
    });
  }

  void _jumpToSurah(int surah) {
    if (_scroll.isAttached) {
      _scroll.jumpTo(index: _Mushaf.i.headerRow(surah), alignment: 0);
    }
    if (surah != _surahNumber) setState(() => _surahNumber = surah);
    setState(() => _target = null);
  }

  Future<void> _play() async {
    final state = AppScope.of(context);
    final surah = QuranRepo.i.surah(_surahNumber);
    final reciter = await showReciterPicker(
      context,
      surahNumber: surah.n,
      selectedKey: state.reciterKey,
    );
    if (reciter == null) return;
    if (!mounted) return;
    await Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => AyahPlayerScreen(reciter: reciter, surah: surah)),
    );
  }

  void _showFontSheet() {
    final state = AppScope.of(context);
    final sample = QuranRepo.i.surah(_surahNumber).ayahs.first.text;
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSheetState) => Padding(
          padding: const EdgeInsets.fromLTRB(22, 0, 22, 28),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(context.tr('quran.fontSize'), style: Theme.of(ctx).textTheme.headlineSmall),
              const SizedBox(height: 10),
              Row(
                children: [
                  Text('أ', style: Theme.of(ctx).textTheme.bodySmall),
                  Expanded(
                    child: Slider(
                      value: state.quranScale,
                      min: 0.8,
                      max: 1.7,
                      divisions: 9,
                      onChanged: (v) {
                        state.setQuranScale(v);
                        setSheetState(() {});
                        setState(() {});
                      },
                    ),
                  ),
                  Text('أ', style: Theme.of(ctx).textTheme.headlineSmall),
                ],
              ),
              Center(
                child: Text(
                  sample,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontFamily: AppTheme.quranFont,
                    fontSize: 22 * state.quranScale,
                    height: 2,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _showSurahPicker() {
    final theme = Theme.of(context);
    final p = MaabTheme.paletteOf(context);
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      builder: (ctx) => SizedBox(
        height: MediaQuery.of(ctx).size.height * 0.78,
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 8),
              child: Row(
                children: [
                  Text(context.tr('quran.surahs'), style: theme.textTheme.headlineSmall),
                  const Spacer(),
                  Text(context.tr('quran.goTo'), style: theme.textTheme.bodySmall),
                ],
              ),
            ),
            Expanded(
              child: ListView.builder(
                padding: const EdgeInsets.only(bottom: 20),
                itemCount: QuranRepo.i.surahs.length,
                itemBuilder: (ctx, i) {
                  final s = QuranRepo.i.surahs[i];
                  final selected = s.n == _surahNumber;
                  return ListTile(
                    dense: true,
                    selected: selected,
                    selectedTileColor: p.goldInk.withValues(alpha: 0.10),
                    leading: SizedBox(
                      width: 30,
                      child: Text(
                        ar(s.n),
                        textAlign: TextAlign.center,
                        style: TextStyle(color: p.goldInk, fontWeight: FontWeight.w700),
                      ),
                    ),
                    title: Text(s.shortName, style: const TextStyle(fontFamily: AppTheme.quranFont, fontSize: 18)),
                    subtitle: Text(
                      '${s.isMeccan ? context.tr('quran.meccan') : context.tr('quran.medinan')} · '
                      '${ar(s.ayahCount)} ${context.tr('quran.ayahs')}',
                      style: theme.textTheme.labelSmall,
                    ),
                    onTap: () {
                      Navigator.of(ctx).pop();
                      _jumpToSurah(s.n);
                    },
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    final theme = Theme.of(context);
    final p = MaabTheme.paletteOf(context);
    final fontSize = 23 * state.quranScale;
    final current = QuranRepo.i.surah(_surahNumber);
    final fav = state.isFavorite(current.n);

    return Scaffold(
      appBar: AppBar(
        titleSpacing: 2,
        title: InkWell(
          borderRadius: BorderRadius.circular(10),
          onTap: _showSurahPicker,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Flexible(
                  child: Text(
                    'سورة ${current.shortName}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontFamily: AppTheme.quranFont),
                  ),
                ),
                const Icon(Icons.expand_more_rounded, size: 20),
              ],
            ),
          ),
        ),
        actions: [
          IconButton(
            tooltip: context.tr('quran.fontSize'),
            onPressed: _showFontSheet,
            icon: const Icon(Icons.format_size_rounded),
          ),
          IconButton(
            tooltip: context.tr('quran.play'),
            onPressed: _play,
            icon: const Icon(Icons.play_circle_outline_rounded),
          ),
          IconButton(
            tooltip: fav ? context.tr('quran.favRemove') : context.tr('quran.favAdd'),
            onPressed: () => state.toggleFavorite(current.n),
            icon: Icon(
              fav ? Icons.star_rounded : Icons.star_border_rounded,
              color: fav ? p.goldInk : null,
            ),
          ),
        ],
      ),
      body: ScrollablePositionedList.builder(
        itemScrollController: _scroll,
        itemPositionsListener: _positions,
        initialScrollIndex: _initialRow,
        initialAlignment: 0.0,
        padding: const EdgeInsets.fromLTRB(14, 4, 14, 48),
        itemCount: _Mushaf.i.rows.length,
        itemBuilder: (context, i) {
          final row = _Mushaf.i.rows[i];
          if (row.isHeader) return _header(theme, row.surah);
          return _page(theme, row.surah, row.ayahs, fontSize);
        },
      ),
    );
  }

  /// Surah header: the only break in the column, drawn as mushaf-style rules
  /// rather than a card.
  Widget _header(ThemeData theme, Surah surah) {
    final p = MaabTheme.paletteOf(context);
    return Padding(
      padding: EdgeInsets.only(top: surah.n == 1 ? 8 : 30, bottom: 16),
      child: Column(
        children: [
          _goldRule(),
          const SizedBox(height: 12),
          Text(
            surah.name,
            textAlign: TextAlign.center,
            style: TextStyle(fontFamily: AppTheme.quranFont, fontSize: 26, color: p.goldInk),
          ),
          const SizedBox(height: 4),
          Text(
            '${surah.isMeccan ? context.tr('quran.meccan') : context.tr('quran.medinan')} · '
            '${ar(surah.ayahCount)} ${context.tr('quran.ayahs')} · '
            '${context.tr('quran.juzN')} ${ar(surah.ayahs.first.juz)}',
            style: theme.textTheme.bodySmall,
          ),
          if (surah.n != 1 && surah.n != 9) ...[
            const SizedBox(height: 12),
            Text(
              context.tr('quran.bismillah'),
              textAlign: TextAlign.center,
              style: TextStyle(
                fontFamily: AppTheme.quranFont,
                fontSize: 21,
                height: 1.8,
                color: p.goldInk.withValues(alpha: 0.95),
              ),
            ),
          ],
          const SizedBox(height: 12),
          _goldRule(),
        ],
      ),
    );
  }

  Widget _goldRule() {
    final p = MaabTheme.paletteOf(context);
    return Container(
      height: 1,
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            p.goldInk.withValues(alpha: 0.0),
            p.goldInk.withValues(alpha: 0.55),
            p.goldInk.withValues(alpha: 0.0),
          ],
        ),
      ),
    );
  }

  /// علامات الوقف والأحزاب بيرسمها خط عثماني كنقط سودة، فبنرسمها بخط Amiri.
  /// الرسم الوحيد اللي بنفصله عن نص الآية هو علامة الحزب ۞ (U+06DE)،
  /// لأن الخط العثماني بيرسمها نقطة. علامات الوقف كلها بتفضل جوّه النص
  /// بخط المصحف فتقعد في موضعها بدل ما تطفو تحت السطر.
  static bool _isAnnotation(int c) => c == 0x06DE;

  static List<(String, bool)> _splitRub(String text) {
    final out = <(String, bool)>[];
    final buf = StringBuffer();
    bool? current;
    for (final rune in text.runes) {
      final isAnn = _isAnnotation(rune);
      if (current != null && isAnn != current) {
        out.add((buf.toString(), current));
        buf.clear();
      }
      current = isAnn;
      buf.writeCharCode(rune);
    }
    if (buf.isNotEmpty) out.add((buf.toString(), current ?? false));
    return out;
  }

  /// One mushaf page of flowing text: ayahs run into each other and wrap
  /// mid-line, each closed by its number in an ornament. No boxes, no dividers.
  Widget _page(ThemeData theme, Surah surah, List<Ayah> ayahs, double fontSize) {
    final p = MaabTheme.paletteOf(context);
    final target = _target;
    return Text.rich(
      TextSpan(
        children: [
          for (final ayah in ayahs) ...[
            // ۞ (U+06DE) بيرسمها خط عثماني كنقطة سودة، فبنرسمها بخط Amiri.
            for (final part in _splitRub(ayah.text))
              TextSpan(
                text: part.$1,
                style: part.$2
                    ? const TextStyle(fontFamily: 'Amiri')
                    : (target != null && target.$1 == surah.n && target.$2 == ayah.n
                        ? TextStyle(backgroundColor: p.gold.withValues(alpha: 0.22))
                        : null),
              ),
            const TextSpan(text: ' '),
            TextSpan(
              text: '﴿${ar(ayah.n)}﴾ ',
              style: TextStyle(
                // رقم الآية زخرفة قرآنية بخط Amiri — محتوى قرآني، مش واجهة.
                fontFamily: 'Amiri',
                fontSize: fontSize * 0.82,
                color: p.goldInk,
              ),
            ),
          ],
        ],
      ),
      textAlign: TextAlign.justify,
      textDirection: TextDirection.rtl,
      style: TextStyle(
        // خط عثماني حقيقي: Amiri كان بيطلع الحركات مفرودة عن الحروف في النص الطويل.
        fontFamily: AppTheme.quranFont,
        fontSize: fontSize,
        height: 2.05,
        color: theme.colorScheme.onSurface,
      ),
    );
  }

}

