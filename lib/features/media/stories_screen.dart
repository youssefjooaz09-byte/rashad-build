import 'package:flutter/material.dart';


import '../../core/format.dart';
import '../../data/content.dart';
import '../../data/quran_repo.dart';
import '../../theme/maab_theme.dart';
import '../../theme/maab_widgets.dart';
import '../qisas/qisas_story_screen.dart';
import '../../theme/app_theme.dart';
import '../../theme/maab_states.dart';

class StoriesScreen extends StatelessWidget {
  const StoriesScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 2,
      child: Scaffold(
        appBar: MaabGreenAppBar(title: 'قصص وعبر',
          // الألوان جاية من MaabGreenAppBar (أبيض على الأخضر).
          bottom: const TabBar(
            tabs: [Tab(text: 'قصص قرآنية'), Tab(text: 'حكايات')],
          ),
        ),
        body: const TabBarView(children: [_QuranStories(), _Hekayat()]),
      ),
    );
  }
}

class _QuranStories extends StatelessWidget {
  const _QuranStories();

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final p = MaabTheme.paletteOf(context);
    return ListView.separated(
      padding: const EdgeInsets.fromLTRB(16, 10, 16, 28),
      itemCount: ContentRepo.i.stories.isEmpty ? 1 : ContentRepo.i.stories.length,
      separatorBuilder: (_, i) => const SizedBox(height: 8),
      itemBuilder: (context, i) {
          if (ContentRepo.i.stories.isEmpty) {
            return const MaabStateView.empty(
              title: 'مفيش حكايات هنا',
              message: 'المحتوى بيحمّل من أصول التطبيق.',
              icon: Symbols.auto_stories,
            );
          }
        final s = ContentRepo.i.stories[i];
        final surah = QuranRepo.i.surah(s.s);
        return Material(
          color: p.surface,
          borderRadius: BorderRadius.circular(14),
          child: InkWell(
            borderRadius: BorderRadius.circular(14),
            onTap: () => Navigator.of(context).push(
              MaterialPageRoute(builder: (_) => QisasStoryScreen(story: s)),
            ),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const MaabDisc(Icons.auto_stories_rounded),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(s.t,
                            style: theme.textTheme.titleSmall?.copyWith(fontSize: 16)),
                      ),
                      const MaabChevron(),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        surah.shortName,
                        style: theme.textTheme.labelSmall?.copyWith(
                          fontFamily: AppTheme.quranFont,
                          height: 1.9,
                        ),
                      ),
                      Text(
                        ' · ',
                        style: theme.textTheme.labelSmall?.copyWith(
                          fontFamily: AppTheme.quranFont,
                          height: 1.9,
                        ),
                      ),
                      Directionality(
                        textDirection: TextDirection.ltr,
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            for (final part in [ar(s.a), '-', ar(s.b)])
                              Text(
                                part,
                                style: theme.textTheme.labelSmall?.copyWith(
                                  fontFamily: AppTheme.quranFont,
                                  height: 1.9,
                                ),
                              ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

class _Hekayat extends StatelessWidget {
  const _Hekayat();

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final p = MaabTheme.paletteOf(context);
    return ListView.separated(
      padding: const EdgeInsets.fromLTRB(16, 10, 16, 28),
      itemCount: ContentRepo.i.hekayat.length,
      separatorBuilder: (_, i) => const SizedBox(height: 8),
      itemBuilder: (context, i) {
        final h = ContentRepo.i.hekayat[i];
        return Material(
          color: p.surface,
          borderRadius: BorderRadius.circular(14),
          child: InkWell(
            borderRadius: BorderRadius.circular(14),
            onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => HekayaScreen(hekaya: h))),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const MaabDisc(Icons.history_edu_rounded),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(h.t,
                            style: theme.textTheme.titleSmall?.copyWith(fontSize: 16)),
                      ),
                      const MaabChevron(),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Text(h.sum, maxLines: 2, overflow: TextOverflow.ellipsis, style: theme.textTheme.bodySmall),
                  const SizedBox(height: 4),
                  Text(h.c, style: theme.textTheme.labelSmall?.copyWith(color: p.goldInk)),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

class HekayaScreen extends StatelessWidget {
  const HekayaScreen({super.key, required this.hekaya});
  final Hekaya hekaya;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final p = MaabTheme.paletteOf(context);
    return Scaffold(
      appBar: MaabGreenAppBar(title: hekaya.t),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(18, 10, 18, 32),
        children: [
          Text(hekaya.sum, style: theme.textTheme.bodyMedium?.copyWith(color: p.goldInk, height: 1.9)),
          const SizedBox(height: 14),
          // الموقع بيعرض عناوين المشاهد كعناوين، والنص عندنا مخزّن بعلامة
          // «## » قبل العنوان — بنشيل العلامة ونعرضه عنوانًا زي الموقع.
          ...hekaya.body.map((para) {
            final isHead = para.startsWith('## ');
            final text = isHead ? para.substring(3) : para;
            return Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: Text(
                text,
                textAlign: isHead ? TextAlign.start : TextAlign.justify,
                style: isHead
                    ? theme.textTheme.titleSmall?.copyWith(
                        color: p.goldInk,
                        fontWeight: FontWeight.w700,
                        height: 1.6,
                      )
                    : theme.textTheme.bodyMedium?.copyWith(height: 1.95),
              ),
            );
          }),
        ],
      ),
    );
  }
}

