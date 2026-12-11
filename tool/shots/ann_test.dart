import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  for (final fam in ['Amiri', 'QuranHafs']) {
    testWidgets('ann $fam', (tester) async {
      final f = FontLoader(fam)
        ..addFont(Future.value(ByteData.sublistView(File(
                fam == 'Amiri' ? 'assets/fonts/Amiri-Regular.ttf' : 'assets/fonts/UthmanicHafs.otf')
            .readAsBytesSync())));
      await f.load();
      tester.view.physicalSize = const Size(1080, 600);
      tester.view.devicePixelRatio = 3.0;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(MaterialApp(
        home: Scaffold(
          backgroundColor: Colors.white,
          body: Center(
            child: Text('هُدًى ۖ كفروا ۞ ءامنوا ۩',
                textDirection: TextDirection.rtl,
                style: TextStyle(fontFamily: fam, fontSize: 30, color: Colors.black)),
          ),
        ),
      ));
      await tester.pump();
      await expectLater(find.byType(MaterialApp), matchesGoldenFile('ann/$fam.png'));
    });
  }
}
