import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart' show rootBundle;

import '../../theme/maab_theme.dart';
import '../../theme/maab_widgets.dart';
import '../circles/circles_screens.dart' show openUrl;

/// قسم «الصحابة»: تراجم منقولة بمصادرها، مرتبة بالمجموعات.
class SahabaSource {
  const SahabaSource({required this.book, required this.author, this.section, this.url});
  final String book;
  final String author;
  final String? section;
  final String? url;

  static SahabaSource? from(Object? raw) {
    if (raw is! Map) return null;
    final book = raw['book']?.toString() ?? '';
    if (book.isEmpty) return null;
    return SahabaSource(
      book: book,
      author: raw['author']?.toString() ?? '',
      section: raw['section']?.toString(),
      url: raw['url']?.toString(),
    );
  }
}

class SahabaCompanion {
  SahabaCompanion({
    required this.id,
    required this.name,
    required this.fullName,
    required this.kunya,
    required this.laqab,
    required this.titles,
    required this.categories,
    required this.summary,
    required this.islam,
    required this.relationship,
    required this.biography,
    required this.highlights,
    required this.narrationsCount,
    required this.narrations,
    required this.death,
    required this.source,
    required this.additionalSources,
  });

  final String id;
  final String name;
  final String? fullName;
  final String? kunya;
  final String? laqab;
  final List<String> titles;
  final List<String> categories;
  final String? summary;
  final String? islam;
  final String? relationship;
  final List<({String heading, String text})> biography;
  final List<({String title, String text})> highlights;
  final String? narrationsCount;
  final List<({String text, String ref})> narrations;
  final ({String? hijri, String? age, String? place, String? text}) death;
  final SahabaSource? source;
  final List<SahabaSource> additionalSources;

  static SahabaCompanion from(Map<String, dynamic> m) {
    String? s(Object? v) {
      final t = v?.toString().trim();
      return (t == null || t.isEmpty) ? null : t;
    }

    final deathRaw = m['death'];
    final deathMap = deathRaw is Map ? deathRaw : const {};
    final narrRaw = m['narrations'];
    final narrMap = narrRaw is Map ? narrRaw : const {};
    final items = (narrMap['items'] is List) ? narrMap['items'] as List : const [];
    final addRaw = m['additional_sources'];
    return SahabaCompanion(
      id: m['id']?.toString() ?? '',
      name: m['name']?.toString() ?? '',
      fullName: s(m['full_name']),
      kunya: s(m['kunya']),
      laqab: s(m['laqab']),
      titles: (m['titles'] is List) ? (m['titles'] as List).map((e) => e.toString()).toList() : const [],
      categories: (m['categories'] is List) ? (m['categories'] as List).map((e) => e.toString()).toList() : const [],
      summary: s(m['summary']),
      islam: s(m['islam']),
      relationship: s(m['relationship']),
      biography: (m['biography'] is List)
          ? (m['biography'] as List).whereType<Map>().map((e) {
              return (heading: e['heading']?.toString() ?? '', text: e['text']?.toString() ?? '');
            }).where((e) => e.text.isNotEmpty).toList()
          : const [],
      highlights: (m['highlights'] is List)
          ? (m['highlights'] as List).whereType<Map>().map((e) {
              return (title: e['title']?.toString() ?? '', text: e['text']?.toString() ?? '');
            }).where((e) => e.text.isNotEmpty).toList()
          : const [],
      narrationsCount: s(narrMap['count_text']),
      narrations: items.whereType<Map>().map((e) {
        return (text: e['text']?.toString() ?? '', ref: e['ref']?.toString() ?? '');
      }).where((e) => e.text.isNotEmpty).toList(),
      death: (
        hijri: s(deathMap['hijri']),
        age: s(deathMap['age']),
        place: s(deathMap['place']),
        text: s(deathMap['text']),
      ),
      source: SahabaSource.from(m['source']),
      additionalSources: (addRaw is List)
          ? addRaw.map(SahabaSource.from).whereType<SahabaSource>().toList()
          : const [],
    );
  }
}

class SahabaCategory {
  SahabaCategory({
    required this.id,
    required this.title,
    required this.intro,
    required this.order,
    required this.members,
  });

  final String id;
  final String title;
  final String? intro;
  final int order;
  final List<({String id, String name, String summary})> members;
}

class SahabaData {
  SahabaData({
    required this.title,
    required this.intro,
    required this.note,
    required this.categories,
    required this.companions,
  });

  final String title;
  final String? intro;
  final String? note;
  final List<SahabaCategory> categories;
  final List<SahabaCompanion> companions;

  static SahabaData? _cache;

  static Future<SahabaData> load() async {
    final hit = _cache;
    if (hit != null) return hit;
    final raw = jsonDecode(await rootBundle.loadString('assets/data/sahaba.json')) as Map<String, dynamic>;
    final section = raw['section'] is Map ? raw['section'] as Map : const {};
    final cats = (raw['categories'] as List).whereType<Map>().map((c) {
      final members = (c['companions'] is List) ? c['companions'] as List : const [];
      return SahabaCategory(
        id: c['id']?.toString() ?? '',
        title: c['title']?.toString() ?? '',
        intro: c['intro']?.toString(),
        order: (c['order'] as num?)?.toInt() ?? 0,
        members: members.whereType<Map>().map((e) {
          return (
            id: e['id']?.toString() ?? '',
            name: e['name']?.toString() ?? '',
            summary: e['summary']?.toString() ?? '',
          );
        }).toList(),
      );
    }).toList()
      ..sort((a, b) => a.order.compareTo(b.order));
    final comps = (raw['companions'] as List)
        .whereType<Map>()
        .map((e) => SahabaCompanion.from(Map<String, dynamic>.from(e)))
        .toList();
    final data = SahabaData(
      title: section['title']?.toString() ?? 'الصحابة',
      intro: section['intro']?.toString(),
      note: section['note']?.toString(),
      categories: cats,
      companions: comps,
    );
    _cache = data;
    return data;
  }

  SahabaCompanion? byId(String id) {
    for (final c in companions) {
      if (c.id == id) return c;
    }
    return null;
  }
}

class SahabaScreen extends StatefulWidget {
  const SahabaScreen({super.key});

  @override
  State<SahabaScreen> createState() => _SahabaScreenState();
}

class _SahabaScreenState extends State<SahabaScreen> {
  SahabaData? _data;
  bool _failed = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final d = await SahabaData.load();
      if (mounted) setState(() => _data = d);
    } catch (_) {
      if (mounted) setState(() => _failed = true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final p = MaabTheme.paletteOf(context);
    final data = _data;
    return Scaffold(
      appBar: MaabGreenAppBar(title: 'الصحابة'),
      body: _failed
          ? const _SahabaEmpty()
          : data == null
              ? const Center(child: CircularProgressIndicator())
              : ListView(
                  padding: const EdgeInsets.fromLTRB(20, 12, 20, 30),
                  children: [
                    if (data.intro != null)
                      Text(
                        data.intro!,
                        textAlign: TextAlign.justify,
                        style: theme.textTheme.bodySmall?.copyWith(height: 1.9, color: p.muted),
                      ),
                    const SizedBox(height: 14),
                    for (final cat in data.categories) ...[
                      Padding(
                        padding: const EdgeInsets.fromLTRB(2, 12, 2, 6),
                        child: Row(
                          children: [
                            Container(width: 4, height: 18, color: p.gold),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                cat.title,
                                style: theme.textTheme.titleLarge
                                    ?.copyWith(color: p.goldInk),
                              ),
                            ),
                            Text('${cat.members.length}', style: theme.textTheme.labelSmall?.copyWith(color: p.muted)),
                          ],
                        ),
                      ),
                      if (cat.intro != null)
                        Padding(
                          padding: const EdgeInsets.fromLTRB(2, 0, 2, 8),
                          child: Text(
                            cat.intro!,
                            style: theme.textTheme.labelSmall?.copyWith(height: 1.7, color: p.muted),
                          ),
                        ),
                      for (final m in cat.members)
                        Padding(
                          padding: const EdgeInsets.only(bottom: 8),
                          child: MaabCard(
                            onTap: () {
                              final c = data.byId(m.id);
                              if (c == null) return;
                              Navigator.of(context).push(
                                MaterialPageRoute(builder: (_) => SahabaDetailScreen(companion: c)),
                              );
                            },
                            padding: const EdgeInsets.fromLTRB(12, 11, 12, 11),
                            child: Row(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment: CrossAxisAlignment.stretch,
                                        children: [
                                          Text(
                                            m.name,
                                            style: theme.textTheme.titleMedium?.copyWith(
                                              fontFamily: 'Amiri',
                                              fontSize: 18,
                                            ),
                                          ),
                                          if (m.summary.isNotEmpty) ...[
                                            const SizedBox(height: 4),
                                            Text(
                                              m.summary,
                                              maxLines: 2,
                                              overflow: TextOverflow.ellipsis,
                                              style: theme.textTheme.labelSmall?.copyWith(height: 1.6, color: p.muted),
                                            ),
                                          ],
                                        ],
                                      ),
                                    ),
                                    const Padding(
                                      padding: EdgeInsets.only(top: 2),
                                      child: Icon(Icons.chevron_right_rounded, size: 20),
                                    ),
                                  ],
                                ),
                            ),
                        ),
                    ],
                  ],
                ),
    );
  }
}

class SahabaDetailScreen extends StatelessWidget {
  const SahabaDetailScreen({super.key, required this.companion});

  final SahabaCompanion companion;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final p = MaabTheme.paletteOf(context);
    final c = companion;
    final chips = <String>[
      if (c.kunya != null) 'كنيته: ${c.kunya}',
      if (c.laqab != null) 'لقبه: ${c.laqab}',
      ...c.titles,
    ];
    return Scaffold(
      appBar: AppBar(title: Text(c.name)),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 32),
        children: [
          Text(
            c.name,
            textAlign: TextAlign.center,
            style: theme.textTheme.titleLarge?.copyWith(fontFamily: 'Amiri', fontSize: 24, color: p.goldInk),
          ),
          if (c.fullName != null) ...[
            const SizedBox(height: 6),
            Text(
              c.fullName!,
              textAlign: TextAlign.center,
              style: theme.textTheme.labelSmall?.copyWith(height: 1.8, color: p.muted),
            ),
          ],
          if (chips.isNotEmpty) ...[
            const SizedBox(height: 10),
            Wrap(
              alignment: WrapAlignment.center,
              spacing: 6,
              runSpacing: 6,
              children: [
                for (final t in chips)
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                    decoration: BoxDecoration(
                      color: p.surfaceAlt,
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(t, style: theme.textTheme.labelSmall),
                  ),
              ],
            ),
          ],
          const SizedBox(height: 16),
          if (c.summary != null) _Block(text: c.summary!, highlight: true),
          if (c.islam != null) _Block(title: 'إسلامه', text: c.islam!),
          if (c.relationship != null) _Block(title: 'صلته بالنبي ﷺ', text: c.relationship!),
          for (final s in c.biography) _Block(title: s.heading, text: s.text),
          if (c.highlights.isNotEmpty) ...[
            const SizedBox(height: 6),
            Text(
              'مواقف وفضائل',
              style: theme.textTheme.titleMedium?.copyWith(fontFamily: 'Amiri', fontSize: 19, color: p.goldInk),
            ),
            for (final h in c.highlights)
              _Block(title: h.title, text: h.text, dense: true),
          ],
          if (c.narrationsCount != null) _Block(title: 'المرويات', text: c.narrationsCount!),
          for (final n in c.narrations) _Block(text: n.text, dense: true),
          if (c.death.hijri != null || c.death.text != null || c.death.place != null || c.death.age != null)
            _Block(
              title: 'وفاته',
              text: [
                if (c.death.hijri != null) 'السنة: ${c.death.hijri}',
                if (c.death.age != null) 'العمر: ${c.death.age}',
                if (c.death.place != null) 'المكان: ${c.death.place}',
                if (c.death.text != null) c.death.text!,
              ].join('\n'),
            ),
          const SizedBox(height: 8),
          Divider(color: theme.dividerColor),
          const SizedBox(height: 8),
          if (c.source != null) _SourceLine(source: c.source!),
          for (final s in c.additionalSources) ...[
            const SizedBox(height: 8),
            _SourceLine(source: s),
          ],
        ],
      ),
    );
  }
}

class _Block extends StatelessWidget {
  const _Block({this.title, required this.text, this.highlight = false, this.dense = false});

  final String? title;
  final String text;
  final bool highlight;
  final bool dense;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final p = MaabTheme.paletteOf(context);
    return Padding(
      padding: EdgeInsets.only(top: dense ? 8 : 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (title != null && title!.isNotEmpty) ...[
            Text(
              title!,
              style: theme.textTheme.titleMedium?.copyWith(
                fontFamily: 'Amiri',
                fontSize: 18,
                color: highlight ? p.goldInk : p.text,
              ),
            ),
            const SizedBox(height: 4),
          ],
          Text(
            text,
            textDirection: TextDirection.rtl,
            textAlign: TextAlign.justify,
            style: TextStyle(
              fontFamily: 'Amiri',
              fontSize: dense ? 17 : 19,
              height: 2,
              color: highlight ? p.muted : p.text,
            ),
          ),
        ],
      ),
    );
  }
}

class _SourceLine extends StatelessWidget {
  const _SourceLine({required this.source});

  final SahabaSource source;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final p = MaabTheme.paletteOf(context);
    final parts = [
      source.book,
      if (source.author.isNotEmpty) source.author,
      if (source.section != null && source.section!.isNotEmpty) source.section!,
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'المصدر: ${parts.join(' — ')}',
          style: theme.textTheme.labelSmall?.copyWith(height: 1.8, color: p.muted),
        ),
        if (source.url != null && source.url!.isNotEmpty)
          TextButton.icon(
            onPressed: () => openUrl(context, source.url!, fail: 'تعذّر فتح الرابط'),
            icon: const Icon(Icons.link_rounded, size: 16),
            label: const Text('صفحة المصدر'),
            style: TextButton.styleFrom(padding: EdgeInsets.zero, minimumSize: const Size(0, 34)),
          ),
      ],
    );
  }
}

class _SahabaEmpty extends StatelessWidget {
  const _SahabaEmpty();

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Text(
          'التراجم مش متاحة في النسخة الحالية.',
          textAlign: TextAlign.center,
          style: theme.textTheme.bodyMedium?.copyWith(color: theme.colorScheme.onSurfaceVariant),
        ),
      ),
    );
  }
}

