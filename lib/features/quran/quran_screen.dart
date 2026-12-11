import 'package:flutter/material.dart';

import '../../core/app_state.dart';
import '../../core/format.dart';
import '../../core/strings.dart';
import '../../data/models.dart';
import '../../data/quran_repo.dart';
import '../../theme/maab_theme.dart';
import '../../theme/maab_widgets.dart';
import '../content/search_screen.dart';
import 'mushaf_reader_screen.dart';
import '../../theme/app_theme.dart';

class QuranScreen extends StatefulWidget {
  const QuranScreen({super.key});

  @override
  State<QuranScreen> createState() => _QuranScreenState();
}

class _QuranScreenState extends State<QuranScreen> with SingleTickerProviderStateMixin {
  late final TabController _tabs = TabController(length: 3, vsync: this);

  @override
  void dispose() {
    _tabs.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final p = MaabTheme.paletteOf(context);
    return Scaffold(
      appBar: MaabGreenAppBar(title: context.tr('quran.title'),
        actions: [
          IconButton(
            tooltip: context.tr('quran.search'),
            // بحث واحد للتطبيق كله: نفس SearchScreen، وبتفتح على نافيجيتور
            // التاب الحالي عشان الرجوع يرجّع للقرآن.
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute(builder: (_) => const SearchScreen()),
            ),
            icon: const Icon(Icons.search_rounded),
          ),
        ],
        bottom: TabBar(
          controller: _tabs,
          indicatorColor: p.goldInk,
          labelColor: Colors.white,
          unselectedLabelColor: Colors.white.withValues(alpha: 0.88),
          tabs: [
            Tab(text: context.tr('quran.surahs')),
            Tab(text: context.tr('quran.juz')),
            Tab(text: context.tr('quran.favorites')),
          ],
        ),
      ),
      body: TabBarView(
        controller: _tabs,
        children: const [
          _SurahList(),
          _JuzList(),
          _FavoriteList(),
        ],
      ),
    );
  }
}

class _SurahList extends StatelessWidget {
  const _SurahList();

  @override
  Widget build(BuildContext context) {
    final surahs = QuranRepo.i.surahs;
    final state = AppScope.of(context);
    // قبل أي قراءة مفيش كروت خالص: «أكمل من حيث وقفت» ما تظهرش غير لما
    // يكون فيه موضع محفوظ فعلًا.
    final heads = <Widget>[
      if (state.hasLastRead)
        _ResumeCard(
          title: 'أكمل من حيث وقفت',
          name: state.lastReadName,
          ayah: state.lastAyah ?? 1,
          page: state.lastMushafPage,
          icon: Icons.play_circle_fill_rounded,
        ),
      if (state.hasBookmark)
        _ResumeCard(
          title: 'علامتي',
          name: state.bookmarkName,
          ayah: state.bookmarkAyah,
          page: state.bookmarkPage,
          icon: Icons.bookmark_rounded,
          onClear: () => state.clearBookmark(),
        ),
    ];
    return ListView.separated(
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
      itemCount: heads.length + surahs.length,
      separatorBuilder: (_, i) => const SizedBox(height: 6),
      itemBuilder: (context, i) => i < heads.length
          ? heads[i]
          : SurahTile(surah: surahs[i - heads.length]),
    );
  }
}

/// كارت «أكمل من حيث وقفت» / «علامتي»: بيفتح صفحة المصحف اللي فيها الموضع.
class _ResumeCard extends StatelessWidget {
  const _ResumeCard({
    required this.title,
    required this.name,
    required this.ayah,
    required this.page,
    required this.icon,
    this.onClear,
  });

  final String title;
  final String name;
  final int ayah;
  final int page;
  final IconData icon;
  final VoidCallback? onClear;

  @override
  Widget build(BuildContext context) {
    final p = MaabTheme.paletteOf(context);
    final theme = Theme.of(context);
    final sub = [
      if (name.isNotEmpty) 'سورة $name',
      'الآية ${ar(ayah)}',
    ].join(' · ');
    return MaabCard(
      padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
      onTap: () => Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (_) => MushafReaderScreen(initialPage: page),
        ),
      ),
      child: Row(
        children: [
          Icon(icon, color: p.goldInk, size: 22),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: theme.textTheme.titleSmall),
                const SizedBox(height: 2),
                Text(sub, style: theme.textTheme.bodySmall),
              ],
            ),
          ),
          if (onClear != null)
            IconButton(
              tooltip: 'شيل العلامة',
              onPressed: onClear,
              icon: Icon(Icons.close_rounded, size: 18, color: p.muted),
            )
          else
            Icon(Icons.chevron_right_rounded, color: p.muted),
        ],
      ),
    );
  }
}

class SurahTile extends StatelessWidget {
  const SurahTile({super.key, required this.surah, this.onTap});
  final Surah surah;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final p = MaabTheme.paletteOf(context);
    final state = AppScope.of(context);
    final fav = state.isFavorite(surah.n);
    return MaabCard(
      // صفحة المصحف المحروسة هي المسار الافتراضي؛ قارئ الموقع النصّي مش
      // بيبقى الافتراضي لحاجة المستخدم.
      onTap: onTap ??
          () => Navigator.of(context).push(
                MaterialPageRoute(
                  builder: (_) =>
                      MushafReaderScreen(initialSurah: surah.n),
                ),
              ),
      padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
      child: Row(
            children: [
              _NumberBadge(n: surah.n),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      surah.shortName,
                      style: theme.textTheme.titleLarge?.copyWith(fontFamily: AppTheme.quranFont, fontSize: 19, height: 1.9),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '${surah.isMeccan ? context.tr('quran.meccan') : context.tr('quran.medinan')} · ${ar(surah.ayahCount)} آية',
                      style: theme.textTheme.bodySmall,
                    ),
                  ],
                ),
              ),
              IconButton(
                onPressed: () => state.toggleFavorite(surah.n),
                icon: Icon(
                  fav ? Icons.star_rounded : Icons.star_border_rounded,
                  color: fav ? p.gold : p.goldInk.withValues(alpha: 0.55),
                ),
              ),
            ],
          ),
    );
  }
}

class _NumberBadge extends StatelessWidget {
  const _NumberBadge({required this.n});
  final int n;

  @override
  Widget build(BuildContext context) {
    final p = MaabTheme.paletteOf(context);
    return Container(
      width: 40,
      height: 40,
      decoration: BoxDecoration(
        color: p.goldInk.withValues(alpha: 0.13),
        borderRadius: BorderRadius.circular(13),
        border: Border.all(color: p.goldInk.withValues(alpha: 0.35)),
      ),
      alignment: Alignment.center,
      child: Text(
        ar(n),
        style: Theme.of(context).textTheme.labelMedium?.copyWith(
              color: p.goldInk,
              fontWeight: FontWeight.w700,
              fontSize: 13,
            ),
      ),
    );
  }
}

class _JuzList extends StatelessWidget {
  const _JuzList();

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final p = MaabTheme.paletteOf(context);
    final juz = QuranRepo.i.juzStarts;
    return ListView.separated(
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
      itemCount: juz.length,
      separatorBuilder: (_, i) => const SizedBox(height: 6),
      itemBuilder: (context, i) {
        final j = juz[i];
        final surah = QuranRepo.i.surah(j.surah);
        return MaabCard(
          onTap: () => Navigator.of(context).push(
            MaterialPageRoute(
              builder: (_) => MushafReaderScreen(
                initialSurah: surah.n,
                initialAyah: j.ayah,
              ),
            ),
          ),
          padding: const EdgeInsets.fromLTRB(12, 12, 12, 12),
          child: Row(
                children: [
                  _NumberBadge(n: j.juz),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('الجزء ${ar(j.juz)}', style: theme.textTheme.titleMedium),
                        const SizedBox(height: 2),
                        Text(
                          'يبدأ من سورة ${surah.shortName} · الآية ${ar(j.ayah)}',
                          style: theme.textTheme.bodySmall,
                        ),
                      ],
                    ),
                  ),
                  Icon(Icons.chevron_right_rounded, size: 18, color: p.muted),
                ],
              ),
    );
      },
    );
  }
}

class _FavoriteList extends StatelessWidget {
  const _FavoriteList();

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    final favs = state.favoriteSurahs;
    final theme = Theme.of(context);
    if (favs.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Text(
            context.tr('home.noFav'),
            textAlign: TextAlign.center,
            style: theme.textTheme.bodyMedium,
          ),
        ),
      );
    }
    return ListView.separated(
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
      itemCount: favs.length,
      separatorBuilder: (_, i) => const SizedBox(height: 6),
      itemBuilder: (context, i) => SurahTile(surah: QuranRepo.i.surah(favs[i])),
    );
  }
}

