import 'package:flutter/material.dart';

import '../../core/format.dart';
import '../../data/content.dart';
import '../../data/models.dart';
import '../../theme/maab_theme.dart';
import '../home/site_hero.dart';
import '../more/site_page.dart';
import '../quran/player.dart';

/// «الابتهالات والمبتهلون» بنفس صفحة الموقع: نفس الأسماء ونفس الترتيب
/// ونفس الأدوار، واللي مفيش له تسجيل بيقول «بلا تسجيل بعد» زي الموقع.
class SiteIbtihalatScreen extends StatefulWidget {
  const SiteIbtihalatScreen({super.key});

  @override
  State<SiteIbtihalatScreen> createState() => _SiteIbtihalatScreenState();
}

class _SiteIbtihalatScreenState extends State<SiteIbtihalatScreen> {
  /// أسماء الموقع وأدواره بترتيبه (ibtihalat.html).
  static const _site = <(String, String, String)>[
    ('naqshbandi', 'سيد النقشبندي', 'مبتهل'),
    ('tobar', 'نصر الدين طوبار', 'مبتهل'),
    ('imran', 'محمد عمران', 'مبتهل وقارئ'),
    ('fashni', 'طه الفشني', 'مبتهل وقارئ'),
    ('bahtimi', 'كامل يوسف البهتيمي', 'قارئ ومبتهل'),
    ('tukhi', 'محمد الطوخي', 'مبتهل'),
    ('helbawy', 'محمد الهلباوي', 'مبتهل وقارئ'),
    ('ihab', 'إيهاب يونس', 'مبتهل ومنشد'),
    ('tarouti', 'عبد الفتاح الطاروطي', 'قارئ ومبتهل'),
    ('harak', 'عبد الناصر حرك', 'قارئ ومبتهل'),
    ('fayoumi', 'محمد الفيومي', 'مبتهل وقارئ'),
    ('duwaydar', 'عبد الرحيم دويدار', 'مبتهل وقارئ'),
    ('hazin', 'علي حزين', 'قارئ'),
  ];

  String _q = '';

  Munshid? _find(String id) {
    for (final m in ContentRepo.i.munshids) {
      if (m.id == id) return m;
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final p = MaabTheme.paletteOf(context);
    final q = _q.trim();
    final list = [
      for (final s in _site)
        if (q.isEmpty || s.$2.contains(q)) s,
    ];
    final first = list.where((s) => _site.indexOf(s) < 10).toList();
    final second = list.where((s) => _site.indexOf(s) >= 10).toList();
    return Scaffold(
      backgroundColor: p.bg,
      body: Stack(
        children: [
          const SitePageBackdrop(),
          SafeArea(
            bottom: false,
            child: ListView(
              padding: EdgeInsets.only(
                bottom: MediaQuery.of(context).padding.bottom +
                    MaabSize.navBar +
                    24,
              ),
              children: [
                const SiteHeader(),
                Padding(
                  padding: const EdgeInsets.fromLTRB(18, 18, 18, 0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      const SiteCrumbs(current: 'الابتهالات والمبتهلون'),
                      const SiteSecTitle('الابتهالات والمبتهلون'),
                      SiteSearchField(
                        hint: 'ابحث باسم المبتهل…',
                        onChanged: (v) => setState(() => _q = v),
                      ),
                      if (first.isNotEmpty) ...[
                        const SiteGroupTitle('المبتهلون'),
                        for (final s in first) _card(p, s),
                      ],
                      if (second.isNotEmpty) ...[
                        const SiteGroupTitle('مبتهلون وأسماء أخرى أضفناها'),
                        for (final s in second) _card(p, s),
                      ],
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _card(MaabPalette p, (String, String, String) s) {
    final m = _find(s.$1);
    final tracks = m?.tracks ?? const <MunshidTrack>[];
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: GestureDetector(
        onTap: tracks.isEmpty ? null : () => _openTracks(p, s.$2, tracks),
        child: Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: p.surface,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: p.border),
          ),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      s.$2,
                      style: TextStyle(
                        fontFamily: MaabFonts.scripture,
                        fontSize: 20,
                        height: 1.7,
                        fontWeight: FontWeight.w700,
                        color: p.text,
                      ),
                    ),
                    Text(
                      tracks.isEmpty
                          ? '${s.$3} · بلا تسجيل بعد'
                          : '${s.$3} · ${ar(tracks.length)} تسجيلًا',
                      style: TextStyle(
                        fontFamily: MaabFonts.ui,
                        fontSize: 13,
                        color: p.muted,
                      ),
                    ),
                  ],
                ),
              ),
              Icon(Icons.chevron_left_rounded, size: 18, color: p.muted),
            ],
          ),
        ),
      ),
    );
  }

  void _openTracks(MaabPalette p, String name, List<MunshidTrack> tracks) {
    Navigator.of(context).push(MaterialPageRoute<void>(
      builder: (_) => _SiteMunshidTracks(name: name, tracks: tracks),
    ));
  }
}

class _SiteMunshidTracks extends StatelessWidget {
  const _SiteMunshidTracks({required this.name, required this.tracks});

  final String name;
  final List<MunshidTrack> tracks;

  @override
  Widget build(BuildContext context) {
    final p = MaabTheme.paletteOf(context);
    return Scaffold(
      backgroundColor: p.bg,
      body: Stack(
        children: [
          const SitePageBackdrop(),
          SafeArea(
            bottom: false,
            child: ListView(
              padding: EdgeInsets.only(
                bottom: MediaQuery.of(context).padding.bottom +
                    MaabSize.navBar +
                    24,
              ),
              children: [
                const SiteHeader(),
                Padding(
                  padding: const EdgeInsets.fromLTRB(18, 18, 18, 0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      const SiteCrumbs(current: 'الابتهالات والمبتهلون'),
                      SiteSecTitle(name),
                      for (var i = 0; i < tracks.length; i++)
                        Padding(
                          padding: const EdgeInsets.only(bottom: 8),
                          child: GestureDetector(
                            onTap: () => AudioController.i.playOne(AudioItem(
                              id: 'ibtihalat:$name:$i',
                              title: tracks[i].title,
                              subtitle: name,
                              url: tracks[i].url,
                            )),
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 14, vertical: 12),
                              decoration: BoxDecoration(
                                color: p.surface,
                                borderRadius: BorderRadius.circular(12),
                                border: Border.all(color: p.border),
                              ),
                              child: Row(
                                children: [
                                  Icon(Icons.play_circle_outline_rounded,
                                      size: 22, color: p.goldInk),
                                  const SizedBox(width: 10),
                                  Expanded(
                                    child: Text(
                                      tracks[i].title,
                                      style: TextStyle(
                                        fontFamily: MaabFonts.ui,
                                        fontSize: 14.4,
                                        color: p.text,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
