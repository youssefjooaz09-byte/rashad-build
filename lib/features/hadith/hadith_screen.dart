import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/app_state.dart';
import '../../core/format.dart';
import '../../data/content.dart';
import '../../theme/maab_theme.dart';
import '../../theme/maab_widgets.dart';
import '../../theme/maab_states.dart';

/// الحديث الشريف — فهرس الكتب على نظام التصميم المعتمد.
class HadithScreen extends StatefulWidget {
  const HadithScreen({super.key});

  @override
  State<HadithScreen> createState() => _HadithScreenState();
}

class _HadithScreenState extends State<HadithScreen> {
  @override
  void initState() {
    super.initState();
    // نفس فكرة المكتبة: المحتوى بيتحمّل بعد أول إطار.
    if (ContentRepo.i.books.isEmpty) {
      ContentRepo.i.load().then((_) {
        if (mounted) setState(() {});
      }).catchError((Object _) {});
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = MaabTheme.paletteOf(context);
    final tt = Theme.of(context).textTheme;
    final books = ContentRepo.i.books;
    return Scaffold(
      appBar: AppBar(
        title: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text('الحديث الشريف'),
            Text('أحاديث صحيحة بشرحها',
                style: tt.labelSmall?.copyWith(color: p.muted)),
          ],
        ),
      ),
      body: ListView.separated(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 28),
        itemCount: books.isEmpty ? 1 : books.length,
        separatorBuilder: (_, i) => const SizedBox(height: 12),
        itemBuilder: (context, i) {
          if (books.isEmpty) {
            return const MaabStateView.empty(
              title: 'مفيش كتب حديث',
              message: 'فهرس الحديث بيحمّل من أصول التطبيق.',
              icon: Symbols.menu_book,
            );
          }
          final book = books[i];
          return MaabCard(
            onTap: () => Navigator.of(context).push(
              MaterialPageRoute(builder: (_) => HadithBookScreen(book: book)),
            ),
            padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
            child: Row(
              children: [
                MaabIconBox(icon: Icons.menu_book_rounded),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(book.name, style: tt.titleMedium),
                      // مؤلف فاضي أو شرطة فقط ما يتعرضش.
                      if (RegExp(r'[\u0600-\u06FFA-Za-z]')
                          .hasMatch(book.author)) ...[
                        const SizedBox(height: 2),
                        Text(book.author,
                            style: tt.labelSmall?.copyWith(color: p.muted)),
                      ],
                    ],
                  ),
                ),
                Text(ar(i + 1),
                    style: tt.labelMedium?.copyWith(color: p.goldInk)),
                const SizedBox(width: 6),
                Icon(Icons.chevron_right_rounded, color: p.muted, size: 20),
              ],
            ),
          );
        },
      ),
    );
  }
}

class HadithBookScreen extends StatelessWidget {
  const HadithBookScreen({super.key, required this.book});
  final HadithBook book;

  @override
  Widget build(BuildContext context) {
    final p = MaabTheme.paletteOf(context);
    final tt = Theme.of(context).textTheme;
    return Scaffold(
      appBar: AppBar(title: Text(book.name)),
      body: ListView.separated(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 28),
        itemCount: book.chapters.length,
        separatorBuilder: (_, i) => const SizedBox(height: 10),
        itemBuilder: (context, i) {
          final ch = book.chapters[i];
          return MaabCard(
            onTap: () => Navigator.of(context).push(
              MaterialPageRoute(
                builder: (_) => HadithChapterScreen(book: book, chapter: ch),
              ),
            ),
            padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
            child: Row(
              children: [
                Container(
                  width: 34,
                  height: 34,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: p.surfaceAlt,
                    borderRadius: BorderRadius.circular(11),
                    border: Border.all(color: p.border),
                  ),
                  child: Text(ar(ch.b),
                      style: tt.labelMedium?.copyWith(color: p.goldInk)),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(ch.t, style: tt.titleMedium),
                ),
                Icon(Icons.chevron_right_rounded, color: p.muted, size: 20),
              ],
            ),
          );
        },
      ),
    );
  }
}

class HadithChapterScreen extends StatefulWidget {
  const HadithChapterScreen({
    super.key,
    required this.book,
    required this.chapter,
    this.scrollTo,
  });
  final HadithBook book;
  final HadithChapter chapter;
  final int? scrollTo;

  @override
  State<HadithChapterScreen> createState() => _HadithChapterScreenState();
}

class _HadithChapterScreenState extends State<HadithChapterScreen> {
  late final Future<List<List<dynamic>>> _future =
      ContentRepo.i.chapter(widget.book, widget.chapter);

  @override
  Widget build(BuildContext context) {
    final p = MaabTheme.paletteOf(context);
    final tt = Theme.of(context).textTheme;
    return Scaffold(
      appBar: AppBar(title: Text(widget.chapter.t)),
      body: FutureBuilder<List<List<dynamic>>>(
        future: _future,
        builder: (context, snap) {
          if (snap.hasError) {
            return Center(child: Text('تعذر تحميل الباب: ${snap.error}'));
          }
          if (!snap.hasData) {
            return const Center(child: CircularProgressIndicator());
          }
          final rows = snap.data!;
          return ListView.separated(
            padding: const EdgeInsets.fromLTRB(20, 10, 20, 32),
            itemCount: rows.length,
            separatorBuilder: (_, i) => const SizedBox(height: 14),
            itemBuilder: (context, i) {
              final number = rows[i][0] as int;
              // الموقع بيعرض الحديث المقسّم أجزاء برقم عشري (٦٩٠٫٢)، فبنحفظ
              // الجزء كعنصر تالت ونعرضه بنفس الشكل.
              final label = rows[i].length > 2
                  ? ar(rows[i][2].toString()).replaceAll('.', '٫')
                  : ar(number);
              final text = rows[i][1].toString();
              final id = '${widget.book.id}-${widget.chapter.b}-$number';
              final fav = AppScope.of(context).isFavourite('hadith', id);
              return MaabCard(
                padding: const EdgeInsets.fromLTRB(16, 14, 16, 8),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            'حديث $label',
                            style: tt.labelSmall?.copyWith(color: p.muted),
                          ),
                        ),
                        IconButton(
                          visualDensity: VisualDensity.compact,
                          onPressed: () =>
                              AppScope.of(context).toggleFavourite('hadith', id),
                          icon: Icon(
                            fav
                                ? Icons.bookmark_rounded
                                : Icons.bookmark_border_rounded,
                            size: 19,
                            color: fav ? p.goldInk : p.muted,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 2),
                    Text(
                      text,
                      style: TextStyle(
                        fontFamily: 'Amiri',
                        fontSize: 19,
                        height: 2.0,
                        color: p.text,
                      ),
                    ),
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 10, vertical: 5),
                          decoration: BoxDecoration(
                            color: p.surfaceAlt,
                            borderRadius: BorderRadius.circular(20),
                            border: Border.all(color: p.border),
                          ),
                          child: Text(
                            '${widget.book.name} · ${ar(number)}',
                            style: tt.labelSmall?.copyWith(color: p.goldInk),
                          ),
                        ),
                        const Spacer(),
                        IconButton(
                          visualDensity: VisualDensity.compact,
                          tooltip: 'نسخ',
                          onPressed: () async {
                            await Clipboard.setData(ClipboardData(
                                text: '$text\n\n${widget.book.name} · ${ar(number)}'));
                            if (context.mounted) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                  const SnackBar(content: Text('تم النسخ')));
                            }
                          },
                          icon: Icon(Icons.copy_rounded,
                              size: 19, color: p.muted),
                        ),
                      ],
                    ),
                  ],
                ),
              );
            },
          );
        },
      ),
    );
  }
}

