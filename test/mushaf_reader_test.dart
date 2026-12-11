import 'package:basair/core/app_state.dart';
import 'package:basair/core/format.dart';
import 'package:basair/data/quran_repo.dart';
import 'package:basair/features/quran/mushaf_page.dart';
import 'package:basair/features/quran/mushaf_reader_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

Future<Widget> _app(Widget home) async {
  final state = await AppState.load();
  return AppScope(
    state: state,
    child: MaterialApp(
      builder: (context, child) =>
          Directionality(textDirection: TextDirection.rtl, child: child!),
      home: home,
    ),
  );
}

/// الصفحة اللي على الشاشة دلوقتي، من كنترولر الصفحات نفسه.
int _page(WidgetTester tester) =>
    tester.widget<PageView>(find.byType(PageView)).controller!.page!.round() + 1;

void main() {
  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    await QuranRepo.i.load();
    await MushafData.i.load();
  });

  setUp(() => SharedPreferences.setMockInitialValues(<String, Object>{}));

  testWidgets('صفحة واحدة على الشاشة، والسحب الأفقي بيقلّب صفحة واحدة', (
    tester,
  ) async {
    await tester.pumpWidget(
      await _app(const MushafReaderScreen(initialPage: 3)),
    );
    await tester.pumpAndSettle();

    expect(_page(tester), 3);
    // عنوان الشريط بيقول اسم سورة الصفحة.
    expect(
      find.text('سورة ${QuranRepo.i.surah(MushafData.i.surahsOn(3).first).shortName}'),
      findsOneWidget,
    );
    expect(tester.takeException(), isNull);

    // زي المصحف المطبوع: السحب لليمين بيفتح اللي بعدها، ولليسار بيرجّع اللي قبلها.
    await tester.drag(find.byType(PageView), const Offset(120, 0));
    await tester.pumpAndSettle();
    expect(_page(tester), 4);

    await tester.drag(find.byType(PageView), const Offset(-120, 0));
    await tester.pumpAndSettle();
    expect(_page(tester), 3);
    expect(tester.takeException(), isNull);
  });

  testWidgets('تقليب الصفحة بيكتب الصفحة والسورة والآية مع بعض', (tester) async {
    final state = await AppState.load();
    await tester.pumpWidget(AppScope(
      state: state,
      child: MaterialApp(
        builder: (context, child) =>
            Directionality(textDirection: TextDirection.rtl, child: child!),
        home: const MushafReaderScreen(initialPage: 3),
      ),
    ));
    await tester.pumpAndSettle();

    await tester.drag(find.byType(PageView), const Offset(120, 0));
    await tester.pumpAndSettle();
    await tester.pump();

    final key =
        MushafData.i.ayahKeys[3].expand((l) => l).firstWhere((k) => k > 0);
    expect(state.lastMushafPage, 4);
    expect(state.lastSurah, key ~/ 1000);
    expect(state.lastAyah, key % 1000);
    expect(state.lastReadName, QuranRepo.i.surah(key ~/ 1000).shortName);
  });

  testWidgets('البحث بيوصل لسورة بالاسم وبالرقم', (tester) async {
    await tester.pumpWidget(
      await _app(const MushafReaderScreen(initialPage: 1)),
    );
    await tester.pumpAndSettle();

    // البحث بقى في ورقة «فهرس» في الشريط السفلي.
    await tester.tap(find.text('فهرس'));
    await tester.pumpAndSettle();

    await tester.enterText(find.byType(TextField), 'الكهف');
    await tester.pumpAndSettle();
    expect(find.byType(ListTile), findsOneWidget);
    expect(find.text(QuranRepo.i.surah(18).shortName), findsOneWidget);
    // الكهف ١١٠ آية، والعدد بيظهر كامل مش مقصوص.
    expect(find.text('${ar(110)} آية'), findsOneWidget);

    await tester.tap(find.byType(ListTile));
    await tester.pumpAndSettle();
    expect(_page(tester), MushafData.i.pageOf(18, 1));

    await tester.tap(find.text('فهرس'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), '٣٦');
    await tester.pumpAndSettle();
    expect(find.byType(ListTile), findsOneWidget);
    expect(find.text(QuranRepo.i.surah(36).shortName), findsOneWidget);
    await tester.tap(find.byType(ListTile));
    await tester.pumpAndSettle();
    expect(_page(tester), MushafData.i.pageOf(36, 1));
    expect(tester.takeException(), isNull);
  });

  testWidgets('آخر صفحة بتتحفظ ويرجع لها', (tester) async {
    await tester.pumpWidget(
      await _app(const MushafReaderScreen(initialPage: 12)),
    );
    await tester.pumpAndSettle();
    await tester.drag(find.byType(PageView), const Offset(120, 0));
    await tester.pumpAndSettle();
    expect(_page(tester), 13);

    await tester.pumpWidget(const SizedBox());
    await tester.pumpAndSettle();

    await tester.pumpWidget(await _app(const MushafReaderScreen()));
    await tester.pumpAndSettle();
    expect(_page(tester), 13);
    expect(tester.takeException(), isNull);
  });
}
