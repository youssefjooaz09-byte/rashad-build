import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:basair/core/app_state.dart';
import 'package:basair/data/egypt_reciters.dart';
import 'package:basair/data/reciters_repo.dart';
import 'package:basair/features/library/library_screen.dart';
import 'package:basair/features/quran/egypt_reciters_screen.dart';
import 'package:basair/features/quran/reciters_screen.dart';
import 'package:basair/theme/app_theme.dart';

const _pub = '/home/sandbox/.pub-cache/hosted/pub.dev';

Future<void> _loadFonts() async {
  final symbols = Directory(_pub)
      .listSync()
      .whereType<Directory>()
      .firstWhere((d) => d.path.contains('material_symbols_icons'));
  final icons =
      FontLoader('packages/material_symbols_icons/MaterialSymbolsOutlined')
        ..addFont(Future.value(ByteData.sublistView(
          File('${symbols.path}/lib/fonts/MaterialSymbolsOutlined.ttf')
              .readAsBytesSync(),
        )));
  await icons.load();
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
    await _loadFonts();
  });

  Future<void> shot(WidgetTester t, Widget w, String name) async {
    t.view.physicalSize = const Size(1080, 2400);
    t.view.devicePixelRatio = 3.0;
    addTearDown(t.view.reset);
    final state = await AppState.load();
    await t.pumpWidget(AppScope(
      state: state,
      child: MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: AppTheme.light(),
        builder: (context, child) =>
            Directionality(textDirection: TextDirection.rtl, child: child!),
        home: w,
      ),
    ));
    await t.pump();
    await t.pump(const Duration(milliseconds: 500));
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('shots2/$name.png'),
    );
  }

  testWidgets('library top', (t) async {
    SharedPreferences.setMockInitialValues({});
    await t.runAsync(() => RecitersRepo.i.load());
    EgyptReciters.i.list =
        EgyptReciters.parse(File('assets/data/egypt_reciters.json').readAsStringSync());
    EgyptReciters.i.loaded = true;
    await shot(t, const LibraryScreen(), 'library_egypt_light');
  });

  testWidgets('egypt tracks', (t) async {
    SharedPreferences.setMockInitialValues({});
    final data = EgyptReciters.parse(File('assets/data/egypt_reciters.json').readAsStringSync());
    EgyptReciters.i.list = data;
    EgyptReciters.i.loaded = true;
    final minshawi = data.firstWhere((r) => r.name == 'محمد صديق المنشاوي');
    await shot(t, EgyptReciterTracksScreen(reciter: minshawi), 'egypt_tracks_clean');
  });

  testWidgets('egypt download dialog', (t) async {
    SharedPreferences.setMockInitialValues({});
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(const MethodChannel('maab/sound'), (call) async {
      if (call.method == 'freeBytes') return 200 * 1000 * 1000 * 1000;
      if (call.method == 'networkType') return 'wifi';
      return null;
    });
    final data = EgyptReciters.parse(File('assets/data/egypt_reciters.json').readAsStringSync());
    final minshawi = data.firstWhere((r) => r.name == 'محمد صديق المنشاوي');
    final state = await AppState.load();
    t.view.physicalSize = const Size(1080, 2400);
    t.view.devicePixelRatio = 3.0;
    addTearDown(t.view.reset);
    await t.pumpWidget(AppScope(
      state: state,
      child: MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: AppTheme.light(),
        builder: (context, child) =>
            Directionality(textDirection: TextDirection.rtl, child: child!),
        home: EgyptReciterTracksScreen(reciter: minshawi),
      ),
    ));
    await t.pump(const Duration(milliseconds: 200));
    await t.tap(find.text('نزّل الكل'));
    await t.pumpAndSettle();
    await expectLater(find.byType(MaterialApp), matchesGoldenFile('shots2/egypt_download_dialog.png'));
  });

  testWidgets('egypt list', (t) async {
    SharedPreferences.setMockInitialValues({});
    final data = EgyptReciters.parse(File('assets/data/egypt_reciters.json').readAsStringSync());
    EgyptReciters.i.list = data;
    EgyptReciters.i.loaded = true;
    EgyptReciters.i.loading = false;
    await shot(t, const EgyptRecitersScreen(), 'egypt_list_clean');
  });

  testWidgets('egypt loading state', (t) async {
    SharedPreferences.setMockInitialValues({});
    EgyptReciters.i.list = const [];
    EgyptReciters.i.loaded = false;
    EgyptReciters.i.loading = true;
    await shot(t, const EgyptRecitersScreen(), 'egypt_loading_light');
  });

  testWidgets('reciters top', (t) async {
    SharedPreferences.setMockInitialValues({});
    await t.runAsync(() => RecitersRepo.i.load());
    EgyptReciters.i.list =
        EgyptReciters.parse(File('assets/data/egypt_reciters.json').readAsStringSync());
    EgyptReciters.i.loaded = true;
    await shot(t, const RecitersScreen(), 'reciters_egypt_light');
  });
}
