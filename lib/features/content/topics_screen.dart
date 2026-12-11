import 'package:flutter/material.dart';

import '../../data/content.dart';
import '../../theme/maab_theme.dart';
import '../../theme/maab_widgets.dart';
import '../../theme/maab_states.dart';

class TopicsScreen extends StatelessWidget {
  const TopicsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      appBar: MaabGreenAppBar(title: 'الفقه والأخلاق'),
      body: ListView.separated(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 28),
        itemCount: ContentRepo.i.topics.isEmpty ? 1 : ContentRepo.i.topics.length,
        separatorBuilder: (_, i) => const SizedBox(height: 10),
        itemBuilder: (context, i) {
          if (ContentRepo.i.topics.isEmpty) {
            return const MaabStateView.empty(
              title: 'مفيش موضوعات هنا',
              message: 'المحتوى بيحمّل من أصول التطبيق.',
              icon: Symbols.menu_book,
            );
          }
          final t = ContentRepo.i.topics[i];
          return MaabCard(
            onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => TopicScreen(topic: t))),
            padding: const EdgeInsets.fromLTRB(14, 14, 14, 14),
            child: Row(
              children: [
                const MaabDisc(Icons.spa_rounded),
                const SizedBox(width: 12),
                Expanded(child: Text(t.title, style: theme.textTheme.titleLarge)),
                const MaabChevron(),
              ],
            ),
          );
        },
      ),
    );
  }
}

class TopicScreen extends StatelessWidget {
  const TopicScreen({super.key, required this.topic});
  final Topic topic;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final p = MaabTheme.paletteOf(context);
    return Scaffold(
      appBar: MaabGreenAppBar(title: topic.title),
      body: ListView.builder(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 28),
        itemCount: topic.sections.length,
        itemBuilder: (context, i) {
          final s = topic.sections[i];
          return Padding(
            padding: const EdgeInsets.only(bottom: 16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(s.t, style: theme.textTheme.titleMedium?.copyWith(fontFamily: 'Amiri', fontSize: 18, color: p.goldInk)),
                const SizedBox(height: 6),
                ...s.paras.map((p) => Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: Text(p, textAlign: TextAlign.justify, style: theme.textTheme.bodyMedium?.copyWith(height: 1.95)),
                    )),
              ],
            ),
          );
        },
      ),
    );
  }
}

