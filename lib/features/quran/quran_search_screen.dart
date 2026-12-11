import 'package:flutter/material.dart';

import '../../core/format.dart';
import '../../core/strings.dart';
import '../../data/models.dart';
import '../../data/quran_repo.dart';
import '../../theme/maab_theme.dart';
import '../../theme/maab_widgets.dart';
import 'mushaf_reader_screen.dart';
import '../../theme/maab_states.dart';

class QuranSearchScreen extends StatefulWidget {
  const QuranSearchScreen({super.key});

  @override
  State<QuranSearchScreen> createState() => _QuranSearchScreenState();
}

class _QuranSearchScreenState extends State<QuranSearchScreen> {
  final _controller = TextEditingController();
  List<SearchHit> _hits = const [];
  bool _searched = false;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _run(String q) {
    setState(() {
      _searched = q.trim().length >= 2;
      _hits = _searched ? QuranRepo.i.search(q) : const [];
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final p = MaabTheme.paletteOf(context);
    return Scaffold(
      appBar: MaabGreenAppBar(title: context.tr('quran.search'),
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(64),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
            child: TextField(
              controller: _controller,
              autofocus: true,
              onChanged: _run,
              textInputAction: TextInputAction.search,
              decoration: InputDecoration(
                hintText: context.tr('quran.searchHint'),
                prefixIcon: const Icon(Icons.search_rounded),
                filled: true,
                fillColor: p.surface,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(16),
                  borderSide: BorderSide.none,
                ),
              ),
            ),
          ),
        ),
      ),
      body: !_searched
          ? Center(
              child: Padding(
                padding: const EdgeInsets.all(30),
                child: Text(context.tr('quran.searchHint'), style: theme.textTheme.bodyMedium, textAlign: TextAlign.center),
              ),
            )
          : _hits.isEmpty
              ? MaabStateView.empty(
                  title: context.tr('quran.noResults'),
                  message: 'جرّب كلمة من الآية أو رقم السورة.',
                  icon: Symbols.search_off,
                )
              : ListView.separated(
                  padding: const EdgeInsets.fromLTRB(20, 10, 20, 24),
                  itemCount: _hits.length,
                  separatorBuilder: (_, i) => const SizedBox(height: 8),
                  itemBuilder: (context, i) {
                    final hit = _hits[i];
                    return MaabCard(
                      onTap: () => Navigator.of(context).push(
                        MaterialPageRoute(
                          builder: (_) => MushafReaderScreen(
                            initialSurah: hit.surah.n,
                            initialAyah: hit.ayah.n,
                          ),
                        ),
                      ),
                      padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
                      child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'سورة ${hit.surah.shortName} · ${ar(hit.ayah.n)}',
                                style: theme.textTheme.labelSmall?.copyWith(color: p.goldInk),
                              ),
                              const SizedBox(height: 6),
                              Text(
                                hit.ayah.text,
                                maxLines: 3,
                                overflow: TextOverflow.ellipsis,
                                // نص قرآني: خط Amiri يبقى للمحتوى القرآني فقط.
                                style: TextStyle(fontFamily: 'Amiri', fontSize: 17, height: 1.9, color: p.text),
                              ),
                            ],
                          ),
                    );
                  },
                ),
    );
  }
}

