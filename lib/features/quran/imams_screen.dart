import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart' show rootBundle;

import '../../core/format.dart';
import '../../data/quran_repo.dart';
import '../../theme/maab_theme.dart';
import '../../theme/maab_widgets.dart';
import 'player.dart';

/// إمام من أئمة الحرمين بتلاوة كاملة — من `assets/data/imams.json` (نفس بيانات
/// صفحة «الأئمة» في الموقع: الاسم، رابط التلاوات، وأرقام السور المتاحة).
class Imam {
  const Imam({
    required this.id,
    required this.name,
    required this.base,
    required this.surahs,
  });

  final int id;
  final String name;
  final String base;
  final List<int> surahs;

  String urlFor(int surah) => '$base${surah.toString().padLeft(3, '0')}.mp3';
}

/// شاشة «الأئمة»: قائمة الأئمة، وبعدها سور كل إمام للتشغيل.
class ImamsScreen extends StatefulWidget {
  const ImamsScreen({super.key});

  @override
  State<ImamsScreen> createState() => _ImamsScreenState();
}

class _ImamsScreenState extends State<ImamsScreen> {
  List<Imam>? _imams;
  bool _failed = false;

  @override
  void initState() {
    super.initState();
    rootBundle.loadString('assets/data/imams.json').then((raw) {
      final list = (jsonDecode(raw) as List).cast<Map<String, dynamic>>();
      if (!mounted) return;
      setState(() {
        _imams = [
          for (final m in list)
            Imam(
              id: (m['id'] as num).toInt(),
              name: m['name'] as String,
              base: m['base'] as String,
              surahs: [
                for (final s in (m['s'] as List)) (s as num).toInt(),
              ],
            ),
        ];
      });
    }).catchError((Object _) {
      if (mounted) setState(() => _failed = true);
    });
  }

  @override
  Widget build(BuildContext context) {
    final p = MaabTheme.paletteOf(context);
    return Scaffold(
      backgroundColor: p.bg,
      appBar: const MaabGreenAppBar(title: 'الأئمة'),
      body: _failed
          ? Center(
              child: Text(
                'مقدرناش نقرأ قائمة الأئمة.',
                style: TextStyle(fontFamily: MaabFonts.ui, color: p.muted),
              ),
            )
          : _imams == null
              ? const Center(child: CircularProgressIndicator())
              : ListView(
                  padding: const EdgeInsets.fromLTRB(16, 16, 16, 28),
                  children: [
                    Text(
                      'تلاوات كاملة لأئمة الحرمين، من نفس مصدر تلاوات القرآن.',
                      style: TextStyle(
                        fontFamily: MaabFonts.ui,
                        fontSize: 12.5,
                        color: p.muted,
                        height: 1.6,
                      ),
                    ),
                    const SizedBox(height: 14),
                    for (final m in _imams!)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 10),
                        child: _ImamRow(
                          p: p,
                          imam: m,
                          onTap: () => Navigator.of(context).push(
                            MaterialPageRoute<void>(
                              builder: (_) => ImamSurahsScreen(imam: m),
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
    );
  }
}

class _ImamRow extends StatelessWidget {
  const _ImamRow({required this.p, required this.imam, required this.onTap});

  final MaabPalette p;
  final Imam imam;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Material(
        color: p.surface,
        borderRadius: BorderRadius.circular(14),
        child: InkWell(
          borderRadius: BorderRadius.circular(14),
          onTap: onTap,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: p.border),
            ),
            child: Row(
              children: [
                Icon(Icons.person_outline_rounded,
                    size: 22, color: MaabColors.copper),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        imam.name,
                        style: TextStyle(
                          fontFamily: MaabFonts.heading,
                          fontSize: 15,
                          fontWeight: FontWeight.w600,
                          color: p.text,
                        ),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        '${ar(imam.surahs.length)} سورة',
                        style: TextStyle(
                          fontFamily: MaabFonts.ui,
                          fontSize: 11.5,
                          color: p.muted,
                        ),
                      ),
                    ],
                  ),
                ),
                Icon(Icons.chevron_left_rounded, size: 20, color: p.muted),
              ],
            ),
          ),
        ),
      );
}

/// سور الإمام المختار — الضغط على سورة يشغّلها، والتنقّل بعدها بيكمّل.
class ImamSurahsScreen extends StatelessWidget {
  const ImamSurahsScreen({super.key, required this.imam});

  final Imam imam;

  @override
  Widget build(BuildContext context) {
    final p = MaabTheme.paletteOf(context);
    final items = [
      for (final n in imam.surahs)
        AudioItem(
          id: 'imam:${imam.id}:$n',
          title: QuranRepo.i.surah(n).name,
          subtitle: imam.name,
          url: imam.urlFor(n),
        ),
    ];
    return Scaffold(
      backgroundColor: p.bg,
      appBar: MaabGreenAppBar(title: imam.name),
      body: ListView.separated(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 28),
        itemCount: items.length,
        separatorBuilder: (_, _) => const SizedBox(height: 8),
        itemBuilder: (context, i) {
          final n = imam.surahs[i];
          final s = QuranRepo.i.surah(n);
          return Material(
            color: p.surface,
            borderRadius: BorderRadius.circular(12),
            child: InkWell(
              borderRadius: BorderRadius.circular(12),
              onTap: () => AudioController.i.playQueue(items, i),
              child: Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: p.border),
                ),
                child: Row(
                  children: [
                    Container(
                      width: 32,
                      height: 32,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: p.surfaceAlt,
                        shape: BoxShape.circle,
                      ),
                      child: Text(
                        ar(n),
                        style: TextStyle(
                          fontFamily: MaabFonts.ui,
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: p.text,
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            s.name,
                            style: TextStyle(
                              fontFamily: MaabFonts.heading,
                              fontSize: 14.5,
                              fontWeight: FontWeight.w600,
                              color: p.text,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            '${ar(s.ayahs.length)} آية',
                            style: TextStyle(
                              fontFamily: MaabFonts.ui,
                              fontSize: 11,
                              color: p.muted,
                            ),
                          ),
                        ],
                      ),
                    ),
                    Icon(Icons.play_circle_outline_rounded,
                        size: 22, color: MaabColors.copper),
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
