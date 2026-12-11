import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:basair/app.dart';
import 'package:basair/core/app_state.dart';
import 'package:basair/data/adhkar_repo.dart';
import 'package:basair/data/content.dart';
import 'package:basair/data/daily.dart';
import 'package:basair/data/extra_repo.dart';
import 'package:basair/data/qisas_repo.dart';
import 'package:basair/data/quiz_bank.dart';
import 'package:basair/data/quran_repo.dart';
import 'package:basair/data/reciters_repo.dart';
import 'package:basair/data/site_quran.dart';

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
    SharedPreferences.setMockInitialValues({});
    await _loadFonts();
    await QuranRepo.i.load();
    await ContentRepo.i.load();
    await ExtraRepo.i.load();
    await AdhkarRepo.i.load();
    await RecitersRepo.i.load();
    await Daily.i.load();
    await QuizBank.i.load();
    await SiteQuran.i.load();
    await QisasRepo.i.load();
  });

  Future<void> shot(WidgetTester t, String name, {bool dark = false}) async {
    SharedPreferences.setMockInitialValues({});
    final state = await AppState.load();
    if (dark) await state.setTheme('dark');
    t.view.physicalSize = const Size(1080, 2400);
    t.view.devicePixelRatio = 3.0;
    addTearDown(t.view.reset);
    await t.pumpWidget(BasairApp(state: state));
    await t.pump();
    await t.pump(const Duration(milliseconds: 600));
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('maab2/$name.png'),
    );
  }

  testWidgets('real home light', (t) => shot(t, 'real_home_light'));
  testWidgets('real home dark', (t) => shot(t, 'real_home_dark', dark: true));
}
