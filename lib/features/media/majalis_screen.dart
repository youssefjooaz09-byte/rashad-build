import 'package:flutter/material.dart';

import '../quran/player.dart';


import '../../core/format.dart';
import '../../data/content.dart';
import '../../theme/maab_theme.dart';
import '../../theme/maab_widgets.dart';
import '../../theme/maab_states.dart';

class MajalisScreen extends StatelessWidget {
  const MajalisScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final p = MaabTheme.paletteOf(context);
    return Scaffold(
      appBar: MaabGreenAppBar(title: 'مجالس العلم'),
      body: ListView.separated(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 28),
        itemCount: ContentRepo.i.majalis.isEmpty ? 1 : ContentRepo.i.majalis.length,
        separatorBuilder: (_, i) => const SizedBox(height: 10),
        itemBuilder: (context, i) {
          if (ContentRepo.i.majalis.isEmpty) {
            return const MaabStateView.empty(
              title: 'مفيش مجالس هنا',
              message: 'المحتوى بيحمّل من أصول التطبيق.',
              icon: Symbols.groups,
            );
          }
          final s = ContentRepo.i.majalis[i];
          return Material(
            color: p.surface,
            borderRadius: BorderRadius.circular(16),
            child: InkWell(
              borderRadius: BorderRadius.circular(16),
              onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => MajlisSeriesScreen(series: s))),
              child: Padding(
                padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        const MaabDisc(Icons.school_rounded),
                        const SizedBox(width: 10),
                        Expanded(child: Text(s.t, style: theme.textTheme.titleMedium)),
                        const MaabChevron(),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Text('${s.a} · ${s.c}', style: theme.textTheme.labelSmall),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}

class MajlisSeriesScreen extends StatefulWidget {
  const MajlisSeriesScreen({super.key, required this.series});
  final MajlisSeries series;

  @override
  State<MajlisSeriesScreen> createState() => _MajlisSeriesScreenState();
}

class _MajlisSeriesScreenState extends State<MajlisSeriesScreen> {
  final AudioController _audio = AudioController.i;

  List<AudioItem> get _items => [
        for (final n in widget.series.ok)
          AudioItem(id: widget.series.url(n), title: 'الحلقة ${ar(n)}', subtitle: widget.series.t, url: widget.series.url(n)),
      ];

  Future<void> _play(int n) async {
    final items = _items;
    final i = widget.series.ok.indexOf(n);
    await _audio.playQueue(items, i < 0 ? 0 : i);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return AnimatedBuilder(animation: _audio, builder: (context, _) => _body(context, theme));
  }

  Widget _body(BuildContext context, ThemeData theme) {
    final p = MaabTheme.paletteOf(context);
    return Scaffold(
      appBar: MaabGreenAppBar(title: widget.series.t),
      body: Column(
        children: [
          Expanded(
            child: ListView.separated(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 20),
              itemCount: widget.series.ok.length,
              separatorBuilder: (_, i) => const Divider(height: 1),
              itemBuilder: (context, i) {
                final n = widget.series.ok[i];
                final url = widget.series.url(n);
                final current = _audio.current?.id == url;
                final playing = current && _audio.player.playing;
                return ListTile(
                  contentPadding: const EdgeInsets.symmetric(horizontal: 4),
                  leading: SizedBox(
                    width: 34,
                    child: Text(ar(n), textAlign: TextAlign.center, style: TextStyle(color: p.goldInk, fontWeight: FontWeight.w700)),
                  ),
                  title: Text('الحلقة ${ar(n)}', style: theme.textTheme.bodyLarge),
                  trailing: current && _audio.loading
                      ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2))
                      : Icon(playing ? Icons.pause_circle_filled_rounded : Icons.play_circle_outline_rounded,
                          color: current ? p.goldInk : null),
                  onTap: () async {
                    if (current) {
                      await _audio.toggle();
                      return;
                    }
                    await _play(n);
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

