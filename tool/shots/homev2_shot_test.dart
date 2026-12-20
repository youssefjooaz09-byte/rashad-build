import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:basair/core/app_state.dart';
import 'package:basair/data/egypt_reciters.dart';
import 'package:basair/data/quran_repo.dart';
import 'package:basair/data/reciters_repo.dart';
import 'package:basair/data/site_daily.dart';
import 'package:basair/features/home/home_v2.dart';
import 'package:basair/theme/app_theme.dart';
import 'package:basair/theme/maab_theme.dart';
import 'package:basair/theme/design.dart';

Future<void> _loadFonts() async {
  final home = Platform.environment['HOME'];
  final icons = FontLoader('MaterialIcons')
    ..addFont(Future.value(ByteData.sublistView(File(
      '$home/flutter/bin/cache/artifacts/material_fonts/MaterialIcons-Regular.otf',
    ).readAsBytesSync())));
  await icons.load();
  final sym = FontLoader('packages/material_symbols_icons/MaterialSymbolsOutlined')
    ..addFont(Future.value(ByteData.sublistView(File(
      '$home/.pub-cache/hosted/pub.dev/material_symbols_icons-4.2960.0/lib/fonts/MaterialSymbolsOutlined.ttf',
    ).readAsBytesSync())));
  await sym.load();
  for (final e in <String, List<String>>{
    'QuranMushaf': ['assets/fonts/AmiriQuran.ttf'],
    'Amiri': ['assets/fonts/Amiri-Regular.ttf'],
    'Tajawal': [
      'assets/fonts/Tajawal-Regular.ttf',
      'assets/fonts/Tajawal-Bold.ttf',
    ],
    'Alexandria': [
      'assets/fonts/Alexandria-400.ttf',
      'assets/fonts/Alexandria-700.ttf',
    ],
    'ArefRuqaa': ['assets/fonts/ArefRuqaa-Regular.ttf'],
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
    await SiteDaily.i.load();
    await EgyptReciters.i.load();
    await _loadFonts();
  });

  Future<void> shot(WidgetTester t, String name, bool dark) async {
    t.view.physicalSize = const Size(1170, 4200); // 390x1400 — رندر طويل
    t.view.devicePixelRatio = 3.0;
    addTearDown(t.view.reset);
    D.apply(dark);
    final state = await AppState.load();
    await t.pumpWidget(AppScope(
      state: state,
      child: MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: dark ? AppTheme.dark() : AppTheme.light(),
        builder: (context, child) =>
            Directionality(textDirection: TextDirection.rtl, child: child!),
        home: const HomeV2Screen(),
      ),
    ));
    await t.pump(const Duration(milliseconds: 300));
    await t.runAsync(() async {
      await precacheImage(
        const AssetImage('assets/img/hero_ref.jpg'),
        t.element(find.byType(HomeV2Screen)),
      );
      await precacheImage(
        const AssetImage('assets/img/site_crescent.png'),
        t.element(find.byType(HomeV2Screen)),
      );
    });
    await t.pump(const Duration(milliseconds: 500));
    await t.pump(const Duration(milliseconds: 500));
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('homev2/$name.png'),
    );
  }

  testWidgets('الرئيسية فاتح', (t) => shot(t, 'home_light', false));
  testWidgets('الرئيسية غامق', (t) => shot(t, 'home_dark', true));
}
