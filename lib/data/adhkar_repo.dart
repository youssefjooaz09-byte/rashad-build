import 'dart:convert';
import 'package:flutter/services.dart';

class DhikrItem {
  const DhikrItem({required this.text, required this.count});
  final String text;
  final int count;
}

class DhikrCategory {
  const DhikrCategory({required this.id, required this.title, required this.items});
  final int id;
  final String title;
  final List<DhikrItem> items;
}

class DuaRef {
  const DuaRef({required this.surah, required this.from, required this.to, required this.label});
  final int surah;
  final int from;
  final int to;
  final String label;
}

class AdhkarRepo {
  AdhkarRepo._();
  static final AdhkarRepo i = AdhkarRepo._();

  List<DhikrCategory> categories = const [];
  List<DuaRef> quranicDuas = const [];
  List<String> azkarNames = const [];
  List<String> tawba = const [];
  List<String> karb = const [];
  bool _loaded = false;

  Future<void> load() async {
    if (_loaded) return;
    final raw = await rootBundle.loadString('assets/data/adhkar.json');
    categories = (jsonDecode(raw) as List).map((e) {
      final m = e as Map<String, dynamic>;
      return DhikrCategory(
        id: m['id'] as int,
        title: m['cat'] as String,
        items: (m['items'] as List)
            .map((i) => DhikrItem(
                  text: (i as Map<String, dynamic>)['t'] as String,
                  count: (i['c'] as num?)?.toInt() ?? 1,
                ))
            .toList(),
      );
    }).toList();

    final d = jsonDecode(await rootBundle.loadString('assets/data/duas.json')) as Map<String, dynamic>;
    quranicDuas = (d['quranic'] as List).map((e) {
      final a = e as List;
      return DuaRef(
        surah: (a[0] as num).toInt(),
        from: (a[1] as num).toInt(),
        to: (a[2] as num).toInt(),
        label: (a[3] as String?) ?? '',
      );
    }).toList();
    azkarNames = (d['azkarNames'] as List).cast<String>();
    tawba = (d['tawba'] as List).cast<String>();
    karb = (d['karb'] as List).cast<String>();
    _loaded = true;
  }

  /// Categories that are duas (not part of the adhkar set).
  List<DhikrCategory> get duaCategories =>
      categories.where((c) => !azkarNames.contains(c.title)).toList();

  List<DhikrCategory> byNames(List<String> names) =>
      categories.where((c) => names.contains(c.title)).toList();

  List<DhikrCategory> search(String q) {
    if (q.trim().isEmpty) return categories;
    final n = q.trim();
    return categories
        .where((c) => c.title.contains(n) || c.items.any((i) => i.text.contains(n)))
        .toList();
  }
}
