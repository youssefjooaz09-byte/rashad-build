import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    for (final e in <String, List<String>>{
      'Amiri': ['assets/fonts/Amiri-Regular.ttf'],
      'QuranMushaf': ['assets/fonts/AmiriQuran.ttf'],
    }.entries) {
      final l = FontLoader(e.key);
      for (final f in e.value) {
        l.addFont(Future.value(ByteData.sublistView(File(f).readAsBytesSync())));
      }
      await l.load();
    }
  });

  testWidgets('verse text variants', (t) async {
    t.view.physicalSize = const Size(400, 700) * 2;
    t.view.devicePixelRatio = 2;
    addTearDown(t.view.reset);
    Widget line(String s, String? fam, {double? h, TextDecoration? dec}) => Padding(
          padding: const EdgeInsets.all(8),
          child: Text(s,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontFamily: fam,
                fontSize: 18,
                height: h,
                decoration: dec,
                color: Colors.white,
              )),
        );
    await t.pumpWidget(Directionality(
      textDirection: TextDirection.rtl,
      child: MaterialApp(
        debugShowCheckedModeBanner: false,
        home: ColoredBox(
          color: const Color(0xFF0E1A2B),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              line('بسم الله الرحمن الرحيم ١', 'Amiri', h: 1.9),
              line('بسم الله الرحمن الرحيم ١', 'Amiri'),
              line('بسم الله الرحمن الرحيم ١', 'Amiri', h: 1.9, dec: TextDecoration.none),
            ],
          ),
        ),
      ),
    ));
    await expectLater(
        find.byType(MaterialApp), matchesGoldenFile('maab/wp_text_variants.png'));
  });
}
