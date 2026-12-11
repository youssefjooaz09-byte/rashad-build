import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:basair/core/app_state.dart';
import 'package:basair/data/egypt_reciters.dart';
import 'package:basair/features/quran/egypt_reciters_screen.dart';
import 'package:basair/theme/app_theme.dart';

void main() {
  final raw = File('assets/data/egypt_reciters.json').readAsStringSync();
  const channel = MethodChannel('maab/sound');

  Future<void> openTracks(WidgetTester t) async {
    final data = EgyptReciters.parse(raw);
    final r = data.firstWhere((x) => x.name == 'محمد صديق المنشاوي');
    final state = await AppState.load();
    t.view.physicalSize = const Size(1080, 2400);
    t.view.devicePixelRatio = 3.0;
    addTearDown(t.view.reset);
    await t.pumpWidget(AppScope(
      state: state,
      child: MaterialApp(
        theme: AppTheme.light(),
        builder: (c, child) =>
            Directionality(textDirection: TextDirection.rtl, child: child!),
        home: EgyptReciterTracksScreen(reciter: r),
      ),
    ));
    await t.pump(const Duration(milliseconds: 200));
  }

  void mockDevice({required int free, required String net}) {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, (call) async {
      if (call.method == 'freeBytes') return free;
      if (call.method == 'networkType') return net;
      return null;
    });
  }

  testWidgets('نزّل الكل بيعرض الحجم والمساحة قبل ما يبدأ', (t) async {
    SharedPreferences.setMockInitialValues({});
    mockDevice(free: 200 * 1024 * 1024 * 1024, net: 'wifi');
    await openTracks(t);
    expect(find.textContaining('مش محمّل:'), findsOneWidget);
    await t.tap(find.text('نزّل الكل'));
    await t.pumpAndSettle();
    expect(find.text('تنزيل كل التلاوات'), findsOneWidget);
    expect(find.textContaining('هتنزّل'), findsOneWidget);
    expect(find.textContaining('الحجم التقريبي'), findsOneWidget);
    expect(find.textContaining('المساحة الفاضية'), findsOneWidget);
    expect(find.text('ابدأ التنزيل'), findsOneWidget);
  });

  testWidgets('مساحة مش كافية: بيحذر ويمنع البدء', (t) async {
    SharedPreferences.setMockInitialValues({});
    mockDevice(free: 2 * 1024 * 1024 * 1024, net: 'mobile');
    await openTracks(t);
    await t.tap(find.text('نزّل الكل'));
    await t.pumpAndSettle();
    expect(find.textContaining('المساحة مش كافية'), findsOneWidget);
    final btn = t.widget<FilledButton>(find.widgetWithText(FilledButton, 'ابدأ التنزيل'));
    expect(btn.onPressed, isNull);
  });
}
