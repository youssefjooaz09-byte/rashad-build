import 'package:flutter/material.dart';

import '../../core/format.dart';
import '../../data/content.dart';
import '../../data/quran_repo.dart';
import '../../theme/maab_theme.dart';
import '../../theme/maab_widgets.dart';
import '../quran/surah_screen.dart';
import '../../theme/app_theme.dart';

class TafsirScreen extends StatelessWidget {
  const TafsirScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final p = MaabTheme.paletteOf(context);
    final theme = Theme.of(context);
    return Scaffold(
      appBar: MaabGreenAppBar(title: 'التفسير الميسر'),
      body: ListView.separated(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 28),
        itemCount: QuranRepo.i.surahs.length,
        separatorBuilder: (_, i) => const SizedBox(height: 10),
        itemBuilder: (context, i) {
          final s = QuranRepo.i.surahs[i];
          return MaabCard(
            onTap: () => Navigator.of(context).push(
              MaterialPageRoute(
                  builder: (_) => TafsirSurahScreen(surahNumber: s.n)),
            ),
            padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
            child: Row(
              children: [
                SizedBox(
                  width: 32,
                  child: Text(ar(s.n),
                      textAlign: TextAlign.center,
                      style: theme.textTheme.labelMedium
                          ?.copyWith(color: p.goldInk)),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // اسم السورة بخط المصحف (AppTheme.quranFont) حسب مرجع التصميم.
                      Text(s.shortName,
                          style: theme.textTheme.titleMedium?.copyWith(
                              fontFamily: AppTheme.quranFont,
                              fontSize: 18,
                              height: 1.9)),
                      Text('${ar(s.ayahCount)} آية',
                          style: theme.textTheme.labelSmall
                              ?.copyWith(color: p.muted)),
                    ],
                  ),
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

class TafsirSurahScreen extends StatefulWidget {
  const TafsirSurahScreen({super.key, required this.surahNumber});
  final int surahNumber;

  @override
  State<TafsirSurahScreen> createState() => _TafsirSurahScreenState();
}

class _TafsirSurahScreenState extends State<TafsirSurahScreen> {
  bool _saadi = false;

  @override
  void initState() {
    super.initState();
    ContentRepo.i.ensureSaadi().then((_) {
      if (mounted) setState(() {});
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final surahNumber = widget.surahNumber;
    final surah = QuranRepo.i.surah(surahNumber);
    final hasSaadi = ContentRepo.i.hasSaadi(surahNumber);
    return Scaffold(
      appBar: AppBar(title: Text('تفسير ${surah.shortName}', style: const TextStyle(fontFamily: AppTheme.quranFont))),
      body: Column(
        children: [
          if (hasSaadi)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
              child: SegmentedButton<bool>(
                segments: const [
                  ButtonSegment(value: false, label: Text('الميسر')),
                  ButtonSegment(value: true, label: Text('السعدي')),
                ],
                selected: {_saadi},
                onSelectionChanged: (v) => setState(() => _saadi = v.first),
              ),
            ),
          Expanded(child: _list(context, theme, surah, surahNumber)),
        ],
      ),
    );
  }

  Widget _list(BuildContext context, ThemeData theme, dynamic surah, int surahNumber) {
    return ListView.builder(
        padding: const EdgeInsets.fromLTRB(20, 10, 20, 32),
        itemCount: surah.ayahs.length,
        itemBuilder: (context, i) {
          final ayah = surah.ayahs[i];
          final tafsir = _saadi ? ContentRepo.i.saadiOf(surahNumber, ayah.n) : ContentRepo.i.tafsirOf(surahNumber, ayah.n);
          return Padding(
            padding: const EdgeInsets.only(bottom: 18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  '${ayah.text} ﴿${ar(ayah.n)}﴾',
                  textDirection: TextDirection.rtl,
                  textAlign: TextAlign.justify,
                  style: TextStyle(fontFamily: 'Amiri', fontSize: 20, height: 2, color: theme.colorScheme.onSurface),
                ),
                const SizedBox(height: 6),
                if (tafsir != null)
                  Text(tafsir, textAlign: TextAlign.justify, style: theme.textTheme.bodyMedium?.copyWith(height: 1.9)),
                Align(
                  alignment: AlignmentDirectional.centerStart,
                  child: TextButton.icon(
                    onPressed: () => Navigator.of(context).push(
                      MaterialPageRoute(builder: (_) => SurahScreen(surahNumber: surahNumber, initialAyah: ayah.n)),
                    ),
                    icon: const Icon(Icons.menu_book_rounded, size: 16),
                    label: Text('اقرأ في المصحف · ${ar(ayah.n)}'),
                  ),
                ),
              ],
            ),
          );
        },
    );
  }
}

