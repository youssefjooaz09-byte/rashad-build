import 'dart:convert';
import 'package:flutter/services.dart';
import 'models.dart';
import 'quran_repo.dart';

/// Deterministic "today" picks so the same day shows the same content.
class Daily {
  Daily._();
  static final Daily i = Daily._();

  List<Map<String, dynamic>> _hadiths = const [];

  Future<void> load() async {
    if (_hadiths.isNotEmpty) return;
    final raw = await rootBundle.loadString('assets/data/daily_hadith.json');
    _hadiths = (jsonDecode(raw) as List).cast<Map<String, dynamic>>();
  }

  static int _dayIndex(int modulo) {
    final now = DateTime.now();
    final days = DateTime(now.year, now.month, now.day).millisecondsSinceEpoch ~/ Duration.millisecondsPerDay;
    return days % modulo;
  }

  /// A curated set of complete, standalone verses (surah, ayah).
  static const List<List<int>> _ayahRefs = [
    [2, 152], [2, 153], [2, 186], [2, 286], [3, 139], [3, 159], [3, 200],
    [7, 55], [7, 56], [8, 46], [13, 28], [16, 97], [17, 80], [20, 114],
    [25, 74], [29, 69], [33, 41], [33, 42], [39, 53], [40, 60], [50, 16],
    [55, 13], [57, 4], [59, 22], [65, 2], [65, 3], [66, 8], [67, 2],
    [73, 8], [87, 14], [87, 15], [93, 3], [93, 4], [94, 5], [94, 6],
    [103, 1], [103, 2], [103, 3], [110, 1], [112, 1],
  ];

  ({Surah surah, Ayah ayah}) ayahOfDay() {
    final ref = _ayahRefs[_dayIndex(_ayahRefs.length)];
    final surah = QuranRepo.i.surah(ref[0]);
    final ayah = surah.ayahs.firstWhere((a) => a.n == ref[1], orElse: () => surah.ayahs.first);
    return (surah: surah, ayah: ayah);
  }

  Map<String, dynamic>? hadithOfDay() {
    if (_hadiths.isEmpty) return null;
    return _hadiths[_dayIndex(_hadiths.length)];
  }

  /// Days until the configured Ramadan start (estimate, editable).
  static DateTime get ramadanStart => DateTime(2027, 2, 8);
  int get daysToRamadan {
    final now = DateTime.now();
    final diff = DateTime(ramadanStart.year, ramadanStart.month, ramadanStart.day)
        .difference(DateTime(now.year, now.month, now.day))
        .inDays;
    return diff < 0 ? 0 : diff;
  }
}
