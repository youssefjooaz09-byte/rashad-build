import 'package:basair/core/app_state.dart';
import 'package:basair/data/quran_repo.dart';
import 'package:basair/features/quran/surah_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:scrollable_positioned_list/scrollable_positioned_list.dart';
import 'package:shared_preferences/shared_preferences.dart';

Future<Widget> _app(Widget home) async {
  SharedPreferences.setMockInitialValues(<String, Object>{});
  final state = await AppState.load();
  return AppScope(state: state, child: MaterialApp(home: home));
}

void main() {
  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    await QuranRepo.i.load();
  });

  testWidgets('opens on the requested ayah', (tester) async {
    await tester.pumpWidget(await _app(const SurahScreen(surahNumber: 2, initialAyah: 255)));
    await tester.pumpAndSettle();
    final ayah = QuranRepo.i.surah(2).ayahs[254].text;
    expect(find.textContaining(ayah.substring(0, 24), findRichText: true), findsWidgets);
    expect(tester.takeException(), isNull);
  });

  testWidgets('keeps scrolling from one surah into the next', (tester) async {
    await tester.pumpWidget(await _app(const SurahScreen(surahNumber: 113)));
    await tester.pumpAndSettle();
    expect(find.text(QuranRepo.i.surah(113).name), findsOneWidget);

    for (var i = 0; i < 6; i++) {
      await tester.drag(find.byType(ScrollablePositionedList), const Offset(0, -600));
      await tester.pumpAndSettle();
    }

    expect(find.text(QuranRepo.i.surah(114).name), findsOneWidget);
    expect(find.textContaining(QuranRepo.i.surah(114).ayahs.last.text.substring(0, 20),
        findRichText: true), findsWidgets);
    expect(tester.takeException(), isNull);
  });
}
