import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:basair/core/app_state.dart';
import 'package:basair/data/content.dart';
import 'package:basair/data/quran_repo.dart';
import 'package:basair/data/site_daily.dart';
import 'package:basair/shell.dart';
import 'package:basair/features/quran/reciters_screen.dart';
import 'package:basair/features/more/all_sections_screen.dart';
import 'package:basair/theme/maab_theme.dart';

const _pub = '/home/sandbox/.pub-cache/hosted/pub.dev';

Future<void> _loadFonts() async {
  final symbols = Directory('$_pub')
      .listSync()
      .whereType<Directory>()
      .firstWhere((d) => d.path.contains('material_symbols_icons'));
  final icons = FontLoader(
      'packages/material_symbols_icons/MaterialSymbolsOutlined',
    )
    ..addFont(Future.value(ByteData.sublistView(
      File('${symbols.path}/lib/fonts/MaterialSymbolsOutlined.ttf')
          .readAsBytesSync(),
    )));
  await icons.load();
  // خط أيقونات Material من الـSDK — من غيره الأيقونات تطلع مربعات فاضية في اللقطات
  final mi = FontLoader('MaterialIcons')
    ..addFont(Future.value(ByteData.sublistView(File(
            '/home/sandbox/sdk/flutter/bin/cache/artifacts/material_fonts/MaterialIcons-Regular.otf')
        .readAsBytesSync())));
  await mi.load();
  for (final e in <String, List<String>>{
    'PlexArabic': [
      'assets/fonts/IBMPlexSansArabic-Regular.ttf',
      'assets/fonts/IBMPlexSansArabic-Medium.ttf',
      'assets/fonts/IBMPlexSansArabic-SemiBold.ttf',
      'assets/fonts/IBMPlexSansArabic-Bold.ttf',
    ],
    'Amiri': ['assets/fonts/Amiri-Regular.ttf', 'assets/fonts/Amiri-Bold.ttf'],
    'ArefRuqaa': ['assets/fonts/ArefRuqaa-Regular.ttf'],
    'QuranMushaf': ['assets/fonts/AmiriQuran.ttf'],
    'Tajawal': [
      'assets/fonts/Tajawal-Regular.ttf',
      'assets/fonts/Tajawal-Medium.ttf',
      'assets/fonts/Tajawal-Bold.ttf',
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
    await ContentRepo.i.load();
    await QuranRepo.i.load();
    await SiteDaily.i.load();
    await _loadFonts();
  });

  Future<void> pump(WidgetTester t, Size size, {bool dark = false}) async {
    t.view.physicalSize = size * 2;
    t.view.devicePixelRatio = 2.0;
    addTearDown(t.view.reset);
    final state = await AppState.load();
    await t.pumpWidget(AppScope(
      state: state,
      child: MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: dark ? MaabTheme.dark() : MaabTheme.light(),
        builder: (context, child) =>
            Directionality(textDirection: TextDirection.rtl, child: child!),
        home: const Shell(),
      ),
    ));
    await t.pumpAndSettle();
    // صور الـassets مبتتحمّلش في اختبارات الويدجت لوحدها — precache جوه runAsync
    await t.runAsync(() async {
      final imgs = t.widgetList<Image>(find.byType(Image)).toList();
      for (final im in imgs) {
        await precacheImage(im.image, t.element(find.byType(Image).first));
      }
    });
    await t.pumpAndSettle();
  }

  Future<void> pumpScreen(WidgetTester t, Widget screen, Size size) async {
    t.view.physicalSize = size * 2;
    t.view.devicePixelRatio = 2.0;
    addTearDown(t.view.reset);
    final state = await AppState.load();
    await t.pumpWidget(AppScope(
      state: state,
      child: MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: MaabTheme.light(),
        builder: (context, child) =>
            Directionality(textDirection: TextDirection.rtl, child: child!),
        home: screen,
      ),
    ));
    await t.pumpAndSettle();
    await t.runAsync(() async {
      final imgs = t.widgetList<Image>(find.byType(Image)).toList();
      for (final im in imgs) {
        await precacheImage(im.image, t.element(find.byType(Image).first));
      }
    });
    await t.pumpAndSettle();
  }

  testWidgets('sections overview 390x844', (t) async {
    await pump(t, const Size(390, 844));
    await expectLater(
      find.byType(Shell),
      matchesGoldenFile('maab/overview_390x844.png'),
    );
  });

  testWidgets('sections overview dark', (t) async {
    await pump(t, const Size(390, 844), dark: true);
    await expectLater(
      find.byType(Shell),
      matchesGoldenFile('maab/overview_dark.png'),
    );
  });

  testWidgets('home full 390x2600', (t) async {
    await pump(t, const Size(390, 3400));
    await expectLater(
      find.byType(Shell),
      matchesGoldenFile('maab/home_full_390x3400.png'),
    );
  });

  testWidgets('reciters tab', (t) async {
    await pumpScreen(t, const RecitersScreen(), const Size(390, 844));
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('maab/tab_reciters.png'),
    );
  });

  testWidgets('more tab', (t) async {
    await pumpScreen(t, const AllSectionsScreen(), const Size(390, 844));
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('maab/tab_more.png'),
    );
  });

  testWidgets('home full dark 390x3400', (t) async {
    await pump(t, const Size(390, 3400), dark: true);
    await expectLater(
      find.byType(Shell),
      matchesGoldenFile('maab/home_full_dark_390x3400.png'),
    );
  });

  testWidgets('sections overview full', (t) async {
    await pump(t, const Size(390, 1500));
    await expectLater(
      find.byType(Shell),
      matchesGoldenFile('maab/overview_full.png'),
    );
  });
}
