import 'dart:async';

import 'package:flutter/material.dart';

import '../../core/format.dart';
import '../../data/content.dart';
import '../../data/models.dart';
import '../../data/quran_repo.dart';
import '../hadith/hadith_screen.dart';
import '../library/library_screen.dart';
import '../media/videos_screen.dart';
import '../quran/surah_screen.dart';
import 'glossary_screen.dart';
import 'prophets_screen.dart';
import '../../theme/app_theme.dart';
import '../../theme/maab_theme.dart';
import '../../theme/maab_widgets.dart';
import '../../theme/maab_states.dart';

/// One search box over everything that ships in the app.
class SearchScreen extends StatefulWidget {
  const SearchScreen({super.key});
  @override
  State<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends State<SearchScreen> {
  final TextEditingController _controller = TextEditingController();
  Timer? _debounce;
  String _query = '';
  List<HadithHit> _hadith = const [];
  bool _searchingHadith = false;
  int _progress = 0;
  int _progressTotal = 1;
  int _reqId = 0;

  // نتايج البحث بتتحسب مرة واحدة لكل استعلام، مش جوه build مع كل إعادة رسم.
  List<SearchHit> _quranHits = const [];
  List<String> _names = const [];
  List<GlossTerm> _glossary = const [];
  List<LibBook> _books = const [];
  List<VideoCourse> _videos = const [];
  List<ProphetRef> _prophets = const [];

  @override
  void dispose() {
    _debounce?.cancel();
    _controller.dispose();
    super.dispose();
  }

  void _onChanged(String value) {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 400), () => _run(value.trim()));
  }

  Future<void> _run(String q) async {
    final id = ++_reqId;
    setState(() {
      _query = q;
      _hadith = const [];
      _searchingHadith = q.length >= 3;
      _progress = 0;
      _quranHits = q.length >= 2 ? QuranRepo.i.search(q, limit: 20) : const [];
      _names = q.isEmpty ? const [] : ContentRepo.i.names.where((n) => n.contains(q)).toList();
      _glossary = q.isEmpty ? const [] : ContentRepo.i.glossary.where((g) => g.t.contains(q) || g.lug.contains(q)).toList();
      _books = q.isEmpty ? const [] : ContentRepo.i.library.where((b) => b.t.contains(q) || b.a.contains(q)).toList();
      _videos = q.isEmpty ? const [] : ContentRepo.i.videos.where((v) => v.t.contains(q) || v.a.contains(q)).take(10).toList();
      _prophets = q.isEmpty ? const [] : ContentRepo.i.prophets.where((p) => p.name.contains(q)).toList();
    });
    if (q.length < 3) {
      if (mounted) setState(() => _searchingHadith = false);
      return;
    }
    final hits = await ContentRepo.i.searchHadith(
      q,
      limit: 20,
      isCancelled: () => id != _reqId,
      onProgress: (done, total) {
        if (!mounted || id != _reqId) return;
        setState(() {
          _progress = done;
          _progressTotal = total;
        });
      },
    );
    // نتيجة استعلام قديم ما تدهسش نتيجة الأحدث.
    if (!mounted || id != _reqId) return;
    setState(() {
      _hadith = hits;
      _searchingHadith = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final q = _query;
    final quranHits = _quranHits;
    final names = _names;
    final glossary = _glossary;
    final books = _books;
    final videos = _videos;
    final prophets = _prophets;
    final nothing = quranHits.isEmpty &&
        _hadith.isEmpty &&
        names.isEmpty &&
        glossary.isEmpty &&
        books.isEmpty &&
        videos.isEmpty &&
        prophets.isEmpty;

    return Scaffold(
      appBar: MaabGreenAppBar(title: 'بحث شامل'),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 6, 20, 8),
            child: TextField(
              controller: _controller,
              onChanged: _onChanged,
              textInputAction: TextInputAction.search,
              decoration: InputDecoration(
                hintText: 'ابحث في القرآن والحديث والمعجم',
                prefixIcon: const Icon(Icons.search_rounded),
                suffixIcon: q.isEmpty
                    ? null
                    : IconButton(
                        onPressed: () {
                          _controller.clear();
                          _run('');
                        },
                        icon: const Icon(Icons.close_rounded),
                      ),
              ),
            ),
          ),
          if (_searchingHadith)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 6),
              child: Column(
                children: [
                  LinearProgressIndicator(value: _progressTotal == 0 ? null : _progress / _progressTotal),
                  const SizedBox(height: 4),
                  Text('جارٍ البحث في ٣٦ ألف حديث…', style: theme.textTheme.labelSmall),
                ],
              ),
            ),
          Expanded(
            child: q.length < 2
                ? Center(child: Text('اكتب كلمتين على الأقل', style: theme.textTheme.bodySmall))
                : ListView(
                    padding: const EdgeInsets.fromLTRB(20, 4, 20, 28),
                    children: [
                      if (nothing && !_searchingHadith)
                        const Padding(
                          padding: EdgeInsets.only(top: 30),
                          child: MaabStateView.empty(
                            title: 'مفيش نتائج',
                            message: 'جرّب كلمة تانية أو جزء منها.',
                            icon: Symbols.search_off,
                          ),
                        ),
                      if (quranHits.isNotEmpty) ...[
                        _label(theme, 'القرآن', quranHits.length),
                        ...quranHits.map((h) => ListTile(
                              dense: true,
                              contentPadding: EdgeInsets.zero,
                              title: Text('${h.ayah.text} ﴿${ar(h.ayah.n)}﴾',
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                  textDirection: TextDirection.rtl,
                                  style: const TextStyle(fontFamily: AppTheme.quranFont, fontSize: 16, height: 2.0)),
                              subtitle: Text('${h.surah.shortName} · ${ar(h.ayah.n)}', style: theme.textTheme.labelSmall?.copyWith(fontFamily: AppTheme.quranFont, height: 1.9)),
                              onTap: () => Navigator.of(context).push(MaterialPageRoute(
                                  builder: (_) => SurahScreen(surahNumber: h.surah.n, initialAyah: h.ayah.n))),
                            )),
                      ],
                      if (_hadith.isNotEmpty) ...[
                        _label(theme, 'الحديث', _hadith.length),
                        ..._hadith.map((h) => ListTile(
                              dense: true,
                              contentPadding: EdgeInsets.zero,
                              title: Text(h.text, maxLines: 2, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 13.5)),
                              subtitle: Text('${h.book.name} · ${h.chapter.t} · ${h.part.isNotEmpty ? ar(h.part).replaceAll('.', '٫') : ar(h.number)}', style: theme.textTheme.labelSmall),
                              onTap: () => Navigator.of(context).push(MaterialPageRoute(
                                  builder: (_) => HadithChapterScreen(book: h.book, chapter: h.chapter))),
                            )),
                      ],
                      if (names.isNotEmpty) ...[
                        _label(theme, 'أسماء الله', names.length),
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: names
                              .map((n) => Chip(label: Text(n, style: const TextStyle(fontFamily: 'Amiri', fontSize: 15))))
                              .toList(),
                        ),
                        const SizedBox(height: 8),
                      ],
                      if (glossary.isNotEmpty) ...[
                        _label(theme, 'المعجم', glossary.length),
                        ...glossary.map((g) => ListTile(
                              dense: true,
                              contentPadding: EdgeInsets.zero,
                              title: Text(g.t),
                              subtitle: Text(g.lug, maxLines: 2, overflow: TextOverflow.ellipsis),
                              onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const GlossaryScreen())),
                            )),
                      ],
                      if (prophets.isNotEmpty) ...[
                        _label(theme, 'الأنبياء', prophets.length),
                        ...prophets.map((p) => ListTile(
                              dense: true,
                              contentPadding: EdgeInsets.zero,
                              title: Text('${p.name} عليه السلام'),
                              onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => ProphetScreen(prophet: p))),
                            )),
                      ],
                      if (books.isNotEmpty) ...[
                        _label(theme, 'الكتب', books.length),
                        ...books.map((b) => ListTile(
                              dense: true,
                              contentPadding: EdgeInsets.zero,
                              title: Text(b.t),
                              subtitle: Text('${b.a} · PDF', style: theme.textTheme.labelSmall),
                              onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const BooksScreen())),
                            )),
                      ],
                      if (videos.isNotEmpty) ...[
                        _label(theme, 'الدروس المرئية', videos.length),
                        ...videos.map((v) => ListTile(
                              dense: true,
                              contentPadding: EdgeInsets.zero,
                              title: Text(v.t),
                              subtitle: Text(v.a, style: theme.textTheme.labelSmall),
                              onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const VideosScreen())),
                            )),
                      ],
                    ],
                  ),
          ),
        ],
      ),
    );
  }

  Widget _label(ThemeData theme, String text, int count) {
    final p = MaabTheme.paletteOf(context);
    return Padding(
      padding: const EdgeInsets.only(top: 14, bottom: 4),
      child: Row(
        children: [
          Text(text, style: theme.textTheme.titleSmall?.copyWith(color: p.goldInk)),
          const SizedBox(width: 6),
          Text('(${ar(count)})', style: theme.textTheme.labelSmall),
        ],
      ),
    );
  }
}

