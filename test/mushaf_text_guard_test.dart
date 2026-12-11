// حارس النصّ: كل سطر في صفحة المصحف المرفقة لازم يترسم بنفس حروفه وعلاماته،
// وبالترتيب الصح على مستوى الصفحة كلها (مش كل سطر لوحده). أرقام الآيات بتترسم
// ﴿U+06DD + الرقم﴾، وعلامات الضبط (وقف، سجدة، حزب) بتتعدّ في المصدر والمصوغ
// ولازم تتساوى.
//
// الخطّ بيتقرا من نفس اللي pubspec بيقول عليه، مش من مسار مكتوب بالإيد: لو
// حد غيّر عائلة `MaabFonts.mushaf` لملف تاني الاختبار يفشل أو يقرا الملف الصح.

import 'package:basair/core/app_state.dart';
import 'package:basair/core/format.dart';
import 'package:basair/data/quran_repo.dart';
import 'package:basair/features/quran/mushaf_page.dart';
import 'package:basair/theme/maab_theme.dart';

import 'helpers/pubspec_font.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

String _flat(String s) => s.replaceAll(RegExp(r'\s+'), '');

/// كل النصّ اللي اترسم جوه الصفحة، بترتيب الشجرة.
String _drawnText(WidgetTester tester) {
  final buf = StringBuffer();
  for (final el in find.byType(Text).evaluate()) {
    final w = el.widget as Text;
    buf.write(w.data ?? w.textSpan?.toPlainText() ?? '');
  }
  return _flat(buf.toString());
}


/// علامات الضبط اللي مش حروف: وقف، سجدة، حزب، أرباع، سجد.
const _marks = <String>[
  '\u06D6', '\u06D7', '\u06D8', '\u06D9', '\u06DA', '\u06DB',
  '\u06DC', '\u06DE', '\u06DF', '\u06E0', '\u06E2', '\u06E3',
  '\u06E5', '\u06E6', '\u06E9', '\u06ED',
];

int _markCount(String s) =>
    _marks.fold<int>(0, (a, m) => a + m.allMatches(s).length);

void main() {
  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    SharedPreferences.setMockInitialValues(<String, Object>{});
    await MushafData.i.load();
    await QuranRepo.i.load();
    // الخطّ بيتحمّل مرة واحدة هنا؛ تحميله جوه الاختبار بيسيب أنيميشن شغّال.
    final font = mushafFontFromPubspec();
    await (FontLoader(font.family)..addFont(rootBundle.load(font.asset))).load();
  });

  // صفحات مختارة بالحساب من البيانات: عادية، وفيها سجدة، وفيها علامة حزب،
  // وفيها ترويسة سورة في وسط الصفحة.
  // صفحة ٥ مضافة عن قصد: هي اللي فيها علامة الحزب (۞) اللي بيتأكد منها
  // الاختبار التاني، فمن غيرها كان بيتأكد من البيانات مش من الرسم.
  const pages = <int>[1, 2, 3, 5, 50, 176, 221, 300, 604];

  // لو رقم اتشال من القايمة، الاختبار بيفضل أخضر وهو بيتأكد من البيانات مش
  // من الرسم. الحارس ده بيمنع الصمت ده.
  test('الصفحات الحرجة (٥ حزب، ١٧٦ سجدة، ٢٢١ ترويسة) لسه في القايمة', () {
    expect(pages, contains(5),
        reason: 'صفحة الحزب (٥) لازم تفضل في قايمة الصفحات المختبرة، '
            'وإلا اختبار الحزب بيتأكد من البيانات مش من الرسم');
    expect(pages, contains(176), reason: 'صفحة السجدة (١٧٦) لازم تفضل في القايمة');
    expect(pages, contains(221),
        reason: 'صفحة الترويسة جوّه الصفحة (٢٢١) لازم تفضل في القايمة');
  });

  for (final page in pages) {
    testWidgets('صفحة $page: النصّ كامل وبالترتيب', (tester) async {
      tester.view.physicalSize = const Size(1170, 2532);
      tester.view.devicePixelRatio = 3.0;
      addTearDown(tester.view.reset);
      final state = await AppState.load();
      await tester.pumpWidget(AppScope(
        state: state,
        child: MaterialApp(
          theme: MaabTheme.light(),
          home: Scaffold(
            body: SizedBox(
              width: 390,
              height: 700,
              child: MushafPage(page: page),
            ),
          ),
        ),
      ));
      await tester.pump();
      final drawn = _drawnText(tester);

      var cursor = 0; // آخر مكان وصلناه في النصّ المرسوم
      var srcMarks = 0;
      var srcChars = 0;
      final lines = MushafData.i.pages[page - 1];
      for (var i = 0; i < lines.length; i++) {
        final buf = StringBuffer();
        for (final t in lines[i]) {
          if (t is Map) continue; // عنوان سورة، ليه رسمة خاصة
          if (t is int) {
            buf.write('\u06DD${ar(t)}');
          } else {
            buf.write(_flat(t as String));
          }
        }
        final expected = buf.toString();
        if (expected.isEmpty) continue;
        srcMarks += _markCount(expected);
        srcChars += expected.length;
        final at = drawn.indexOf(expected, cursor);
        expect(at, greaterThanOrEqualTo(cursor),
            reason: 'صفحة $page سطر ${i + 1}: السطر مش مرسوم بنفس حروفه أو '
                'جاي بعد سطر متأخّر\nالمتوقع: $expected');
        cursor = at + expected.length;
      }

      if (page != 1) {
        expect(srcMarks, greaterThan(0),
            reason: 'صفحة $page: المصدر مفيهوش علامات ضبط، الاختبار مش بيختبر حاجة');
      }
      expect(_markCount(drawn), equals(srcMarks),
          reason: 'صفحة $page: علامات الضبط مش مطابقة، المصدر $srcMarks');
      expect(drawn.length, greaterThanOrEqualTo(srcChars),
          reason: 'صفحة $page: مرسوم ${drawn.length} حرف مقابل $srcChars في المصدر');
    });
  }

  // وضع القارئ الحقيقي: continuous + fill (مش الافتراضي). نفس النصّ ونفس
  // الترتيب ونفس عدد العلامات، وإلا الحارس بيحمي وضعًا مش اللي المستخدم شايفه.
  for (final page in <int>[1, 3, 176]) {
    testWidgets('صفحة $page في وضع القارئ (continuous + fill)', (tester) async {
      tester.view.physicalSize = const Size(1170, 2532);
      tester.view.devicePixelRatio = 3.0;
      addTearDown(tester.view.reset);
      final state = await AppState.load();
      await tester.pumpWidget(AppScope(
        state: state,
        child: MaterialApp(
          theme: MaabTheme.light(),
          home: Scaffold(
            body: SizedBox(
              width: 390,
              height: 844,
              child: MushafPage(page: page, continuous: true, fill: true),
            ),
          ),
        ),
      ));
      await tester.pump();
      final drawn = _drawnText(tester);

      var cursor = 0;
      var srcMarks = 0;
      final lines = MushafData.i.pages[page - 1];
      for (var i = 0; i < lines.length; i++) {
        final buf = StringBuffer();
        for (final t in lines[i]) {
          if (t is Map) continue;
          if (t is int) {
            buf.write('\u06DD${ar(t)}');
          } else {
            buf.write(_flat(t as String));
          }
        }
        final expected = buf.toString();
        if (expected.isEmpty) continue;
        srcMarks += _markCount(expected);
        final at = drawn.indexOf(expected, cursor);
        expect(at, greaterThanOrEqualTo(cursor),
            reason: 'continuous/fill صفحة $page سطر ${i + 1}: النصّ مش مطابق\n'
                'المتوقع: $expected');
        cursor = at + expected.length;
      }
      expect(_markCount(drawn), equals(srcMarks),
          reason: 'continuous/fill صفحة $page: العلامات مش مطابقة');
    });
  }

  testWidgets('كل صنف علامة موجود في الصفحات المختبرة', (tester) async {
    // ضمان إن اختيار الصفحات فوق فعلًا بيغطّي الحالات: سجدة، حزب، ترويسة جوّه.
    bool has(int page, String ch) => MushafData.i.pages[page - 1]
        .expand((l) => l)
        .whereType<String>()
        .any((t) => t.contains(ch));
    bool headerInside(int page) {
      final lines = MushafData.i.pages[page - 1];
      for (var i = 1; i < lines.length; i++) {
        if (lines[i].any((t) => t is Map && t.containsKey('h'))) return true;
      }
      return false;
    }

    expect(has(176, '\u06E9'), isTrue, reason: 'صفحة السجدة (١٧٦) مفيهاش ۩');
    expect(has(5, '\u06DE'), isTrue, reason: 'علامة الحزب مش في صفحة ٥');
    expect(headerInside(221), isTrue,
        reason: 'صفحة ٢٢١ مفيهاش ترويسة سورة جوّه الصفحة');
  });
}
