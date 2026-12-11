import 'dart:io';

import 'package:basair/core/app_state.dart';
import 'package:basair/core/clock.dart';
import 'package:basair/data/content.dart';
import 'package:basair/data/daily.dart';
import 'package:basair/data/quran_repo.dart';
import 'package:basair/features/quran/surah_screen.dart';
import 'package:basair/theme/app_theme.dart';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

Future<void> _loadFonts(String quranFontPath) async {
  final icons = FontLoader('MaterialIcons')
    ..addFont(
      Future.value(
        ByteData.sublistView(
          File('/home/sandbox/sdk/flutter/bin/cache/artifacts/material_fonts/MaterialIcons-Regular.otf')
              .readAsBytesSync(),
        ),
      ),
    );
  await icons.load();
  final amiri = FontLoader('Amiri')
    ..addFont(Future.value(ByteData.sublistView(File(quranFontPath).readAsBytesSync())));
  await amiri.load();
  final taj = FontLoader('Tajawal');
  for (final p in [
    'assets/fonts/Tajawal-Regular.ttf',
    'assets/fonts/Tajawal-Medium.ttf',
    'assets/fonts/Tajawal-Bold.ttf',
  ]) {
    taj.addFont(rootBundle.load(p));
  }
  await taj.load();
}

Future<Widget> _app(Widget home) async {
  SharedPreferences.setMockInitialValues({});
  final state = await AppState.load();
  return AppScope(
    state: state,
    child: MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light(),
      builder: (context, child) =>
          Directionality(textDirection: TextDirection.rtl, child: child!),
      home: home,
    ),
  );
}

Future<void> _shot(WidgetTester tester, String name) async {
  tester.view.physicalSize = const Size(1080, 1920);
  tester.view.devicePixelRatio = 3.0;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(await _app(const SurahScreen(surahNumber: 2)));
  await tester.pump(const Duration(milliseconds: 600));
  await expectLater(
    find.byType(MaterialApp),
    matchesGoldenFile('fonttest/$name.png'),
  );
}

void main() {
  setUp(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    appNow = () => DateTime(2026, 12, 5, 21, 0);
    await QuranRepo.i.load();
    await ContentRepo.i.load();
    await Daily.i.load();
  });

  testWidgets('A current Amiri-Regular', (tester) async {
    await _loadFonts('assets/fonts/Amiri-Regular.ttf');
    await _shot(tester, 'A_amiri_regular');
  });

  testWidgets('B AmiriQuran', (tester) async {
    await _loadFonts('/tmp/fonts/Amiri-1.003/AmiriQuran.ttf');
    await _shot(tester, 'B_amiri_quran');
  });

  testWidgets('C Amiri regular from release', (tester) async {
    await _loadFonts('/tmp/fonts/Amiri-1.003/Amiri-Regular.ttf');
    await _shot(tester, 'C_amiri_1003');
  });

  testWidgets('D plain Text same style', (tester) async {
    await _loadFonts('assets/fonts/Amiri-Regular.ttf');
    final s = QuranRepo.i.surah(2);
    final txt = s.ayahs.take(5).map((a) => a.text).join(' ');
    tester.view.physicalSize = const Size(1080, 1920);
    tester.view.devicePixelRatio = 3.0;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(await _app(Scaffold(
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Text(txt, textDirection: TextDirection.rtl,
          style: const TextStyle(fontFamily: 'Amiri', fontSize: 26, height: 2.05)),
      ),
    )));
    await tester.pump(const Duration(milliseconds: 400));
    await expectLater(find.byType(MaterialApp), matchesGoldenFile('fonttest/D_plain.png'));
  });

  testWidgets('E rich justified same style', (tester) async {
    await _loadFonts('assets/fonts/Amiri-Regular.ttf');
    final s = QuranRepo.i.surah(2);
    final txt = s.ayahs.take(5).map((a) => a.text).join(' ');
    tester.view.physicalSize = const Size(1080, 1920);
    tester.view.devicePixelRatio = 3.0;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(await _app(Scaffold(
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Text.rich(TextSpan(children: [TextSpan(text: txt)]),
          textAlign: TextAlign.justify, textDirection: TextDirection.rtl,
          style: const TextStyle(fontFamily: 'Amiri', fontSize: 26, height: 2.05)),
      ),
    )));
    await tester.pump(const Duration(milliseconds: 400));
    await expectLater(find.byType(MaterialApp), matchesGoldenFile('fonttest/E_rich.png'));
  });

  testWidgets('F bold file at regular weight', (tester) async {
    await _loadFonts('assets/fonts/Amiri-Bold.ttf');
    final s = QuranRepo.i.surah(2);
    final txt = s.ayahs.take(5).map((a) => a.text).join(' ');
    tester.view.physicalSize = const Size(1080, 1920);
    tester.view.devicePixelRatio = 3.0;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(await _app(Scaffold(
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Text(txt, textDirection: TextDirection.rtl,
          style: const TextStyle(fontFamily: 'Amiri', fontSize: 26, height: 2.05)),
      ),
    )));
    await tester.pump(const Duration(milliseconds: 400));
    await expectLater(find.byType(MaterialApp), matchesGoldenFile('fonttest/F_boldfile.png'));
  });
}
