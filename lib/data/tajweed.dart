import 'dart:convert';

import 'package:flutter/services.dart' show rootBundle;

/// قسم «أحكام التجويد»: بيانات جاهزة ومُراجعة (٦ أبواب، ٢٦ حكمًا، ٥٤ مثالًا)
/// ومحتواها لا يُعاد كتابته من الكود. الملف: assets/data/tajweed.json.
class Tajweed {
  Tajweed._();
  static final Tajweed i = Tajweed._();

  bool loaded = false;
  String title = '';
  String subtitle = '';
  String intro = '';
  String riwayah = '';
  String tanbih = '';
  List<TajweedRef> references = const [];
  List<TajweedTerm> glossary = const [];
  List<TajweedChapter> chapters = const [];

  Future<void> load() async {
    if (loaded) return;
    final m = jsonDecode(await rootBundle.loadString('assets/data/tajweed.json'))
        as Map<String, dynamic>;
    final s = m['section'] as Map<String, dynamic>;
    title = s['title_ar'] as String? ?? '';
    subtitle = s['subtitle_ar'] as String? ?? '';
    intro = s['intro_ar'] as String? ?? '';
    riwayah = s['riwayah_ar'] as String? ?? '';
    tanbih = s['tanbih_ar'] as String? ?? '';
    references = [
      for (final r in m['references'] as List)
        TajweedRef.fromMap(r as Map<String, dynamic>)
    ];
    glossary = [
      for (final g in m['glossary'] as List)
        TajweedTerm.fromMap(g as Map<String, dynamic>)
    ];
    chapters = [
      for (final c in m['chapters'] as List)
        TajweedChapter.fromMap(c as Map<String, dynamic>)
    ];
    loaded = true;
  }

  TajweedRef? ref(String id) {
    for (final r in references) {
      if (r.id == id) return r;
    }
    return null;
  }

  int get ruleCount => chapters.fold(0, (n, c) => n + c.rules.length);
  int get exampleCount =>
      chapters.fold(0, (n, c) => n + c.rules.fold(0, (m, r) => m + r.examples.length));
}

class TajweedRef {
  const TajweedRef({required this.id, required this.title, required this.author, required this.kind, required this.note});
  final String id, title, author, kind, note;
  factory TajweedRef.fromMap(Map<String, dynamic> m) => TajweedRef(
        id: m['id'] as String? ?? '',
        title: m['title_ar'] as String? ?? '',
        author: m['author_ar'] as String? ?? '',
        kind: m['kind_ar'] as String? ?? '',
        note: m['note_ar'] as String? ?? '',
      );
}

class TajweedTerm {
  const TajweedTerm({required this.term, required this.definition});
  final String term, definition;
  factory TajweedTerm.fromMap(Map<String, dynamic> m) => TajweedTerm(
        term: m['term_ar'] as String? ?? '',
        definition: m['definition_ar'] as String? ?? '',
      );
}

class TajweedChapter {
  const TajweedChapter({
    required this.id,
    required this.title,
    required this.summary,
    required this.sources,
    required this.matn,
    required this.rules,
  });
  final String id, title, summary;
  final List<TajweedSource> sources;
  final List<TajweedMatn> matn;
  final List<TajweedRule> rules;

  factory TajweedChapter.fromMap(Map<String, dynamic> m) => TajweedChapter(
        id: m['id'] as String? ?? '',
        title: m['title_ar'] as String? ?? '',
        summary: m['summary_ar'] as String? ?? '',
        sources: [
          for (final s in (m['primary_sources'] as List? ?? const []))
            TajweedSource.fromMap(s as Map<String, dynamic>)
        ],
        matn: [
          for (final s in (m['matn_lines'] as List? ?? const []))
            TajweedMatn.fromMap(s as Map<String, dynamic>)
        ],
        rules: [
          for (final r in (m['rules'] as List? ?? const []))
            TajweedRule.fromMap(r as Map<String, dynamic>)
        ],
      );
}

class TajweedSource {
  const TajweedSource({required this.referenceId, required this.locator});
  final String referenceId, locator;
  factory TajweedSource.fromMap(Map<String, dynamic> m) => TajweedSource(
        referenceId: m['reference_id'] as String? ?? '',
        locator: m['locator_ar'] as String? ?? '',
      );
}

class TajweedMatn {
  const TajweedMatn({required this.text, required this.referenceId, required this.locator});
  final String text, referenceId, locator;
  factory TajweedMatn.fromMap(Map<String, dynamic> m) => TajweedMatn(
        text: m['text_ar'] as String? ?? '',
        referenceId: m['reference_id'] as String? ?? '',
        locator: m['locator_ar'] as String? ?? '',
      );
}

class TajweedRule {
  const TajweedRule({
    required this.id,
    required this.title,
    required this.definition,
    required this.letters,
    required this.condition,
    required this.examples,
  });
  final String id, title, definition, condition;
  final List<String> letters;
  final List<TajweedExample> examples;

  factory TajweedRule.fromMap(Map<String, dynamic> m) => TajweedRule(
        id: m['id'] as String? ?? '',
        title: m['title_ar'] as String? ?? '',
        definition: m['definition_ar'] as String? ?? '',
        condition: m['condition_ar'] as String? ?? '',
        letters: [for (final l in (m['letters_ar'] as List? ?? const [])) l as String],
        examples: [
          for (final e in (m['examples'] as List? ?? const []))
            TajweedExample.fromMap(e as Map<String, dynamic>)
        ],
      );
}

class TajweedExample {
  const TajweedExample({
    required this.phrase,
    required this.surahNumber,
    required this.surahName,
    required this.ayah,
    required this.note,
    required this.ayahText,
    required this.reference,
  });
  final String phrase, surahName, note, ayahText, reference;
  final int surahNumber, ayah;

  factory TajweedExample.fromMap(Map<String, dynamic> m) => TajweedExample(
        phrase: m['phrase_ar'] as String? ?? '',
        surahNumber: (m['surah_number'] as num?)?.toInt() ?? 0,
        surahName: m['surah_ar'] as String? ?? '',
        ayah: (m['ayah'] as num?)?.toInt() ?? 0,
        note: m['note_ar'] as String? ?? '',
        ayahText: m['ayah_text_ar'] as String? ?? '',
        reference: m['reference_ar'] as String? ?? '',
      );
}
