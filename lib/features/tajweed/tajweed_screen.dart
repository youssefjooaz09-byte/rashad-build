import 'package:flutter/material.dart';

import '../../core/format.dart';
import '../../data/tajweed.dart';
import '../../theme/app_theme.dart';
import '../../theme/maab_theme.dart';
import '../quran/mushaf_page.dart';
import '../quran/mushaf_reader_screen.dart';

/// قسم «الأحكام»: الأبواب ثم الحكم ثم أمثلته من القرآن. النصوص كلها من
/// assets/data/tajweed.json كما وصلت، والتنبيه ومواضع الخلاف تظهر كما هي.
class TajweedScreen extends StatelessWidget {
  const TajweedScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final t = Tajweed.i;
    final p = MaabTheme.paletteOf(context);
    return Scaffold(
      appBar: AppBar(title: Text(t.title)),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 28),
        children: [
          Text(t.subtitle, style: TextStyle(color: p.goldInk, fontSize: 13)),
          const SizedBox(height: 8),
          Text(t.intro, style: TextStyle(color: p.muted, fontSize: 13, height: 1.8)),
          const SizedBox(height: 6),
          Text('الرواية: ${t.riwayah}', style: TextStyle(color: p.muted, fontSize: 12)),
          const SizedBox(height: 18),
          for (var i = 0; i < t.chapters.length; i++) ...[
            _chapterCard(context, t, i),
            const SizedBox(height: 10),
          ],
          if (t.tanbih.isNotEmpty) ...[
            const SizedBox(height: 8),
            _noteCard(context, 'تنبيه', t.tanbih),
          ],
          if (t.glossary.isNotEmpty) ...[
            const SizedBox(height: 22),
            _sectionTitle(context, 'مصطلحات'),
            for (final g in t.glossary)
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: RichText(
                  textDirection: TextDirection.rtl,
                  text: TextSpan(
                    style: TextStyle(color: p.muted, fontSize: 13, height: 1.7),
                    children: [
                      TextSpan(
                        text: '${g.term}: ',
                        style: TextStyle(color: p.text, fontWeight: FontWeight.w700),
                      ),
                      TextSpan(text: g.definition),
                    ],
                  ),
                ),
              ),
          ],
          if (t.references.isNotEmpty) ...[
            const SizedBox(height: 18),
            _sectionTitle(context, 'المراجع'),
            for (final r in t.references)
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('${r.title} — ${r.author}',
                        style: TextStyle(color: p.text, fontSize: 13, fontWeight: FontWeight.w600)),
                    Text('${r.kind}${r.note.isEmpty ? '' : ' · ${r.note}'}',
                        style: TextStyle(color: p.muted, fontSize: 12, height: 1.6)),
                  ],
                ),
              ),
          ],
        ],
      ),
    );
  }

  Widget _sectionTitle(BuildContext context, String s) {
    final p = MaabTheme.paletteOf(context);
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Text(s, style: TextStyle(color: p.goldInk, fontSize: 15, fontWeight: FontWeight.w700)),
    );
  }

  Widget _noteCard(BuildContext context, String head, String body) {
    final p = MaabTheme.paletteOf(context);
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: p.gold.withValues(alpha: 0.07),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: p.gold.withValues(alpha: 0.45)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(head, style: TextStyle(color: p.goldInk, fontSize: 13, fontWeight: FontWeight.w700)),
          const SizedBox(height: 6),
          Text(body, style: TextStyle(color: p.text, fontSize: 13, height: 1.9)),
        ],
      ),
    );
  }

  Widget _chapterCard(BuildContext context, Tajweed t, int i) {
    final p = MaabTheme.paletteOf(context);
    final c = t.chapters[i];
    return InkWell(
      borderRadius: BorderRadius.circular(16),
      onTap: () => Navigator.of(context).push(
        MaterialPageRoute(builder: (_) => TajweedChapterScreen(chapterIndex: i)),
      ),
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: p.surface,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: p.border),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  width: 30,
                  height: 30,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: p.gold.withValues(alpha: 0.14),
                  ),
                  child: Text(ar(i + 1), style: TextStyle(color: p.goldInk, fontSize: 13)),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(c.title,
                      style: TextStyle(color: p.text, fontSize: 16, fontWeight: FontWeight.w700)),
                ),
                Text('${ar(c.rules.length)} أحكام',
                    style: TextStyle(color: p.muted, fontSize: 11)),
              ],
            ),
            const SizedBox(height: 8),
            Text(c.summary, style: TextStyle(color: p.muted, fontSize: 12.5, height: 1.8)),
          ],
        ),
      ),
    );
  }
}

/// باب واحد: أحكامه، وكل حكم يفتح صفحته.
class TajweedChapterScreen extends StatelessWidget {
  const TajweedChapterScreen({super.key, required this.chapterIndex});

  final int chapterIndex;

  @override
  Widget build(BuildContext context) {
    final c = Tajweed.i.chapters[chapterIndex];
    final p = MaabTheme.paletteOf(context);
    return Scaffold(
      appBar: AppBar(title: Text(c.title)),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 28),
        children: [
          Text(c.summary, style: TextStyle(color: p.muted, fontSize: 13, height: 1.85)),
          const SizedBox(height: 16),
          for (var i = 0; i < c.rules.length; i++)
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: InkWell(
                borderRadius: BorderRadius.circular(14),
                onTap: () => Navigator.of(context).push(MaterialPageRoute(
                  builder: (_) => TajweedRuleScreen(chapterIndex: chapterIndex, ruleIndex: i),
                )),
                child: Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: p.surface,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: p.border),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(c.rules[i].title,
                          style: TextStyle(color: p.goldInk, fontSize: 15, fontWeight: FontWeight.w700)),
                      const SizedBox(height: 6),
                      Text(c.rules[i].definition,
                          style: TextStyle(color: p.text, fontSize: 13, height: 1.8)),
                    ],
                  ),
                ),
              ),
            ),
          if (c.matn.isNotEmpty) _matn(context, c),
        ],
      ),
    );
  }

  Widget _matn(BuildContext context, TajweedChapter c) {
    final p = MaabTheme.paletteOf(context);
    return Container(
      margin: const EdgeInsets.only(top: 12),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: p.surfaceAlt,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: p.gold.withValues(alpha: 0.35)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('من المتن', style: TextStyle(color: p.goldInk, fontSize: 12, fontWeight: FontWeight.w700)),
          const SizedBox(height: 8),
          for (final m in c.matn) ...[
            Text(m.text,
                textDirection: TextDirection.rtl,
                style: TextStyle(fontFamily: AppTheme.quranFont, fontSize: 16, height: 2.0, color: p.text)),
            const SizedBox(height: 4),
            Text(ar('${Tajweed.i.ref(m.referenceId)?.title ?? ''} · ${m.locator}'),
                style: TextStyle(color: p.muted, fontSize: 11)),
            const SizedBox(height: 10),
          ],
        ],
      ),
    );
  }
}

/// حكم واحد: التعريف، الحروف/الشرط، الأمثلة (كل مثال يفتح الآية في المصحف)،
/// وسطور المتن في الأسفل مع نسبتها.
class TajweedRuleScreen extends StatelessWidget {
  const TajweedRuleScreen({super.key, required this.chapterIndex, required this.ruleIndex});

  final int chapterIndex;
  final int ruleIndex;

  @override
  Widget build(BuildContext context) {
    final c = Tajweed.i.chapters[chapterIndex];
    final r = c.rules[ruleIndex];
    final p = MaabTheme.paletteOf(context);
    return Scaffold(
      appBar: AppBar(title: Text(r.title)),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 28),
        children: [
          Text(c.title, style: TextStyle(color: p.muted, fontSize: 12)),
          const SizedBox(height: 8),
          Text(r.definition, style: TextStyle(color: p.text, fontSize: 14, height: 1.9)),
          if (r.letters.isNotEmpty) ...[
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final l in r.letters)
                  Container(
                    width: 34,
                    height: 34,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: p.gold.withValues(alpha: 0.12),
                      border: Border.all(color: p.gold.withValues(alpha: 0.5)),
                    ),
                    child: Text(l,
                        style: TextStyle(fontFamily: AppTheme.quranFont, fontSize: 18, color: p.goldInk)),
                  ),
              ],
            ),
          ],
          if (r.condition.isNotEmpty) ...[
            const SizedBox(height: 12),
            Text(r.condition, style: TextStyle(color: p.muted, fontSize: 13, height: 1.85)),
          ],
          const SizedBox(height: 18),
          Text('أمثلة من القرآن', style: TextStyle(color: p.goldInk, fontSize: 14, fontWeight: FontWeight.w700)),
          const SizedBox(height: 8),
          for (final e in r.examples) _example(context, e),
          if (c.matn.isNotEmpty) ...[
            const SizedBox(height: 16),
            Text('من المتن', style: TextStyle(color: p.goldInk, fontSize: 13, fontWeight: FontWeight.w700)),
            const SizedBox(height: 8),
            for (final m in c.matn) ...[
              Text(m.text,
                  textDirection: TextDirection.rtl,
                  style: TextStyle(fontFamily: AppTheme.quranFont, fontSize: 16, height: 2.0, color: p.text)),
              const SizedBox(height: 4),
              Text(ar('${Tajweed.i.ref(m.referenceId)?.title ?? ''} · ${m.locator}'),
                  style: TextStyle(color: p.muted, fontSize: 11)),
              const SizedBox(height: 12),
            ],
          ],
        ],
      ),
    );
  }

  Widget _example(BuildContext context, TajweedExample e) {
    final p = MaabTheme.paletteOf(context);
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: e.surahNumber == 0
            ? null
            : () => Navigator.of(context).push(MaterialPageRoute(
                  builder: (_) => MushafReaderScreen(
                    initialPage: MushafData.i.pageOf(e.surahNumber, e.ayah),
                  ),
                )),
        child: Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: p.surface,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: p.border),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(e.phrase,
                        textDirection: TextDirection.rtl,
                        style: TextStyle(fontFamily: AppTheme.quranFont, fontSize: 18, color: p.text)),
                  ),
                  Icon(Icons.menu_book_outlined, size: 16, color: p.goldInk),
                ],
              ),
              if (e.note.isNotEmpty) ...[
                const SizedBox(height: 4),
                Text(e.note, style: TextStyle(color: p.muted, fontSize: 12)),
              ],
              const SizedBox(height: 6),
              Text(ar(e.reference), style: TextStyle(color: p.goldInk, fontSize: 11.5)),
            ],
          ),
        ),
      ),
    );
  }
}

