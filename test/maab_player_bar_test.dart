// شريط المشغّل في القارئ: الزرار ظاهر دايمًا، ومن غير صوت بيفتح منتقي القارئ.
import 'package:basair/core/app_state.dart';
import 'package:basair/features/quran/mushaf_reader_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

Future<Widget> _bar({VoidCallback? onOpen}) async {
  final state = await AppState.load();
  return AppScope(
    state: state,
    child: MaterialApp(
      builder: (context, child) =>
          Directionality(textDirection: TextDirection.rtl, child: child!),
      home: Scaffold(
        body: const SizedBox.shrink(),
        bottomNavigationBar: MaabPlayerBar(onOpen: onOpen),
      ),
    ),
  );
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() => SharedPreferences.setMockInitialValues(<String, Object>{}));

  testWidgets('البار من غير صوت بيفتح منتقي القارئ', (tester) async {
    var opened = false;
    await tester.pumpWidget(await _bar(onOpen: () => opened = true));
    await tester.pump();
    expect(find.byIcon(Icons.play_arrow_rounded), findsOneWidget);
    await tester.tap(find.byIcon(Icons.play_arrow_rounded));
    await tester.pump();
    expect(opened, isTrue);
    expect(tester.takeException(), isNull);
  });

  testWidgets('من غير onOpen ومفيش صوت، الزرار مقفول', (tester) async {
    await tester.pumpWidget(await _bar());
    await tester.pump();
    final button = find.byIcon(Icons.play_arrow_rounded);
    expect(button, findsOneWidget);
    await tester.tap(button);
    await tester.pump();
    // مفيش استثناء ومفيش تغيير حالة: الزرار مقفول (Opacity ٠.٤).
    expect(tester.takeException(), isNull);
    final opacity = tester.widget<Opacity>(
      find.ancestor(of: button, matching: find.byType(Opacity)).first,
    );
    expect(opacity.opacity, lessThan(1.0));
  });
}
