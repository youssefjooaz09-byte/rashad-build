import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:basair/core/app_state.dart';
import 'package:basair/data/egypt_reciters.dart';
import 'package:basair/features/quran/egypt_reciters_screen.dart';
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

  Future<void> shot(WidgetTester t, ThemeData theme, String name,
      {double scroll = 0, String group = '', int surah = 0}) async {
    SharedPreferences.setMockInitialValues({});
    final data = EgyptReciters.parse(
        File('assets/data/egypt_reciters.json').readAsStringSync());
    EgyptReciters.i.list = data;
    EgyptReciters.i.loaded = true;
    final state = await AppState.load();
    var min = data.firstWhere((r) => r.name == 'محمد صديق المنشاوي');
    if (group.isNotEmpty) {
      min = EgyptReciter(
        name: min.name,
        note: min.note,
        tracks: min.tracks.where((t) => t.group == group).toList(),
      );
    }
    if (surah > 0) {
      min = EgyptReciter(
        name: min.name,
        note: min.note,
        tracks: min.tracks.where((t) => t.surahNo == surah).toList(),
      );
    }
    t.view.physicalSize = const Size(1080, 2400);
    t.view.devicePixelRatio = 3.0;
    addTearDown(t.view.reset);
    await t.pumpWidget(AppScope(
      state: state,
      child: MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: theme,
        builder: (context, child) =>
            Directionality(textDirection: TextDirection.rtl, child: child!),
        home: EgyptReciterTracksScreen(reciter: min),
      ),
    ));
    await t.pump();
    await t.pump(const Duration(milliseconds: 400));
    if (scroll > 0) {
      await t.drag(find.byType(ListView).first, Offset(0, -scroll));
      await t.pump();
      await t.pump(const Duration(milliseconds: 300));
    }
    await expectLater(find.byType(MaterialApp), matchesGoldenFile(name));
  }

  testWidgets('min tracks light', (t) => shot(t, AppTheme.light(), 'maab2/min_tracks_light.png'));
  testWidgets('min tracks dark',
      (t) => shot(t, AppTheme.dark(), 'maab2/min_tracks_dark.png', scroll: 2600));
  testWidgets('min surah1 light',
      (t) => shot(t, AppTheme.light(), 'maab2/min_surah1_light.png', surah: 1));
  testWidgets('min surah2 dark',
      (t) => shot(t, AppTheme.dark(), 'maab2/min_surah2_dark.png', surah: 2));
  testWidgets('min edara',
      (t) => shot(t, AppTheme.light(), 'maab2/min_edara.png', group: 'الإذاعة المصرية'));
}
