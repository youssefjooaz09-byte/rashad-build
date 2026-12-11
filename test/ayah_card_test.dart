import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:basair/core/app_state.dart';
import 'package:basair/data/ayah_timing.dart';
import 'package:basair/data/quran_repo.dart';
import 'package:basair/data/reciters_repo.dart';
import 'package:basair/features/quran/ayah_player_screen.dart';
import 'package:basair/theme/app_theme.dart';

Future<void> _pump(
  WidgetTester t,
  String reciter, {
  List<AyahTiming>? timings,
}) async {
  TestWidgetsFlutterBinding.ensureInitialized();
  SharedPreferences.setMockInitialValues({});
  await t.runAsync(() async {
    await QuranRepo.i.load();
    await RecitersRepo.i.load();
  });
  final state = await t.runAsync(() => AppState.load());
  t.view.physicalSize = const Size(1080, 1920);
  t.view.devicePixelRatio = 3.0;
  addTearDown(t.view.reset);
  final pos = ValueNotifier(Duration.zero);
  addTearDown(pos.dispose);
  await t.pumpWidget(
    AppScope(
      state: state!,
      child: MaterialApp(
        theme: AppTheme.light(),
        builder: (c, ch) =>
            Directionality(textDirection: TextDirection.rtl, child: ch!),
        home: AyahPlayerScreen(
          reciter: RecitersRepo.i.byKey(reciter),
          surah: QuranRepo.i.surah(1),
          timingsOverride: timings,
          positionOverride: timings == null ? null : pos,
          durationOverride: timings == null
              ? null
              : const Duration(seconds: 60),
          showBackdrop: false,
        ),
      ),
    ),
  );
  await t.pump(const Duration(milliseconds: 300));
}

void main() {
  testWidgets('من غير توقيت: الكارت فيه نص السورة كله ومفيش تنقّل آية', (
    t,
  ) async {
    await _pump(t, 'dokali-alim-r1');
    // آخر آية في الفاتحة موجودة في الكارت، يعني النص كله معروض.
    expect(find.textContaining('﴿٧﴾'), findsOneWidget);
    expect(find.textContaining('﴿١﴾'), findsOneWidget);
    // أزرار الآية السابقة/التالية مقفولة.
    for (final tip in const ['الآية السابقة', 'الآية التالية']) {
      final b = find.byWidgetPredicate(
        (w) => w is IconButton && w.tooltip == tip,
      );
      if (b.evaluate().isEmpty) continue;
      expect(t.widget<IconButton>(b).onPressed, isNull, reason: tip);
    }
    // الرسالة بقت هادية ومفيش كلام عن نقص عند الشيخ.
    expect(find.textContaining('مش متاحة'), findsNothing);
  });

  testWidgets('بتوقيت: الكارت بيعرض الآية الجارية بس', (t) async {
    await _pump(
      t,
      'yasser-dosari',
      timings: const [AyahTiming(1, 0, 60000)],
    );
    expect(find.textContaining('﴿١﴾'), findsOneWidget);
    expect(find.textContaining('﴿٧﴾'), findsNothing);
  });
}
