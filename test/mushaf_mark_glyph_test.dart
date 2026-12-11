// حارس شكل العلامات: كل صنف علامة (صلى، قلى، ج، م، U+06DF، U+06ED، وردة رقم
// الآية) بيتصوّر في صفّ واحد ويقارن بلقطة مرجعية. أي خطّ يرسم علامة منهم بشكل
// تاني (زي ما KFGQPC بيرسم U+06DF وU+06ED قرص أسود) الاختبار يفشل.
//
// لو الخطّ اتغيّر عن قصد: شغّل `flutter test test/mushaf_mark_glyph_test.dart
// --update-goldens` واتأكد بعينك من اللقطة الجديدة قبل ما تعتمدها.

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:basair/theme/maab_theme.dart';

import 'helpers/pubspec_font.dart';


/// كل أصناف العلامات اللي في نصّ المصحف (نفس الستاشر في حارس النصّ)، كل واحدة
/// على حرف «ب» عشان الشكل نفسه هو اللي بيتصوّر، مش سياق الكلمة.
const _markRows = <(String, String)>[
  ('U+06D6 صلى', 'ب\u06D6'),
  ('U+06D7 قلى', 'ب\u06D7'),
  ('U+06D8', 'ب\u06D8'),
  ('U+06D9', 'ب\u06D9'),
  ('U+06DA ج', 'ب\u06DA'),
  ('U+06DB', 'ب\u06DB'),
  ('U+06DC', 'ب\u06DC'),
  ('U+06DE حزب', 'ب\u06DE'),
  ('U+06DF صفر', 'ب\u06DF'),
  ('U+06E0', 'ب\u06E0'),
  ('U+06E2', 'ب\u06E2'),
  ('U+06E3', 'ب\u06E3'),
  ('U+06E5 واو', 'ب\u06E5'),
  ('U+06E6 ياء', 'ب\u06E6'),
  ('U+06E9 سجدة', '\u06E9'),
  ('U+06ED ميم', 'ب\u06ED'),
  ('وردة U+06DD', '\u06DD٧'),
];

void main() {
  testWidgets('شكل علامات المصحف ما اتغيّرش', (tester) async {
    TestWidgetsFlutterBinding.ensureInitialized();
    final font = mushafFontFromPubspec();
    await (FontLoader(font.family)..addFont(rootBundle.load(font.asset))).load();
    await (FontLoader('PlexArabic')
          ..addFont(rootBundle.load('assets/fonts/IBMPlexSansArabic-Regular.ttf')))
        .load();
    tester.view.physicalSize = const Size(600, 1500);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      MaterialApp(
        debugShowCheckedModeBanner: false,
        home: Directionality(
          textDirection: TextDirection.rtl,
          child: ColoredBox(
            color: const Color(0xFFFFFFFF),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (final (label, text) in _markRows)
                  Container(
                    height: 84,
                    alignment: Alignment.center,
                    padding: const EdgeInsets.symmetric(horizontal: 8),
                    decoration: const BoxDecoration(
                      border: Border(bottom: BorderSide(color: Color(0xFFDDDDDD))),
                    ),
                    child: Row(
                      children: [
                        SizedBox(
                          width: 130,
                          child: Text(
                            label,
                            style: const TextStyle(
                                fontFamily: 'PlexArabic', fontSize: 11),
                          ),
                        ),
                        Expanded(
                          child: Text(
                            text,
                            textDirection: TextDirection.rtl,
                            style: TextStyle(
                              fontFamily: MaabFonts.mushaf,
                              // نفس ارتفاع السطر اللي صفحة المصحف بترسمه.
                              fontSize: 44,
                              height: 1.0,
                              color: const Color(0xFF000000),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
    await tester.pump();
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('goldens/mushaf_marks.png'),
    );
  });
}
