import 'dart:convert';

import 'package:flutter/services.dart' show rootBundle;

class Scholar {
  const Scholar({required this.name, required this.url, required this.excerpt});
  final String name;
  final String url;
  final List<String> excerpt;
}

class Lesson {
  const Lesson({required this.id, required this.title, required this.group, required this.author});
  final String id;
  final String title;
  final String group;
  final String author;
  String get url => 'https://www.youtube.com/watch?v=$id';
}

class MosquePhoto {
  const MosquePhoto({required this.title, required this.thumb, required this.full, required this.credit});
  final String title;
  final String thumb;
  final String full;
  final String credit;
}

/// The extra sections that come straight from the site's own data files:
/// سير العلماء (مقتطفات من سير أعلام النبلاء)، دروس الشيوخ (يوتيوب)،
/// ومعرض صور المساجد.
class ExtraRepo {
  ExtraRepo._();
  static final ExtraRepo i = ExtraRepo._();

  bool _loaded = false;

  List<Scholar> scholars = const [];
  List<Lesson> lessons = const [];
  List<MosquePhoto> mosques = const [];
  List<String> lessonAuthors = const [];

  Future<void> load() async {
    if (_loaded) return;

    scholars = ((jsonDecode(await rootBundle.loadString('assets/data/scholars.json')) as List)).map((e) {
      final m = e as Map<String, dynamic>;
      return Scholar(
        name: m['name'] as String? ?? '',
        url: m['url'] as String? ?? '',
        excerpt: (m['excerpt'] as List? ?? const []).map((x) => x.toString()).toList(),
      );
    }).toList();

    // Two lesson bundles: the sheikhs page and the Ghaleez page on the site.
    final rawLessons = <dynamic>[
      ...(jsonDecode(await rootBundle.loadString('assets/data/sheikhs.json')) as List),
      ...(jsonDecode(await rootBundle.loadString('assets/data/ghaleez.json')) as List),
    ];
    lessons = rawLessons
        .map((e) {
          final m = e as Map<String, dynamic>;
          return Lesson(
            id: m['v'] as String? ?? '',
            title: m['t'] as String? ?? '',
            group: m['g'] as String? ?? '',
            author: m['a'] as String? ?? '',
          );
        })
        .where((l) => l.id.isNotEmpty && l.title.isNotEmpty)
        .toList();
    lessonAuthors = lessons.map((l) => l.author).toSet().toList();

    mosques = ((jsonDecode(await rootBundle.loadString('assets/data/mosques.json')) as List)).map((e) {
      final m = e as Map<String, dynamic>;
      return MosquePhoto(
        title: m['t'] as String? ?? '',
        thumb: m['src'] as String? ?? '',
        full: m['full'] as String? ?? m['src'] as String? ?? '',
        credit: (m['by'] as String? ?? '').trim(),
      );
    }).where((m) => m.thumb.isNotEmpty).toList();
    _loaded = true;
  }
}
