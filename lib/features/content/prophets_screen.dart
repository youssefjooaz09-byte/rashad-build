import 'package:flutter/material.dart';

import '../../core/format.dart';
import '../../data/content.dart';
import '../../data/quran_repo.dart';
import '../../theme/maab_theme.dart';
import '../quran/surah_screen.dart';
import '../../theme/maab_states.dart';

class ProphetScreen extends StatelessWidget {
  const ProphetScreen({super.key, required this.prophet});
  final ProphetRef prophet;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final p = MaabTheme.paletteOf(context);
    return Scaffold(
      appBar: AppBar(title: Text(prophet.name)),
      body: ListView.builder(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 28),
        itemCount: prophet.refs.isEmpty ? 1 : prophet.refs.length,
        itemBuilder: (context, i) {
          if (prophet.refs.isEmpty) {
            return const MaabStateView.empty(
              title: 'مفيش مراجع للباب ده',
              message: 'الباب ده مستني مصدره، ومش بنكتب من عندنا.',
              icon: Symbols.menu_book,
            );
          }
          final s = prophet.refs[i][0];
          final a = prophet.refs[i][1];
          final surah = QuranRepo.i.surah(s);
          final ayah = surah.ayahs[a - 1];
          return InkWell(
            onTap: () => Navigator.of(context).push(
              MaterialPageRoute(builder: (_) => SurahScreen(surahNumber: s, initialAyah: a)),
            ),
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 10),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text('${ayah.text} ﴿${ar(a)}﴾', textDirection: TextDirection.rtl, textAlign: TextAlign.justify,
                      style: TextStyle(fontFamily: 'Amiri', fontSize: 19, height: 2, color: theme.colorScheme.onSurface)),
                  const SizedBox(height: 4),
                  Text('${surah.shortName} · ${ar(a)}', style: theme.textTheme.labelSmall?.copyWith(color: p.goldInk)),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}

