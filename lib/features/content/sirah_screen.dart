import 'dart:convert';

import 'package:flutter/material.dart';

import '../../theme/maab_theme.dart';
import '../../theme/maab_widgets.dart';
import 'package:flutter/services.dart' show rootBundle;
import '../../theme/maab_states.dart';


/// السيرة النبوية من «سيرة ابن هشام»، نص منقول من ويكي مصدر كما هو،
/// فلا يكتب التطبيق أي نص ديني من عنده.
class _WsBook {
  _WsBook({required this.source, required this.items});

  final String source;
  final List<({String title, String text})> items;
}

class _WsLoader {
  static final Map<String, _WsBook> _cache = {};

  static Future<_WsBook> load(String asset, String listKey) async {
    final hit = _cache[asset];
    if (hit != null) return hit;
    final d = jsonDecode(await rootBundle.loadString(asset)) as Map<String, dynamic>;
    final items = (d[listKey] as List)
        .map((e) {
      final m = e as Map<String, dynamic>;
      return (title: (m['title'] ?? m['name']) as String, text: m['text'] as String);
    })
        .toList();
    final book = _WsBook(source: d['source'] as String, items: items);
    _cache[asset] = book;
    return book;
  }
}

class SeerahScreen extends StatelessWidget {
  const SeerahScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return _WsListScreen(
      appBarTitle: 'السيرة النبوية',
      loader: () => _WsLoader.load('assets/data/seerah.json', 'chapters'),
      countLabel: 'بابًا',
    );
  }
}

class _WsListScreen extends StatefulWidget {
  const _WsListScreen({required this.appBarTitle, required this.loader, required this.countLabel});

  final String appBarTitle;
  final Future<_WsBook> Function() loader;
  final String countLabel;

  @override
  State<_WsListScreen> createState() => _WsListScreenState();
}

class _WsListScreenState extends State<_WsListScreen> {
  _WsBook? _book;
  bool _failed = false;
  String _q = '';

  @override
  void initState() {
    super.initState();
    widget.loader().then((b) {
      if (mounted) setState(() => _book = b);
    }).catchError((_) {
      // المصدر مش موجود في النسخة دي: بنقولها صريحة بدل سبينر بيلف للأبد.
      if (mounted) setState(() => _failed = true);
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final book = _book;
    return Scaffold(
      appBar: AppBar(title: Text(widget.appBarTitle)),
      body: _failed
          ? _WsEmpty(title: widget.appBarTitle)
          : book == null
          ? const Center(child: CircularProgressIndicator())
          : Column(
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 8, 20, 4),
                  child: MaabSearchField(
                    hint: 'ابحث هنا',
                    onChanged: (v) => setState(() => _q = v.trim()),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 4, 20, 4),
                  child: Align(
                    alignment: Alignment.centerRight,
                    child: Text(book.source, style: theme.textTheme.labelSmall),
                  ),
                ),
                Expanded(
                  child: ListView.separated(
                    padding: const EdgeInsets.fromLTRB(20, 4, 20, 28),
                    itemCount: _filtered(book).isEmpty ? 1 : _filtered(book).length,
                    separatorBuilder: (_, __) => const SizedBox(height: 8),
                    itemBuilder: (context, i) {
                      if (_filtered(book).isEmpty) {
                        return const MaabStateView.empty(
                          title: 'مفيش نتيجة في الباب ده',
                          message: 'جرّب كلمة تانية في البحث.',
                          icon: Symbols.search_off,
                        );
                      }
                      final item = _filtered(book)[i];
                      final p = MaabTheme.paletteOf(context);
                      return MaabCard(
                        onTap: () => Navigator.of(context).push(
                          MaterialPageRoute(
                            builder: (_) => _WsReaderScreen(
                              title: item.title,
                              text: item.text,
                              source: book.source,
                            ),
                          ),
                        ),
                        padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
                        child: Row(
                          children: [
                            const MaabIconBox(icon: Icons.menu_book_rounded),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Text(
                                item.title,
                                style: TextStyle(
                                  fontFamily: 'Amiri',
                                  fontSize: 18,
                                  height: 1.6,
                                  color: p.text,
                                ),
                              ),
                            ),
                            Icon(Icons.chevron_right_rounded,
                                size: 20, color: p.muted),
                          ],
                        ),
                      );
                    },
                  ),
                ),
              ],
            ),
    );
  }

  List<({String title, String text})> _filtered(_WsBook b) {
    if (_q.isEmpty) return b.items;
    return b.items.where((e) => e.title.contains(_q) || e.text.contains(_q)).toList();
  }
}

/// حالة فاضية صريحة: النص مش موجود في النسخة دي، ومفيش محتوى بديل مخترع.
class _WsEmpty extends StatelessWidget {
  const _WsEmpty({required this.title});
  final String title;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.menu_book_outlined, size: 40, color: theme.colorScheme.primary),
            const SizedBox(height: 12),
            Text(title, style: theme.textTheme.titleLarge, textAlign: TextAlign.center),
            const SizedBox(height: 6),
            Text(
              'المحتوى ده لسه مش متاح في النسخة الحالية.',
              style: theme.textTheme.bodyMedium?.copyWith(color: theme.colorScheme.onSurfaceVariant),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }
}

class _WsReaderScreen extends StatelessWidget {
  const _WsReaderScreen({required this.title, required this.text, required this.source});

  final String title;
  final String text;
  final String source;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(title: Text(title)),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 32),
        children: [
          Text(text, textDirection: TextDirection.rtl, textAlign: TextAlign.justify,
              style: TextStyle(fontFamily: 'Amiri', fontSize: 19, height: 2, color: theme.colorScheme.onSurface)),
          const SizedBox(height: 16),
          Text('المصدر: $source', style: theme.textTheme.labelSmall),
        ],
      ),
    );
  }
}

