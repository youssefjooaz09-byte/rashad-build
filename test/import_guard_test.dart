// حارس الاستيراد والقيم التالفة: الملف الغلط بيترفض، والقيمة الغلط بتتحصر.
//
// السبب: فحص __app بيمنع ملف تطبيق تاني، لكنه مش بيمنع ملف رشاد فيه
// quranScale: 999 أو mushafPage: 99999 — وده اللي بيقدر يفجّر الواجهة.
import 'package:basair/core/app_state.dart';
import 'package:basair/data/prayer_times.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() => SharedPreferences.setMockInitialValues({}));

  test('ملف مش نسخة رشاد بيترفض', () async {
    final state = await AppState.load();
    expect(
      () => state.importData({'__app': 'other', 'quranScale': 1.2}),
      throwsA(isA<FormatException>()),
    );
  });

  test('quranScale مستورد ٩٩٩ بيتحصر في ١.٦', () async {
    final state = await AppState.load();
    await state.importData({'__app': 'basair', 'quranScale': 999});
    expect(state.quranScale, 1.6);
  });

  test('mushafPage مستورد ٩٩٩٩٩ بيتحصر في ٦٠٤', () async {
    final state = await AppState.load();
    await state.importData({'__app': 'basair', 'mushafPage': 99999});
    expect(state.lastMushafPage, 604);
  });

  test('قيمة تالفة متخزّنة من نسخة قديمة بتتحصر وقت القراءة', () async {
    SharedPreferences.setMockInitialValues({
      'quranScale': 999.0,
      'mushafPage': 99999,
      'bmPage': 99999,
      'bmSurah': 0,
    });
    final state = await AppState.load();
    expect(state.quranScale, 1.6);
    expect(state.lastMushafPage, 604);
    expect(state.bookmarkPage, 604);
    // علامة بلا سورة مش علامة صالحة
    expect(state.hasBookmark, isFalse);
  });

  test('آخر موضع وعلامة بسورة/آية برّه المدى بتتحصر', () async {
    SharedPreferences.setMockInitialValues({
      'lastSurah': 500,
      'lastAyah': 9999,
      'bmSurah': 999,
      'bmAyah': -5,
      'wakeMin': 9999,
      'startTab': 99,
      'pre_fajr': 999,
    });
    final state = await AppState.load();
    expect(state.lastSurah, 114);
    expect(state.lastAyah, 286);
    expect(state.bookmarkSurah, 114);
    expect(state.bookmarkAyah, 0);
    expect(state.wakeMinutes, 180);
    expect(state.startTab, 4);
    expect(state.preMinutes('fajr'), 120);
  });

  // السقف بقى ١.٦ في التلات أماكن (getter، setter، ranges) — قبل كده كان
  // ١.٧ هنا و١.٦ في ranges، والاختبار ده كان بيأكّد التناقض نفسه.
  test('سقف adhkarScale واحد في الاستيراد وفي الـsetter (١.٦)', () async {
    final state = await AppState.load();
    await state.setAdhkarScale(9);
    expect(state.adhkarScale, 1.6);
    await state.importData({'__app': 'basair', 'adhkarScale': 9});
    expect(state.adhkarScale, 1.6);
  });

  test('adhkarScale كـ int في النسخة الاحتياطية ما بيرميش', () async {
    final state = await AppState.load();
    await state.importData({'__app': 'basair', 'adhkarScale': 1});
    expect(state.adhkarScale, 1.0);
  });

  test('cityIndex برّه القايمة بيتحصر على آخر مدينة حقيقية', () async {
    final state = await AppState.load();
    await state.importData({'__app': 'basair', 'cityIndex': 900});
    expect(state.cityIndex, kCities.length - 1);
    expect(state.city, kCities.last);
  });

  test('قيمة سالبة تحت الحد بتتحصر من تحت', () async {
    final state = await AppState.load();
    await state.importData({'__app': 'basair', 'quranScale': 0.1});
    expect(state.quranScale, 0.8);
  });
}
