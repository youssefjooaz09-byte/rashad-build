// حفظ الاستئناف: الصفحة والسورة والآية بتتكتب في دالة واحدة.
//
// السبب: قبل كده كان saveMushafPage(page) بيتنادى لوحده وبعده saveLastRead،
// فلو التطبيق اتقفل في النص تفضل صفحة جديدة باسم سورة قديمة.
import 'package:basair/core/app_state.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() => SharedPreferences.setMockInitialValues(<String, Object>{}));

  test('saveResume بيكتب التلات مفاتيح مع بعض', () async {
    final state = await AppState.load();
    await state.saveResume(page: 4, surah: 2, ayah: 17, surahName: 'البقرة');
    expect(state.lastMushafPage, 4);
    expect(state.lastSurah, 2);
    expect(state.lastAyah, 17);
    expect(state.lastReadName, 'البقرة');
    expect(state.hasLastRead, isTrue);
  });

  test('saveResume من غير اسم بيسيب الاسم القديم زي ما هو', () async {
    final state = await AppState.load();
    await state.saveResume(page: 4, surah: 2, ayah: 17, surahName: 'البقرة');
    await state.saveResume(page: 5, surah: 2, ayah: 26);
    expect(state.lastMushafPage, 5);
    expect(state.lastAyah, 26);
    expect(state.lastReadName, 'البقرة');
  });

  test('saveResume بيسجّل اليوم في readDays', () async {
    final state = await AppState.load();
    final before = state.readDays.length;
    await state.saveResume(page: 1, surah: 1, ayah: 1, surahName: 'الفاتحة');
    expect(state.readDays.length, greaterThanOrEqualTo(before));
    expect(state.readDays, isNotEmpty);
  });
}
