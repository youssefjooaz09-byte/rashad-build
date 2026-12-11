import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:basair/core/app_state.dart';
import 'package:basair/data/content.dart';
import 'package:basair/data/quran_repo.dart';
import 'package:basair/data/site_daily.dart';
import 'package:basair/features/home/site_hero.dart';
import 'package:basair/features/home/site_home_blocks.dart';
import 'package:basair/shell.dart';
import 'package:basair/theme/maab_theme.dart';

const _pub = '/home/sandbox/.pub-cache/hosted/pub.dev';

Future<void> _loadFonts() async {
  final symbols = Directory('$_pub')
      .listSync()
      .whereType<Directory>()
      .firstWhere((d) => d.path.contains('material_symbols_icons'));
  await (FontLoader('packages/material_symbols_icons/MaterialSymbolsOutlined')
        ..addFont(Future.value(ByteData.sublistView(
          File('${symbols.path}/lib/fonts/MaterialSymbolsOutlined.ttf')
              .readAsBytesSync(),
        ))))
      .load();
  await (FontLoader('MaterialIcons')
        ..addFont(Future.value(ByteData.sublistView(File(
                '/home/sandbox/sdk/flutter/bin/cache/artifacts/material_fonts/MaterialIcons-Regular.otf')
            .readAsBytesSync()))))
      .load();
  for (final e in <String, List<String>>{
    'PlexArabic': [
      'assets/fonts/IBMPlexSansArabic-Regular.ttf',
      'assets/fonts/IBMPlexSansArabic-Medium.ttf',
      'assets/fonts/IBMPlexSansArabic-SemiBold.ttf',
      'assets/fonts/IBMPlexSansArabic-Bold.ttf',
    ],
    'Tajawal': [
      'assets/fonts/Tajawal-Regular.ttf',
      'assets/fonts/Tajawal-Medium.ttf',
      'assets/fonts/Tajawal-Bold.ttf',
    ],
    'Amiri': ['assets/fonts/Amiri-Regular.ttf', 'assets/fonts/Amiri-Bold.ttf'],
    'QuranMushaf': ['assets/fonts/AmiriQuran.ttf'],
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
    await ContentRepo.i.load();
    await QuranRepo.i.load();
    await SiteDaily.i.load();
    await _loadFonts();
  });

  testWidgets('قياس بلوكات الرئيسية ٣٩٠px', (t) async {
    t.view.physicalSize = const Size(390, 3400) * 2;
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
        home: const Shell(),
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

    final rows = <(String, Finder)>[
      ('header', find.byType(SiteHeader)),
      ('hero', find.byType(SiteHero)),
      ('dlbox', find.byType(SiteDlBox)),
      ('prayer', find.byType(SitePrayerCard)),
      ('ramadan', find.byType(SiteRamadanCard)),
      ('allbtn', find.byType(SiteAllSectionsButton)),
      ('ayah', find.byType(SiteAyahCard)),
      ('hadith', find.byType(SiteHadithCard)),
      ('tiles', find.byType(SiteQuickTiles)),
      ('remind', find.byType(SiteReminderCard)),
      ('sections', find.byType(SiteSections)),
    ];
    for (final r in rows) {
      final rect = t.getRect(r.$2.first);
      // ignore: avoid_print
      print('MEASURE ${r.$1} top=${rect.top.round()} h=${rect.height.round()}');
    }
  });
}
