import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:basair/core/app_state.dart';
import 'package:basair/features/content/site_sheikhs_screen.dart';
import 'package:basair/theme/maab_theme.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(() => SharedPreferences.setMockInitialValues({}));
  testWidgets('adwy card', (t) async {
    t.view.physicalSize = const Size(390, 844) * 2;
    t.view.devicePixelRatio = 2;
    addTearDown(t.view.reset);
    await AppState.load();
    await t.pumpWidget(MaterialApp(theme: MaabTheme.light(), home: const SiteSheikhsScreen()));
    for (var i = 0; i < 4; i++) {
      await t.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 150)));
      await t.pumpAndSettle();
    }
    final target = find.text('الشيخ مصطفى العدوي');
    // ignore: avoid_print
    print('adwy card found: ${target.evaluate().length}');
    await t.scrollUntilVisible(target, 300, scrollable: find.byType(Scrollable).first);
    await t.pumpAndSettle();
    // ignore: avoid_print
    print('series chips: ${find.textContaining('١٠٠+').evaluate().length}');
    await expectLater(find.byType(MaterialApp), matchesGoldenFile('maab/adwy_card.png'));
  });
}
