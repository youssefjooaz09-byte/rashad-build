import 'package:flutter/material.dart';

import '../../core/app_state.dart';
import '../../data/content.dart';
import '../../data/quran_repo.dart';
import '../hadith/hadith_screen.dart';
import '../quran/surah_screen.dart';
import '../../theme/app_theme.dart';
import '../../theme/maab_theme.dart';
import '../../theme/maab_widgets.dart';

class FavouritesScreen extends StatelessWidget {
  const FavouritesScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    final theme = Theme.of(context);
    final p = MaabTheme.paletteOf(context);
    final surahs = state.favoriteSurahs;
    final hadithIds = state.favourites('hadith').toList();

    return Scaffold(
      appBar: MaabGreenAppBar(title: 'المفضلة'),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 28),
        children: [
          Text('السور', style: theme.textTheme.titleSmall?.copyWith(color: p.goldInk)),
          const SizedBox(height: 8),
          if (surahs.isEmpty)
            Text('لا سور محفوظة',
                style: theme.textTheme.bodySmall?.copyWith(color: p.muted))
          else
            ...surahs.map((n) {
              final s = QuranRepo.i.surah(n);
              return ListTile(
                dense: true,
                contentPadding: EdgeInsets.zero,
                title: Text(s.shortName, style: const TextStyle(fontFamily: AppTheme.quranFont, fontSize: 18, height: 1.9)),
                trailing: IconButton(
                  icon: Icon(Icons.star_rounded, color: p.goldInk, size: 20),
                  onPressed: () => state.toggleFavorite(n),
                ),
                onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => SurahScreen(surahNumber: n))),
              );
            }),
          const SizedBox(height: 18),
          Text('الأحاديث', style: theme.textTheme.titleSmall?.copyWith(color: p.goldInk)),
          const SizedBox(height: 8),
          if (hadithIds.isEmpty)
            Text('لا أحاديث محفوظة — اضغط أيقونة الحفظ داخل باب الحديث',
                style: theme.textTheme.bodySmall?.copyWith(color: p.muted))
          else
            ...hadithIds.map((id) {
              final parts = id.split('-');
              if (parts.length < 3) return const SizedBox.shrink();
              final bookId = parts[0];
              final chapterNumber = int.tryParse(parts[1]);
              final number = parts[2];
              final book = ContentRepo.i.books.where((b) => b.id == bookId).firstOrNull;
              final chapter = book?.chapters.where((c) => c.b == chapterNumber).firstOrNull;
              if (book == null || chapter == null) return const SizedBox.shrink();
              return ListTile(
                dense: true,
                contentPadding: EdgeInsets.zero,
                title: Text('${book.name} · ${chapter.t}'),
                subtitle: Text('حديث $number', style: theme.textTheme.labelSmall),
                trailing: IconButton(
                  icon: Icon(Icons.bookmark_rounded, color: p.goldInk, size: 20),
                  onPressed: () => state.toggleFavourite('hadith', id),
                ),
                onTap: () => Navigator.of(context).push(
                  MaterialPageRoute(builder: (_) => HadithChapterScreen(book: book, chapter: chapter)),
                ),
              );
            }),
        ],
      ),
    );
  }
}

