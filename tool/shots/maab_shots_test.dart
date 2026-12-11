import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:basair/core/app_state.dart';
import 'package:basair/data/content.dart';
import 'package:basair/shell.dart';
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
  for (final e in <String, List<String>>{
    'PlexArabic': [
      'assets/fonts/IBMPlexSansArabic-Regular.ttf',
      'assets/fonts/IBMPlexSansArabic-Medium.ttf',
      'assets/fonts/IBMPlexSansArabic-SemiBold.ttf',
      'assets/fonts/IBMPlexSansArabic-Bold.ttf',
    ],
    'Amiri': ['assets/fonts/Amiri-Regular.ttf', 'assets/fonts/Amiri-Bold.ttf'],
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

  testWidgets('sections overview full', (t) async {
    await pump(t, const Size(390, 1500));
    await expectLater(
      find.byType(Shell),
      matchesGoldenFile('maab/overview_full.png'),
    );
  });
}
