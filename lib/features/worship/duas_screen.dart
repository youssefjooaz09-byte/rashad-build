import 'package:flutter/material.dart';

import '../../core/format.dart';
import '../../data/adhkar_repo.dart';
import '../../data/quran_repo.dart';
import '../../theme/maab_theme.dart';
import '../../theme/maab_widgets.dart';
import '../quran/surah_screen.dart';
import 'adhkar_screen.dart';

/// الأدعية — حسب التصميم المعتمد: دعاء اليوم في بطاقة خضراء غامقة، شرائح تصفية،
/// وبعدها كروت الأدعية. كل نصّ من بيانات التطبيق نفسها.
class DuasScreen extends StatefulWidget {
  const DuasScreen({super.key});

  @override
  State<DuasScreen> createState() => _DuasScreenState();
}

class _DuasScreenState extends State<DuasScreen> {
  int _filter = 0;

  static const _filters = <String>[
    'الكل',
    'أدعية قرآنية',
    'أدعية نبوية',
    'التوبة',
    'الكرب والهم',
  ];

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final p = MaabTheme.paletteOf(context);
    final repo = AdhkarRepo.i;
    final prophetic = repo.duaCategories
        .where((c) =>
            !repo.tawba.contains(c.title) && !repo.karb.contains(c.title))
        .toList();
    final quranic = repo.quranicDuas;
    final todayRef = quranic.isEmpty
        ? null
        : quranic[DateTime.now().difference(DateTime(2026)).inDays %
            quranic.length];

    final categories = <DhikrCategory>[
      if (_filter == 0 || _filter == 2) ...prophetic,
      if (_filter == 0 || _filter == 3) ...repo.byNames(repo.tawba),
      if (_filter == 0 || _filter == 4) ...repo.byNames(repo.karb),
    ];

    return Scaffold(
      appBar: MaabGreenAppBar(title: 'الأدعية'),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 6, 20, 28),
        children: [
          if (todayRef != null)
            MaabCard(
              hero: true,
              padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
              onTap: () => Navigator.of(context).push(
                MaterialPageRoute(
                  builder: (_) => SurahScreen(
                    surahNumber: todayRef.surah,
                    initialAyah: todayRef.from,
                  ),
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Text('دعاء اليوم',
                          style: theme.textTheme.labelSmall
                              ?.copyWith(color: MaabColors.gold400)),
                      const Spacer(),
                      const Icon(Icons.menu_book_rounded,
                          size: 17, color: MaabColors.gold400),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Text(
                    _refText(todayRef),
                    style: const TextStyle(
                      fontFamily: MaabFonts.scripture,
                      fontSize: 17,
                      height: 2.0,
                      color: MaabColors.onGreen,
                    ),
                  ),
                  const SizedBox(height: 6),
                  // مصدر الدعاء فوق البطاقة الخضراء الغامقة: كريمي شفاف مش muted.
                  Text(
                    _refSource(todayRef),
                    style: theme.textTheme.labelSmall?.copyWith(
                        color: p.onGreen.withValues(alpha: 0.78)),
                  ),
                ],
              ),
            ),
          const SizedBox(height: 14),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (var i = 0; i < _filters.length; i++)
                MaabChip(
                  label: _filters[i],
                  selected: _filter == i,
                  onTap: () => setState(() => _filter = i),
                ),
            ],
          ),
          const SizedBox(height: 16),
          if (_filter == 1) ...[
            for (final ref in quranic)
              Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: MaabCard(
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (_) => SurahScreen(
                        surahNumber: ref.surah,
                        initialAyah: ref.from,
                      ),
                    ),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        ref.label.isEmpty ? 'دعاء قرآني' : ref.label,
                        style: theme.textTheme.labelSmall
                            ?.copyWith(color: p.goldInk),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        _refText(ref),
                        style: TextStyle(
                          fontFamily: MaabFonts.scripture,
                          fontSize: 17,
                          height: 2.0,
                          color: p.text,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(_refSource(ref),
                          style: theme.textTheme.labelSmall
                              ?.copyWith(color: p.muted)),
                    ],
                  ),
                ),
              ),
          ] else
            for (final c in categories)
              Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: MaabCard(
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (_) =>
                          DhikrCategoryScreen(category: c, withCounter: false),
                    ),
                  ),
                  child: Row(
                    children: [
                      const MaabIconBox(icon: Icons.volunteer_activism_rounded),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          c.title,
                          style: theme.textTheme.titleSmall
                              ?.copyWith(fontWeight: FontWeight.w600),
                        ),
                      ),
                      Text(ar(c.items.length),
                          style: theme.textTheme.labelSmall
                              ?.copyWith(color: p.muted)),
                      Icon(Icons.chevron_right_rounded,
                          size: 20, color: p.muted),
                    ],
                  ),
                ),
              ),
        ],
      ),
    );
  }

  static String _refText(DuaRef ref) {
    final surah = QuranRepo.i.surah(ref.surah);
    final parts = <String>[];
    for (var a = ref.from; a <= ref.to; a++) {
      final ayah = surah.ayahs
          .firstWhere((x) => x.n == a, orElse: () => surah.ayahs.first);
      parts.add('${ayah.text} ﴿${ar(a)}﴾');
    }
    return parts.join(' ');
  }

  static String _refSource(DuaRef ref) {
    final surah = QuranRepo.i.surah(ref.surah);
    return 'سورة ${surah.shortName} · الآية ${ar(ref.from)}'
        '${ref.to > ref.from ? '–${ar(ref.to)}' : ''}';
  }
}

