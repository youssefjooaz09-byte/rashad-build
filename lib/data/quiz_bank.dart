import 'dart:convert';
import 'dart:isolate';

import 'package:flutter/services.dart' show rootBundle;

import '../core/xz.dart';
import 'content.dart';

/// بنك أسئلة المسابقات الكبير (مولَّد من بيانات التطبيق المحققة).
///
/// بيتحمّل مرة واحدة عند أول فتح لشاشة المسابقات، ومش بيدخل في وقت الإقلاع:
/// الملف مضغوط XZ وبيتفكّ في Isolate منفصل.
class QuizBank {
  QuizBank._();
  static final QuizBank i = QuizBank._();

  List<QuizQ> _all = const [];
  bool _loading = false;
  bool _tried = false;

  List<QuizQ> get all => _all;
  bool get ready => _all.isNotEmpty;

  /// خلص محاولة التحميل (نجحت أو فشلت) — الشاشة بتستنى ده قبل ما تبني القايمة.
  bool get tried => _tried;

  Future<void> load() async {
    if (_loading || _tried) return;
    _loading = true;
    _tried = true;
    try {
      final bytes = (await rootBundle.load('assets/data/quiz_bank.json.xz'))
          .buffer
          .asUint8List();
      final list = await Isolate.run(
        () => jsonDecode(utf8.decode(unxz(bytes))) as List,
      );
      _all = [
        for (final e in list)
          if (e is Map)
            QuizQ(
              id: (e['id'] ?? '').toString(),
              cat: (e['cat'] ?? '').toString(),
              q: (e['q'] ?? '').toString(),
              a: (e['a'] ?? '').toString(),
              wrong: [
                for (final d in (e['d'] as List? ?? const [])) d.toString(),
              ],
              explain: (e['e'] ?? '').toString(),
            ),
      ];
    } catch (_) {
      _all = const [];
    } finally {
      _loading = false;
    }
  }
}
