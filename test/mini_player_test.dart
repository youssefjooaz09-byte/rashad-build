import 'package:basair/features/quran/player.dart';
import 'package:basair/widgets/mini_player.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

/// الشريط يعيش فوق الملاح، فنتأكد أن شريط السحب والسرعة والقائمة تعمل فعلًا هناك.
void main() {
  testWidgets('شريط التشغيل: السحب والسرعة والقائمة تعمل فوق الملاح', (tester) async {
    tester.view.physicalSize = const Size(1080, 2280);
    tester.view.devicePixelRatio = 3.0;
    addTearDown(tester.view.reset);
    final c = AudioController.i;
    c.queue = const [
      AudioItem(id: 'a', title: 'سورة آل عمران', subtitle: 'قارئ', url: 'https://example.com/a.mp3'),
      AudioItem(id: 'b', title: 'سورة النساء', subtitle: 'قارئ', url: 'https://example.com/b.mp3'),
    ];
    await tester.pumpWidget(MaterialApp(
      navigatorKey: miniNavKey,
      theme: ThemeData.dark(),
      builder: (context, child) => Column(children: [Expanded(child: child!), const MiniPlayer()]),
      home: const Scaffold(body: Center(child: Text('صفحة'))),
    ));
    await tester.pump(const Duration(milliseconds: 200));
    expect(tester.takeException(), isNull);
    expect(find.byType(Slider), findsOneWidget);

    await tester.tap(find.byIcon(Icons.speed_rounded));
    await tester.pumpAndSettle();
    expect(find.byType(ListTile), findsNWidgets(6));
    await tester.tap(find.byType(ListTile).at(4));
    await tester.pumpAndSettle();
    expect(find.byType(ListTile), findsNothing);

    await tester.tap(find.text('القائمة'));
    await tester.pumpAndSettle();
    expect(find.text('سورة النساء'), findsWidgets);
    c.queue = const [];
  });
}
