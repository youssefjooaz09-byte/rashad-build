import 'package:flutter/material.dart';

import '../../theme/maab_theme.dart';
import '../home/site_hero.dart';
import '../more/site_page.dart';
import 'site_kids_data.dart';
import '../hadith/hadith_screen.dart';
import '../quran/site_reader_screen.dart';

/// «ركن الأطفال» بنفس صفحة الموقع: نفس المقدمة، ونفس الأقسام الثلاثة
/// (سور قصيرة للحفظ، أحاديث قصيرة، أذكار يومية) بنفس النصوص حرفيًا.
class SiteKidsScreen extends StatelessWidget {
  const SiteKidsScreen({super.key});

  void _open(BuildContext context, SiteKidsItem it) {
    final h = it.href;
    if (h.startsWith('surah.html')) {
      final n = int.tryParse(Uri.parse(h).queryParameters['s'] ?? '') ?? 1;
      Navigator.of(context).push(
        MaterialPageRoute<void>(builder: (_) => SiteSurahReaderScreen(surah: n)),
      );
      return;
    }
    if (h.startsWith('hadith.html')) {
      Navigator.of(context).push(
        MaterialPageRoute<void>(builder: (_) => const HadithScreen()),
      );
    }
  }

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
                      const SiteCrumbs(current: 'ركن الأطفال'),
                      const SiteSecTitle('ركن الأطفال'),
                      const SiteNoticeCard(siteKidsNotice),
                      for (final sec in siteKidsSections) ...[
                        _SecHeading(sec.title),
                        for (final it in sec.items) ...[
                          _KidsCard(item: it, onTap: () => _open(context, it)),
                          const SizedBox(height: 8),
                        ],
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
}

class _SecHeading extends StatelessWidget {
  const _SecHeading(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    final p = MaabTheme.paletteOf(context);
    return Padding(
      padding: const EdgeInsets.only(top: 18, bottom: 8),
      child: Text(
        text,
        style: TextStyle(
          fontFamily: MaabFonts.scripture,
          fontSize: 24,
          height: 45.6 / 24,
          fontWeight: FontWeight.w600,
          color: p.goldInk,
        ),
      ),
    );
  }
}

/// .card في صفحة الأطفال: عنوان بخط عريض + زر صغير، والنص بخط Amiri 21.6/2.3.
class _KidsCard extends StatelessWidget {
  const _KidsCard({required this.item, required this.onTap});

  final SiteKidsItem item;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final p = MaabTheme.paletteOf(context);
    final hasLink = item.href.isNotEmpty;
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: p.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: p.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  item.title,
                  style: TextStyle(
                    fontFamily: MaabFonts.ui,
                    fontSize: 14.4,
                    fontWeight: FontWeight.w700,
                    color: p.text,
                  ),
                ),
              ),
              if (hasLink)
                GestureDetector(
                  onTap: onTap,
                  child: Container(
                    constraints: const BoxConstraints(minHeight: 44),
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 2),
                    decoration: BoxDecoration(
                      color: p.isDark ? p.surface : Colors.white,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: p.border),
                    ),
                    child: Align(
                      widthFactor: 1,
                      heightFactor: 1,
                      child: Text(
                        'اقرأ واستمع',
                        style: TextStyle(
                          fontFamily: MaabFonts.heading,
                          fontSize: 13.12,
                          fontWeight: FontWeight.w700,
                          color: p.isDark ? p.text : const Color(0xFF263D58),
                        ),
                      ),
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            item.body,
            style: TextStyle(
              fontFamily: MaabFonts.scripture,
              fontSize: 21.6,
              height: 2.3,
              color: p.text,
            ),
          ),
        ],
      ),
    );
  }
}
