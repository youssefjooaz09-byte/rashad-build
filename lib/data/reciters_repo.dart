import 'dart:convert';
import 'package:flutter/services.dart';
import 'models.dart';

class RecitersRepo {
  RecitersRepo._();
  static final RecitersRepo i = RecitersRepo._();

  List<Reciter> list = const [];
  /// key -> {p: asset path, by: photographer, lic: licence, src: source page}
  Map<String, Map<String, String>> photos = const {};

  Future<void> load() async {
    if (list.isNotEmpty) return;
    final raw = await rootBundle.loadString('assets/data/reciters.json');
    list = (jsonDecode(raw) as List).map((e) => Reciter.fromJson(e as Map<String, dynamic>)).toList();
    final ph = await rootBundle.loadString('assets/data/photos.json');
    photos = (jsonDecode(ph) as Map<String, dynamic>).map(
      (k, v) => MapEntry(
        k,
        (v as Map<String, dynamic>).map((a, b) => MapEntry(a, b.toString())),
      ),
    );
  }

  Reciter byKey(String key) {
    final hit = byKeyOrNull(key);
    if (hit != null) return hit;
    if (list.isEmpty) {
      return const Reciter(key: '', name: '', riwaya: '', server: '', available: [], source: '');
    }
    return list.first;
  }

  /// null لو المفتاح المحفوظ مش موجود في القائمة (شيخ اتشال أو اتغيّر اسمه).
  Reciter? byKeyOrNull(String key) {
    for (final r in list) {
      if (r.key == key) return r;
    }
    return null;
  }

  bool hasKey(String key) => byKeyOrNull(key) != null;
}
