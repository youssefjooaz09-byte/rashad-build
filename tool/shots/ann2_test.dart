import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('marks hafs', (tester) async {
    final f = FontLoader('QH')
      ..addFont(Future.value(ByteData.sublistView(
          File('assets/fonts/UthmanicHafs.otf').readAsBytesSync())));
    await f.load();
    tester.view.physicalSize = const Size(1080, 900);
    tester.view.devicePixelRatio = 3.0;
    addTearDown(tester.view.reset);
    const marks = '\u06D6 \u06D7 \u06D8 \u06D9 \u06DA \u06DB \u06DC \u06DD \u06DE \u06DF \u06E0 \u06E9 \u06ED';
    await tester.pumpWidget(MaterialApp(
      home: Scaffold(
        backgroundColor: Colors.white,
        body: Center(
          child: Text('ا $marks ا',
              textDirection: TextDirection.rtl,
              textAlign: TextAlign.center,
              style: const TextStyle(fontFamily: 'QH', fontSize: 40, color: Colors.black)),
        ),
      ),
    ));
    await tester.pump();
    await expectLater(find.byType(MaterialApp), matchesGoldenFile('ann/marks_hafs.png'));
  });
}
