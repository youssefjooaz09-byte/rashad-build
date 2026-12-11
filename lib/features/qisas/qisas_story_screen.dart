import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/format.dart';
import '../../data/content.dart';
import '../../data/quran_repo.dart';
import '../../theme/app_theme.dart';
import '../../theme/maab_theme.dart';

/// شرح حكاية قرآنية بالعامية المصرية، مبني على نص الآيات وتفسير معتمد.
class QisasStoryText {
  const QisasStoryText({
    required this.id,
    required this.paras,
    required this.src,
  });

  final String id;
  final List<String> paras;

  /// التفاسير اللي اتبنى عليها الشرح.
  final List<String> src;

  static List<QisasStoryText>? _cache;

  static Future<List<QisasStoryText>> load() async {
    final cached = _cache;
    if (cached != null) return cached;
    final raw =
        jsonDecode(await rootBundle.loadString('assets/data/qisas_stories.json'))
            as Map<String, dynamic>;
    final out = <QisasStoryText>[];
    for (final s in (raw['stories'] as List)) {
      final m = s as Map<String, dynamic>;
      out.add(
        QisasStoryText(
          id: m['id'] as String,
          paras: ((m['paras'] as List?) ?? const [])
              .map((e) => e.toString())
              .toList(),
          src: ((m['src'] as List?) ?? const [])
              .map((e) => e.toString())
              .toList(),
        ),
      );
    }
    _cache = out;
    return out;
  }

  static QisasStoryText? byId(List<QisasStoryText> all, String id) {
    for (final s in all) {
      if (s.id == id) return s;
    }
    return null;
  }
}

class QisasStoryScreen extends StatefulWidget {
  const QisasStoryScreen({super.key, required this.story});

  final StoryRef story;

  @override
  State<QisasStoryScreen> createState() => _QisasStoryScreenState();
}

class _QisasStoryScreenState extends State<QisasStoryScreen> {
  late final Future<List<QisasStoryText>> _future = QisasStoryText.load();

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final p = MaabTheme.paletteOf(context);
    final s = widget.story;
    final surah = QuranRepo.i.surah(s.s);
    final ayahs = surah.ayahs.where((a) => a.n >= s.a && a.n <= s.b).toList();
    return Scaffold(
      appBar: AppBar(title: Text(s.t)),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 32),
        children: [
          // الآية في كارت لوحدها، عشان تبان منفصلة عن الشرح.
          Container(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
            decoration: BoxDecoration(
              color: p.surface,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: p.gold.withValues(alpha: 0.45)),
            ),
            child: Column(
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        'سورة ${surah.shortName}',
                        style: theme.textTheme.labelMedium?.copyWith(
                          color: p.goldInk,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    Text(
                      s.a == s.b
                          ? 'الآية ${ar(s.a)}'
                          : 'الآيات ${ar(s.a)}–${ar(s.b)}',
                      style: theme.textTheme.labelSmall?.copyWith(
                        color: p.muted,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                // الآيات بتسكرول جوه الكارت لو طويلة، عشان الحكاية تبان
                // من غير ما تحتاج تنزل صفحة كاملة الأول.
                ConstrainedBox(
                  constraints: const BoxConstraints(maxHeight: 250),
                  child: SingleChildScrollView(
                    child: Text(
                      [
                        for (final a in ayahs) '${a.text} ﴿${ar(a.n)}﴾',
                      ].join(' '),
                      textAlign: TextAlign.justify,
                      textDirection: TextDirection.rtl,
                      style: TextStyle(
                        fontFamily: AppTheme.quranFont,
                        fontSize: 19,
                        height: 2.0,
                        color: p.text,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 18),
          FutureBuilder<List<QisasStoryText>>(
            future: _future,
            builder: (context, snap) {
              final all = snap.data;
              final text = all == null ? null : QisasStoryText.byId(all, s.id);
              if (snap.connectionState != ConnectionState.done) {
                return const Center(
                  child: Padding(
                    padding: EdgeInsets.all(24),
                    child: CircularProgressIndicator(strokeWidth: 2),
                  ),
                );
              }
              if (text == null) {
                return Text(
                  'الشرح لسه مش جاهز للحكاية دي.',
                  style: theme.textTheme.bodyMedium?.copyWith(color: p.muted),
                );
              }
              return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'الحكاية',
                    style: theme.textTheme.titleSmall?.copyWith(
                      color: p.goldInk,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 8),
                  for (final para in text.paras)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 12),
                      child: Text(
                        para,
                        textAlign: TextAlign.start,
                        style: theme.textTheme.bodyMedium?.copyWith(
                          fontSize: 16,
                          height: 2.0,
                        ),
                      ),
                    ),
                  if (text.src.isNotEmpty)
                    Padding(
                      padding: const EdgeInsets.only(top: 6),
                      child: Text(
                        'المصدر: ${text.src.join(' · ')}',
                        style: theme.textTheme.labelSmall?.copyWith(
                          color: p.muted,
                        ),
                      ),
                    ),
                ],
              );
            },
          ),
        ],
      ),
    );
  }
}

