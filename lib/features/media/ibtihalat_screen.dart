import 'package:flutter/material.dart';

import '../../data/content.dart';
import '../../features/quran/player.dart';
import '../../theme/maab_theme.dart';
import '../../theme/maab_widgets.dart';
import '../../theme/maab_states.dart';

/// قسم الابتهالات: مبتهلون وتسجيلاتهم الأصلية من archive.org.
/// كل مقطع له رابط مباشر موثّق، والتشغيل من نفس مشغّل التطبيق.
class IbtihalatScreen extends StatefulWidget {
  const IbtihalatScreen({super.key});

  @override
  State<IbtihalatScreen> createState() => _IbtihalatScreenState();
}

class _IbtihalatScreenState extends State<IbtihalatScreen> {
  final AudioController _audio = AudioController.i;
  final TextEditingController _q = TextEditingController();
  String _needle = '';

  @override
  void dispose() {
    _q.dispose();
    super.dispose();
  }

  List<Munshid> get _list {
    final all = ContentRepo.i.munshids;
    if (_needle.isEmpty) return all;
    final n = _needle.trim();
    return [
      for (final m in all)
        if (m.n.contains(n) || m.tracks.any((t) => t.title.contains(n))) m,
    ];
  }

  Future<void> _play(Munshid m, int i) {
    return _audio.playQueue([
      for (final t in m.tracks)
        AudioItem(id: t.url, title: t.title, subtitle: m.n, url: t.url),
    ], i);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final p = MaabTheme.paletteOf(context);
    final list = _list;
    return Scaffold(
      appBar: MaabGreenAppBar(title: 'الابتهالات'),
      body: AnimatedBuilder(
        animation: _audio,
        builder: (context, _) => ListView(
          padding: const EdgeInsets.fromLTRB(16, 10, 16, 28),
          children: [
            TextField(
              controller: _q,
              decoration: const InputDecoration(
                hintText: 'ابحث باسم المبتهل أو الابتهال',
                prefixIcon: Icon(Icons.search_rounded),
              ),
              onChanged: (v) => setState(() => _needle = v),
            ),
            const SizedBox(height: 10),
            Text(
              'تسجيلات المبتهلين الأصلية من أرشيف الإنترنت، وتُشغَّل من نفس المشغّل.',
              style: theme.textTheme.bodySmall?.copyWith(
                color: p.muted,
                height: 1.7,
              ),
            ),
            const SizedBox(height: 12),
            if (list.isEmpty)
              const Padding(
                padding: EdgeInsets.only(top: 16),
                child: MaabStateView.empty(
                  title: 'مفيش نتيجة بالاسم ده',
                  message: 'جرّب جزء من اسم الابتهال.',
                  icon: Symbols.search_off,
                ),
              ),
            for (final m in list) ...[
              Material(
                color: p.surface,
                borderRadius: BorderRadius.circular(16),
                clipBehavior: Clip.antiAlias,
                child: ExpansionTile(
                  shape: const Border(),
                  tilePadding: const EdgeInsets.symmetric(horizontal: 12),
                  leading: const MaabDisc(Icons.campaign_rounded),
                  title: Text(
                    m.n,
                    style: theme.textTheme.titleSmall?.copyWith(fontSize: 16),
                  ),
                  subtitle: Text(
                    '${m.r} · ${m.tracks.length} تسجيل',
                    style: theme.textTheme.labelSmall?.copyWith(color: p.muted),
                  ),
                  children: [
                    if (m.b.isNotEmpty)
                      Padding(
                        padding: const EdgeInsets.fromLTRB(14, 0, 14, 10),
                        child: Text(
                          m.b,
                          textAlign: TextAlign.justify,
                          style: theme.textTheme.bodyMedium?.copyWith(
                            height: 1.9,
                          ),
                        ),
                      ),
                    for (var k = 0; k < m.tracks.length; k++)
                      ListTile(
                        dense: true,
                        leading: Icon(
                          _audio.current?.id == m.tracks[k].url &&
                                  _audio.player.playing
                              ? Icons.pause_circle_filled_rounded
                              : Icons.play_circle_outline_rounded,
                          color: p.goldInk,
                        ),
                        title: Text(
                          m.tracks[k].title,
                          style: theme.textTheme.bodyMedium,
                        ),
                        onTap: () => _audio.current?.id == m.tracks[k].url
                            ? _audio.toggle()
                            : _play(m, k),
                      ),
                    const SizedBox(height: 6),
                  ],
                ),
              ),
              const SizedBox(height: 8),
            ],
          ],
        ),
      ),
    );
  }
}

