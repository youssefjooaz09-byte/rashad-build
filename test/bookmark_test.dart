// علامة القراءة: آخر موضع تلقائي + علامة يدوية منفصلة، والكروت ما تظهرش
// قبل أول قراءة، وبتفضل بعد إعادة التشغيل (التخزين المحلي).
import 'package:basair/core/app_state.dart';
import 'package:basair/data/quran_repo.dart';
import 'package:basair/features/quran/mushaf_page.dart';
import 'package:basair/features/quran/quran_screen.dart';
import 'package:basair/theme/maab_theme.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

Future<AppState> _state() async {
  SharedPreferences.setMockInitialValues(<String, Object>{});
  return AppState.load();
}

Widget _app(AppState state, Widget home) => AppScope(
      state: state,
      child: MaterialApp(
        theme: MaabTheme.light(),
        home: home,
      ),
    );

void main() {
  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    await QuranRepo.i.load();
    await MushafData.i.load();
  });

  testWidgets('قبل أي قراءة مفيش كروت', (tester) async {
    final state = await _state();
    await tester.pumpWidget(_app(state, const QuranScreen()));
    await tester.pumpAndSettle();
    expect(find.text('أكمل من حيث وقفت'), findsNothing);
    expect(find.text('علامتي'), findsNothing);
  });

  testWidgets('بعد القراءة بيظهر «أكمل من حيث وقفت» بالاسم ورقم الآية',
      (tester) async {
    final state = await _state();
    await state.saveResume(page: 3, surah: 2, ayah: 6, surahName: 'البقرة');
    await tester.pumpWidget(_app(state, const QuranScreen()));
    await tester.pumpAndSettle();
    expect(find.text('أكمل من حيث وقفت'), findsOneWidget);
    expect(find.textContaining('البقرة'), findsWidgets);
    expect(find.textContaining('٦'), findsWidgets);
  });

  testWidgets('العلامة اليدوية منفصلة وبتظهر لوحدها', (tester) async {
    final state = await _state();
    await state.saveResume(page: 3, surah: 2, ayah: 6, surahName: 'البقرة');
    await state.setBookmark(50, 18, 4, surahName: 'الكهف');
    await tester.pumpWidget(_app(state, const QuranScreen()));
    await tester.pumpAndSettle();
    expect(find.text('علامتي'), findsOneWidget);
    expect(find.textContaining('الكهف'), findsWidgets);
    // مسح العلامة اليدوية ما يمسحش آخر موضع قراءة.
    await state.clearBookmark();
    expect(state.hasBookmark, isFalse);
    expect(state.hasLastRead, isTrue);
    await tester.pumpWidget(_app(state, const QuranScreen()));
    await tester.pumpAndSettle();
    expect(find.text('علامتي'), findsNothing);
    expect(find.text('أكمل من حيث وقفت'), findsOneWidget);
  });

  test('الموضع بيفضل بعد إعادة التشغيل', () async {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    final first = await AppState.load();
    await first.saveResume(page: 440, surah: 36, ayah: 12, surahName: 'يس');
    await first.setBookmark(440, 36, 12, surahName: 'يس');
    final second = await AppState.load();
    expect(second.lastSurah, 36);
    expect(second.lastAyah, 12);
    expect(second.lastMushafPage, 440);
    expect(second.hasBookmark, isTrue);
    expect(second.bookmarkName, 'يس');
  });
}
