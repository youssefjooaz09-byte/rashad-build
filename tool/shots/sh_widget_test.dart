import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:basair/core/app_state.dart';
import 'package:basair/features/content/site_sheikhs_screen.dart';
import 'package:basair/theme/maab_theme.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(() => SharedPreferences.setMockInitialValues({}));
  testWidgets('sheikhs screen shows cards', (t) async {
    t.view.physicalSize = const Size(390, 1400) * 2;
    t.view.devicePixelRatio = 2;
    addTearDown(t.view.reset);
    final state = await AppState.load();
    await t.pumpWidget(MaterialApp(
      theme: MaabTheme.light(),
      home: const SiteSheikhsScreen(),
    ));
    await t.pumpAndSettle();
    await t.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 200)));
    await t.pumpAndSettle();
    // ignore: avoid_print
    print('cards found: ${find.textContaining('سلسلة (').evaluate().length}');
    // ignore: avoid_print
    print('huwayni found: ${find.textContaining('الحويني').evaluate().length}');
    // ignore: avoid_print
    print('state ok ${state.hashCode}');
  });
}
