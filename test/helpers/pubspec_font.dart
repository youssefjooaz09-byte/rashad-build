// قراءة عائلة خطّ المصحف من pubspec.yaml — نسخة واحدة للحرّاس كلهم.
//
// قبل كده كانت الدالة منسوخة في mushaf_text_guard_test وmushaf_mark_glyph_test،
// فأي تغيير في شكل الـpubspec كان ممكن يخلّي الاتنين يتفقوا أو يفترقوا بالغلط.
import 'dart:io';

import 'package:basair/theme/maab_theme.dart';
import 'package:flutter_test/flutter_test.dart';

/// عائلة المصحف والملف اللي pubspec بيقول عليهم.
({String family, String asset}) mushafFontFromPubspec() {
  final lines = File('pubspec.yaml').readAsLinesSync();
  String? asset;
  var inFamily = false;
  for (final raw in lines) {
    final line = raw.trimRight();
    if (line.trimLeft().startsWith('- family:')) {
      inFamily = line.split(':').last.trim() == MaabFonts.mushaf;
      continue;
    }
    if (inFamily && line.trimLeft().startsWith('- asset:')) {
      asset = line.split(':').last.trim();
      break;
    }
  }
  expect(asset, isNotNull, reason: 'عائلة ${MaabFonts.mushaf} مش في pubspec');
  return (family: MaabFonts.mushaf, asset: asset!);
}
