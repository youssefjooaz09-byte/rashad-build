import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:basair/core/app_state.dart';
import 'package:basair/data/quran_repo.dart';
import 'package:basair/features/quran/tasmee_screen.dart';
import 'package:basair/theme/app_theme.dart';

void main() {
  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    await QuranRepo.i.load();
  });

  testWidgets('تسميع الحفظ: الشاشة بتفتح وبتعرض الآية والزرار', (tester) async {
    SharedPreferences.setMockInitialValues({});
    final state = await AppState.load();

    await tester.pumpWidget(AppScope(
      state: state,
      child: MaterialApp(
        theme: AppTheme.light(),
        builder: (context, child) =>
            Directionality(textDirection: TextDirection.rtl, child: child!),
        home: const TasmeeScreen(),
      ),
    ));
    await tester.pump(const Duration(milliseconds: 300));

    expect(find.text('ابدأ التسميع'), findsOneWidget);
    expect(find.text('حسبها بنفسك'), findsOneWidget);
  });

  testWidgets('تسميع الحفظ: التعليم اليدوي بيسجل من غير ميكروفون', (tester) async {
    SharedPreferences.setMockInitialValues({});
    final state = await AppState.load();

    await tester.pumpWidget(AppScope(
      state: state,
      child: MaterialApp(
        theme: AppTheme.light(),
        builder: (context, child) =>
            Directionality(textDirection: TextDirection.rtl, child: child!),
        home: const TasmeeScreen(),
      ),
    ));
    await tester.pump(const Duration(milliseconds: 300));

    await tester.tap(find.text('تمام'));
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text('اتسجلت: تمام'), findsOneWidget);
    expect(state.tasmeeScore('1:1'), 100);
  });
}
