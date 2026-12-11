import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:basair/core/app_state.dart';
import 'package:basair/data/ayah_timing.dart';
import 'package:basair/data/quran_repo.dart';
import 'package:basair/data/reciters_repo.dart';
import 'package:basair/features/quran/ayah_player_screen.dart';
import 'package:basair/theme/app_theme.dart';
import 'package:basair/theme/design.dart';

Future<void> _loadFonts() async {
  final icons = FontLoader('MaterialIcons')
    ..addFont(Future.value(ByteData.sublistView(File(
      '/home/sandbox/sdk/flutter/bin/cache/artifacts/material_fonts/MaterialIcons-Regular.otf',
    ).readAsBytesSync())));
  await icons.load();
  for (final e in <String, List<String>>{
    'QuranMushaf': ['assets/fonts/AmiriQuran.ttf'],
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
    await _loadFonts();
  });

  Future<void> shot(WidgetTester t, String name, int surah, int ayah, {bool dark = false}) async {
    t.view.physicalSize = const Size(1080, 1920);
    t.view.devicePixelRatio = 3.0;
    addTearDown(t.view.reset);
    D.apply(dark);
    final state = await AppState.load();
    final pos = ValueNotifier(Duration.zero);
    addTearDown(pos.dispose);
    await t.pumpWidget(AppScope(
      state: state,
      child: MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: dark ? AppTheme.dark() : AppTheme.light(),
        builder: (context, child) =>
            Directionality(textDirection: TextDirection.rtl, child: child!),
        home: AyahPlayerScreen(
          reciter: RecitersRepo.i.byKey('yasser-dosari'),
          surah: QuranRepo.i.surah(surah),
          startAyah: ayah,
          timingsOverride: [AyahTiming(ayah, 0, 60000)],
          positionOverride: pos,
          durationOverride: const Duration(seconds: 60),
          showBackdrop: false,
        ),
      ),
    ));
    await t.pump(const Duration(milliseconds: 400));
    await t.pump(const Duration(milliseconds: 400));
    await expectLater(
      find.byType(AyahPlayerScreen),
      matchesGoldenFile('card/$name.png'),
    );
  }

  testWidgets('آية كرسي طويلة — الكارت', (t) => shot(t, 'ayah_card_long', 2, 255));
  testWidgets('آية قصيرة — الكارت', (t) => shot(t, 'ayah_card_short', 112, 1));
}
