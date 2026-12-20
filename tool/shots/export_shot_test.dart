import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:basair/core/app_state.dart';
import 'package:basair/data/egypt_reciters.dart';
import 'package:basair/data/quran_repo.dart';
import 'package:basair/data/reciters_repo.dart';
import 'package:basair/features/content/site_video_maker_screen.dart';
import 'package:basair/theme/app_theme.dart';
import 'package:basair/theme/design.dart';

Future<void> _loadFonts() async {
  final icons = FontLoader('MaterialIcons')
    ..addFont(Future.value(ByteData.sublistView(File(
      '${Platform.environment['HOME']}/flutter/bin/cache/artifacts/material_fonts/MaterialIcons-Regular.otf',
    ).readAsBytesSync())));
  await icons.load();
  for (final e in <String, List<String>>{
    'QuranMushaf': ['assets/fonts/AmiriQuran.ttf'],
    'Amiri': ['assets/fonts/Amiri-Regular.ttf'],
    'Tajawal': [
      'assets/fonts/Tajawal-Regular.ttf',
      'assets/fonts/Tajawal-Medium.ttf',
      'assets/fonts/Tajawal-Bold.ttf',
    ],
    'Alexandria': [
      'assets/fonts/Alexandria-400.ttf',
      'assets/fonts/Alexandria-700.ttf',
    ],
    'ArefRuqaa': ['assets/fonts/ArefRuqaa-Regular.ttf'],
    'ScheherazadeNew': ['assets/fonts/ScheherazadeNew-Regular.ttf'],
    'NotoNaskhArabic': ['assets/fonts/NotoNaskhArabic-Regular.ttf'],
    'PlexArabic': [
      'assets/fonts/IBMPlexSansArabic-Regular.ttf',
      'assets/fonts/IBMPlexSansArabic-Bold.ttf',
    ],
  }.entries) {
    final l = FontLoader(e.key);
    for (final p in e.value) {
      l.addFont(rootBundle.load(p));
    }
    await l.load();
  }
}

void main() {
  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    SharedPreferences.setMockInitialValues({});
    await QuranRepo.i.load();
    await RecitersRepo.i.load();
    await EgyptReciters.i.load();
    await _loadFonts();
  });

  testWidgets('صوت التصدير', (t) async {
    t.view.physicalSize = const Size(1080, 1920);
    t.view.devicePixelRatio = 3.0;
    addTearDown(t.view.reset);
    D.apply(false);
    final state = await AppState.load();
    await t.pumpWidget(AppScope(
      state: state,
      child: MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: AppTheme.light(),
        builder: (context, child) =>
            Directionality(textDirection: TextDirection.rtl, child: child!),
        home: const SiteVideoMakerScreen(),
      ),
    ));
    await t.pump(const Duration(milliseconds: 600));
    await t.pump(const Duration(milliseconds: 600));
    // اختيار سورة البقرة (فيها مصادر مرخّصة من المدرسة المصرية)
    await t.tap(find.byType(DropdownButton<int>));
    await t.pumpAndSettle(const Duration(milliseconds: 300));
    await t.scrollUntilVisible(
        find.textContaining('البَقَرَةِ'), 200,
        scrollable: find.byType(Scrollable).last, maxScrolls: 40);
    await t.tap(find.textContaining('البَقَرَةِ'));
    await t.pumpAndSettle(const Duration(milliseconds: 400));
    await t.scrollUntilVisible(find.text('الصوت'), 400,
        scrollable: find.byType(Scrollable).first, maxScrolls: 60);
    await t.pump(const Duration(milliseconds: 300));
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('export/audio_section.png'),
    );
    await t.tap(find.text('— بدون صوت (صامت) —'));
    await t.pumpAndSettle(const Duration(milliseconds: 400));
    for (var i = 0; i < 14; i++) {
      await t.drag(find.byType(Scrollable).last, const Offset(0, -600));
      await t.pump(const Duration(milliseconds: 120));
    }
    await t.pumpAndSettle(const Duration(milliseconds: 300));
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('export/audio_menu.png'),
    );
  });
}
