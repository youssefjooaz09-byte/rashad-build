import 'dart:convert';
import 'dart:math';
import 'dart:typed_data';

import '../core/xz.dart';

import 'package:flutter/services.dart' show rootBundle;

/// One fatwa: the question, the answer exactly as the source published it
/// (trimmed only at a sentence boundary), and where it came from.
class Fatwa {
  const Fatwa({
    required this.q,
    required this.a,
    required this.t,
    required this.c,
    required this.s,
    required this.u,
  });

  final String q;
  final String a;
  final String t;
  final String c;
  final String s;
  final String u;

  factory Fatwa.fromJson(Map<String, dynamic> m) => Fatwa(
        q: (m['q'] ?? '') as String,
        a: (m['a'] ?? '') as String,
        t: (m['t'] ?? '') as String,
        c: (m['c'] ?? '') as String,
        s: (m['s'] ?? '') as String,
        u: (m['u'] ?? '') as String,
      );

  String get heading => t.isNotEmpty ? t : q;
}

/// The bundled fatwa bank. Every answer is published text from an established
/// source (islamqa.info, dar-alifta.org); nothing here is written by the app.
class FatwaRepo {
  FatwaRepo._();
  static final FatwaRepo i = FatwaRepo._();

  List<Fatwa> _all = const [];
  List<String> _cats = const [];
  final Map<String, List<int>> _byCat = {};

  bool get ready => _all.isNotEmpty;
  int get count => _all.length;
  List<String> get categories => _cats;

  Future<void> load() async {
    if (_all.isNotEmpty) return;
    final data = await rootBundle.load('assets/data/fatwa.json.xz');
    final bytes = Uint8List.view(data.buffer, data.offsetInBytes, data.lengthInBytes);
    final raw = jsonDecode(utf8.decode(unxz(bytes))) as List;
    _all = raw.map((e) => Fatwa.fromJson(e as Map<String, dynamic>)).toList();
    final cats = <String>{};
    for (var i = 0; i < _all.length; i++) {
      final c = _all[i].c;
      if (c.isEmpty) continue;
      cats.add(c);
      (_byCat[c] ??= <int>[]).add(i);
    }
    _cats = cats.toList()..sort();
  }

  /// Indices for a category (empty means everything).
  List<int> pool(String category) {
    if (category.isEmpty) return List<int>.generate(_all.length, (i) => i);
    return _byCat[category] ?? const [];
  }

  List<int> search(String query) {
    final q = query.trim();
    if (q.isEmpty) return const [];
    final needle = q.toLowerCase();
    return [
      for (var i = 0; i < _all.length; i++)
        if (_all[i].heading.toLowerCase().contains(needle) || _all[i].q.toLowerCase().contains(needle)) i,
    ];
  }

  Fatwa at(int i) => _all[i];

  /// Every fatwa filed under [category], newest-first as the source ordered them.
  List<Fatwa> byCategory(String category) {
    final ids = _byCat[category];
    if (ids == null) return const [];
    return [for (final i in ids) _all[i]];
  }

  int countIn(String category) => _byCat[category]?.length ?? 0;

  /// Categories whose names contain [needle], in bank order.
  List<String> categoriesMatching(List<String> needles) => [
        for (final c in _cats)
          if (needles.any(c.contains)) c,
      ];

  /// A fresh shuffled order over [indices], so a feed never walks a fixed list.
  List<int> shuffled(List<int> indices, Random rnd) {
    final copy = List<int>.of(indices);
    copy.shuffle(rnd);
    return copy;
  }
}
