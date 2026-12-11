// اختبار هندسي: اسم كل اسم من أسماء الله الحسنى لازم يقع جوّه النجمة
// الثمانية، مش على خطوطها. بنقيس النصّ بمقاييس الخط الحقيقية (Amiri) على
// أضيق وأعرض عرض شاشة، ونتأكد إن أركان النصّ جوّه مسار النجمة نفسه.
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:basair/data/content.dart';
import 'package:basair/theme/maab_widgets.dart';

void main() {
  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    final amiri = FontLoader('Amiri')
      ..addFont(rootBundle.load('assets/fonts/Amiri-Regular.ttf'));
    await amiri.load();
    await ContentRepo.i.load();
  });

  const style = TextStyle(
    fontFamily: 'Amiri',
    fontSize: 16,
    height: 1.3,
    color: Color(0xFF101F33),
  );

  for (final width in <double>[320, 390, 430]) {
    testWidgets('كل الأسماء جوّه النجمة على عرض ${width.toInt()}', (t) async {
      // نفس شبكة الشاشة: حافة ١٨ من الجهتين وفجوة ١٢ بين الأعمدة
      final cell = (width - 18 * 2 - 12 * 2) / 3;
      final path = MaabStar.path(Size(cell, cell));
      final box = cell * MaabStar.innerRatio;
      final problems = <String>[];

      for (final name in ContentRepo.i.names) {
        final tp = TextPainter(
          text: TextSpan(text: name, style: style),
          textDirection: TextDirection.rtl,
          maxLines: 2,
        )..layout(maxWidth: box);
        final scale = math.min(
          1.0,
          math.min(box / tp.width, box / tp.height),
        );
        final w = tp.width * scale;
        final h = tp.height * scale;
        final rect = Rect.fromCenter(
          center: Offset(cell / 2, cell / 2),
          width: w,
          height: h,
        );
        for (final o in <Offset>[
          rect.topLeft,
          rect.topRight,
          rect.bottomLeft,
          rect.bottomRight,
          Offset(rect.center.dx, rect.top),
          Offset(rect.center.dx, rect.bottom),
          Offset(rect.left, rect.center.dy),
          Offset(rect.right, rect.center.dy),
        ]) {
          if (!path.contains(o)) {
            problems.add('«$name» خارج النجمة عند $o (خط ${(16 * scale).toStringAsFixed(1)}px)');
            break;
          }
        }
        if (16 * scale < 11) {
          problems.add('«$name» خطّه صغير: ${(16 * scale).toStringAsFixed(1)}px');
        }
      }

      expect(problems, isEmpty, reason: problems.join('\n'));
    });
  }
}
