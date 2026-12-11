import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:basair/core/app_state.dart';
import 'package:basair/data/content.dart';
import 'package:basair/data/quran_repo.dart';
import 'package:basair/data/egypt_reciters.dart';
import 'package:basair/data/reciters_repo.dart';
import 'package:basair/data/site_daily.dart';
import 'package:basair/features/home/site_hero.dart';
import 'package:basair/features/more/site_all_sections.dart';
import 'package:basair/features/more/site_page.dart';
import 'package:basair/features/quran/site_reciters_page.dart';
import 'package:basair/features/content/site_kids_screen.dart';
import 'package:basair/features/content/site_report_screen.dart';
import 'package:basair/features/worship/site_hijri_screen.dart';
import 'package:basair/features/worship/site_qibla_screen.dart';
import 'package:basair/features/worship/site_salah_screen.dart';
import 'package:basair/features/worship/site_tasbih_screen.dart';
import 'package:basair/features/more/site_radio_screen.dart';
import 'package:basair/features/media/site_ibtihalat_screen.dart';
import 'package:basair/features/settings/site_settings_screen.dart';
import 'package:basair/features/settings/reminders_screen.dart';
import 'package:basair/features/worship/muezzin_screen.dart';
import 'package:basair/features/content/site_video_maker_screen.dart';
import 'package:basair/features/content/site_sheikhs_screen.dart';
import 'package:basair/features/more/site_wallpaper_screen.dart';
import 'package:basair/theme/maab_theme.dart';

const _pub = '/home/sandbox/.pub-cache/hosted/pub.dev';

Future<void> _loadFonts() async {
  final symbols = Directory('$_pub')
      .listSync()
      .whereType<Directory>()
      .firstWhere((d) => d.path.contains('material_symbols_icons'));
  final icons = FontLoader(
      'packages/material_symbols_icons/MaterialSymbolsOutlined')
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
    'Amiri': ['assets/fonts/Amiri-Regular.ttf', 'assets/fonts/Amiri-Bold.ttf'],
    'QuranMushaf': ['assets/fonts/AmiriQuran.ttf'],
    'Tajawal': [
      'assets/fonts/Tajawal-Regular.ttf',
      'assets/fonts/Tajawal-Medium.ttf',
      'assets/fonts/Tajawal-Bold.ttf',
    ],
    'Alexandria': [
      'assets/fonts/Alexandria-400.ttf',
      'assets/fonts/Alexandria-500.ttf',
      'assets/fonts/Alexandria-600.ttf',
      'assets/fonts/Alexandria-700.ttf',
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
    await RecitersRepo.i.load();
    await _loadFonts();
  });

  Future<void> pumpScreen(WidgetTester t, Widget screen, Size size,
      {bool dark = false}) async {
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

  void logRect(WidgetTester t, String name, Finder f, {int index = 0}) {
    final list = f.evaluate().toList();
    if (list.isEmpty) {
      // ignore: avoid_print
      print('MEASURE $name MISSING');
      return;
    }
    final box = list[index < list.length ? index : 0].renderObject! as RenderBox;
    final r = box.localToGlobal(Offset.zero) & box.size;
    // ignore: avoid_print
    print('MEASURE $name top=${r.top.round()} h=${r.height.round()} w=${r.width.round()}');
  }

  testWidgets('site reciters page', (t) async {
    await pumpScreen(t, const SiteRecitersPage(), const Size(390, 844));
    logRect(t, 'header', find.byType(SiteHeader));
    logRect(t, 'crumbs', find.byType(SiteCrumbs));
    logRect(t, 'sectitle', find.byType(SiteSecTitle));
    logRect(t, 'notice', find.byType(SiteNoticeCard));
    logRect(t, 'search', find.byType(SiteSearchField));
    final card = find.byType(Card);
    logRect(t, 'firstcard?', card);
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('maab/site_reciters.png'),
    );
  });

  testWidgets('site allsections page', (t) async {
    await pumpScreen(t, const SiteAllSections(), const Size(390, 844));
    logRect(t, 'header', find.byType(SiteHeader));
    logRect(t, 'crumbs', find.byType(SiteCrumbs));
    logRect(t, 'sectitle', find.byType(SiteSecTitle));
    logRect(t, 'search', find.byType(SiteSearchField));
    logRect(t, 'grouptitle', find.byType(SiteGroupTitle));
    logRect(t, 'item0', find.byType(SiteCsItem));
    logRect(t, 'item1', find.byType(SiteCsItem), index: 1);
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('maab/site_allsections.png'),
    );
  });

  testWidgets('site allsections dark', (t) async {
    await pumpScreen(t, const SiteAllSections(), const Size(390, 844),
        dark: true);
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('maab/site_allsections_dark.png'),
    );
  });

  testWidgets('reciters: new reciter + egypt chip', (t) async {
    await pumpScreen(t, const SiteRecitersPage(), const Size(390, 844));
    final hit = RecitersRepo.i.list.where((r) => r.name == 'محمد أحمد حسن').toList();
    // ignore: avoid_print
    print('CHECK catalogue=${RecitersRepo.i.list.length} hit=${hit.length} surahs=${hit.isEmpty ? 0 : hit.first.available.length} server=${hit.isEmpty ? '' : hit.first.server}');
    // ignore: avoid_print
    print('CHECK count line: ${t.widgetList<Text>(find.byType(Text)).map((w) => w.data ?? '').firstWhere((s) => s.contains(' من '), orElse: () => 'MISSING')}');
    await t.runAsync(() => EgyptReciters.i.load());
    await t.tap(find.text('مدرسة التلاوة المصرية القديمة'));
    await t.pumpAndSettle(const Duration(seconds: 2));
    await t.runAsync(() async {
      for (final im in t.widgetList<Image>(find.byType(Image)).toList()) {
        await precacheImage(im.image, t.element(find.byType(Image).first));
      }
    });
    await t.pumpAndSettle();
    // ignore: avoid_print
    print('CHECK egypt count line: ${t.widgetList<Text>(find.byType(Text)).map((w) => w.data ?? '').firstWhere((s) => s.contains('قارئ ·'), orElse: () => 'MISSING')}');
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('maab/site_reciters_egypt.png'),
    );
    // لقطة طويلة تبيّن القرّاء اللي جوه الشريحة
    t.view.physicalSize = const Size(390, 1700) * 2;
    await t.pumpAndSettle();
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('maab/site_reciters_egypt_tall.png'),
    );
  });

  for (final e in <String, Widget>{
    'hijri': const SiteHijriScreen(),
    'qibla': const SiteQiblaScreen(),
    'salah': const SiteSalahScreen(),
    'radio': const SiteRadioScreen(),
    'ibtihalat': const SiteIbtihalatScreen(),
    'tasbih': const SiteTasbihScreen(),
    'settings': const SiteSettingsScreen(),
    'videomaker': const SiteVideoMakerScreen(),
    'wallpaper': const SiteWallpaperScreen(),
    'sheikhs': const SiteSheikhsScreen(),
  }.entries) {
    testWidgets('site tool ${e.key}', (t) async {
      await pumpScreen(t, e.value, const Size(390, 844));
      await expectLater(
        find.byType(MaterialApp),
        matchesGoldenFile('maab/site_tool_${e.key}.png'),
      );
    });
  }

  for (final e in <String, Widget>{
    'muezzin': const MuezzinScreen(),
    'reminders': const RemindersScreen(),
  }.entries) {
    testWidgets('reminders tool ${e.key}', (t) async {
      await pumpScreen(t, e.value, const Size(390, 844));
      await expectLater(
        find.byType(MaterialApp),
        matchesGoldenFile('maab/site_tool_${e.key}.png'),
      );
    });
  }

  testWidgets('settings tall', (t) async {
    await pumpScreen(t, const SiteSettingsScreen(), const Size(390, 2400));
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('maab/site_tool_settings_tall.png'),
    );
  });

  testWidgets('videomaker tall', (t) async {
    await pumpScreen(t, const SiteVideoMakerScreen(), const Size(390, 2100));
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('maab/site_tool_videomaker_tall.png'),
    );
  });

  // بيانات الشيوخ بتتحمّل بعد أول إطار، فبنستنى دورة إضافية قبل الصورة.
  testWidgets('sheikhs settle', (t) async {
    await pumpScreen(t, const SiteSheikhsScreen(), const Size(390, 1900));
    for (var i = 0; i < 4; i++) {
      await t.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 200)));
      await t.pumpAndSettle();
    }
    // ignore: avoid_print
    print('DEBUG cards=${find.textContaining('سلسلة (').evaluate().length} '
        'huwayni=${find.textContaining('الحويني').evaluate().length}');
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('maab/site_tool_sheikhs_tall.png'),
    );
  });

  testWidgets('site kids page', (t) async {
    await pumpScreen(t, const SiteKidsScreen(), const Size(390, 844));
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('maab/site_kids.png'),
    );
  });

  testWidgets('site report page', (t) async {
    await pumpScreen(t, const SiteReportScreen(), const Size(390, 844));
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('maab/site_report.png'),
    );
  });

  testWidgets('site reciters dark', (t) async {
    await pumpScreen(t, const SiteRecitersPage(), const Size(390, 844),
        dark: true);
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('maab/site_reciters_dark.png'),
    );
  });
}
