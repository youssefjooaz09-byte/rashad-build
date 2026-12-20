// يولّد شعار التطبيق (أيقونة + شاشة بداية) بـFlutter نفسه، لأن Flutter
// هو اللي بيعمل تشكيل الحروف العربية صح. ImageMagick كان بيرسم الحروف
// مفكّكة، فالأيقونة طلعت غلط.
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

const navy = Color(0xFF101C2C);
const silver = Color(0xFFBFC8D3);

Future<void> _loadFonts() async {
  final l = FontLoader('Alexandria');
  l.addFont(rootBundle.load('assets/fonts/Alexandria-400.ttf'));
  l.addFont(rootBundle.load('assets/fonts/Alexandria-700.ttf'));
  await l.load();
  for (final e in <String, List<String>>{
    'Tajawal': ['assets/fonts/Tajawal-Regular.ttf', 'assets/fonts/Tajawal-Bold.ttf'],
    'Amiri': ['assets/fonts/Amiri-Regular.ttf'],
    'ArefRuqaa': ['assets/fonts/ArefRuqaa-Regular.ttf'],
    'NotoNaskhArabic': ['assets/fonts/NotoNaskhArabic-Regular.ttf'],
  }.entries) {
    final f = FontLoader(e.key);
    for (final p in e.value) {
      f.addFont(rootBundle.load(p));
    }
    await f.load();
  }
  final icons = FontLoader('MaterialIcons')
    ..addFont(Future.value(ByteData.sublistView(File(
      '${Platform.environment['HOME']}/flutter/bin/cache/artifacts/material_fonts/MaterialIcons-Regular.otf',
    ).readAsBytesSync())));
  await icons.load();
}

Widget _mark({required bool transparent, required double wordSize, String family = 'Alexandria'}) => Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.nightlight_round, size: wordSize * 0.30, color: silver),
          SizedBox(height: wordSize * 0.06),
          Text(
            'مآب',
            textDirection: TextDirection.rtl,
            style: TextStyle(
              fontFamily: family,
              fontWeight: FontWeight.w700,
              fontSize: wordSize,
              height: 1.0,
              letterSpacing: 0,
              color: silver,
            ),
          ),
        ],
      ),
    );

void main() {
  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    await _loadFonts();
  });

  Future<void> shot(WidgetTester t, String name, Color bg, double wordSize,
      {String family = 'Alexandria'}) async {
    t.view.physicalSize = const Size(1024, 1024);
    t.view.devicePixelRatio = 1.0;
    addTearDown(t.view.reset);
    await t.pumpWidget(
      Directionality(
        textDirection: TextDirection.rtl,
        child: Container(
          color: bg,
          padding: const EdgeInsets.all(185),
          child: FittedBox(
            fit: BoxFit.contain,
            child: _mark(transparent: bg == Colors.transparent, wordSize: wordSize, family: family),
          ),
        ),
      ),
    );
    await t.pump(const Duration(milliseconds: 300));
    await expectLater(find.byType(Container).first, matchesGoldenFile('icon/$name.png'));
  }

  testWidgets('أيقونة كاملة', (t) => shot(t, 'master', navy, 240));
  testWidgets('foreground شفاف', (t) => shot(t, 'foreground', Colors.transparent, 210));
  testWidgets('سطر البداية', (t) => shot(t, 'splash', Colors.transparent, 240));
}
