import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:basair/core/app_state.dart';
import 'package:basair/data/content.dart';
import 'package:basair/features/content/sahaba_screen.dart';
import 'package:basair/features/qisas/qisas_kitab_screen.dart';
import 'package:basair/theme/app_theme.dart';

Future<void> _loadFonts() async {
  final icons = FontLoader('MaterialIcons')
    ..addFont(Future.value(ByteData.sublistView(File(
      '/home/sandbox/sdk/flutter/bin/cache/artifacts/material_fonts/MaterialIcons-Regular.otf',
    ).readAsBytesSync())));
  await icons.load();
  for (final e in <String, List<String>>{
    'PlexArabic': [
      'assets/fonts/IBMPlexSansArabic-Regular.ttf',
      'assets/fonts/IBMPlexSansArabic-Medium.ttf',
      'assets/fonts/IBMPlexSansArabic-SemiBold.ttf',
      'assets/fonts/IBMPlexSansArabic-Bold.ttf',
    ],
    'Amiri': ['assets/fonts/Amiri-Regular.ttf', 'assets/fonts/Amiri-Bold.ttf'],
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
    await SahabaData.load();
    await _loadFonts();
  });

  Future<void> pump(WidgetTester t, Widget home) async {
    t.view.physicalSize = const Size(1170, 2532);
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
        home: home,
      ),
    ));
    await t.pumpAndSettle();
  }

  testWidgets('qisas index + reader', (t) async {
    await pump(t, const QisasKitabScreen());
    await expectLater(find.byType(QisasKitabScreen), matchesGoldenFile('kitab/kitab_index.png'));
    final first = ContentRepo.i.qisas.first.sections.first.t;
    await t.tap(find.text(first).first);
    await t.pumpAndSettle();
    await expectLater(find.byType(QisasChapterScreen), matchesGoldenFile('kitab/kitab_reader.png'));
  });

  testWidgets('sahaba list + detail', (t) async {
    await pump(t, const SahabaScreen());
    await expectLater(find.byType(SahabaScreen), matchesGoldenFile('kitab/sahaba_list.png'));
    await t.tap(find.text('أبو بكر الصديق').first);
    await t.pumpAndSettle();
    await expectLater(find.byType(SahabaDetailScreen), matchesGoldenFile('kitab/sahaba_detail.png'));
    await t.scrollUntilVisible(find.textContaining('المصدر:'), 400, scrollable: find.byType(Scrollable).first);
    await t.pumpAndSettle();
    expect(find.textContaining('المصدر: تاريخ الخلفاء'), findsOneWidget);
    await expectLater(find.byType(SahabaDetailScreen), matchesGoldenFile('kitab/sahaba_detail_bottom.png'));
  });
}
