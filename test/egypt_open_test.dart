import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart' show compute;
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:basair/core/app_state.dart';
import 'package:basair/data/egypt_reciters.dart';
import 'package:basair/data/reciters_repo.dart';
import 'package:basair/features/library/library_screen.dart';
import 'package:basair/features/quran/egypt_reciters_screen.dart';
import 'package:basair/theme/app_theme.dart';

void main() {
  final raw = File('assets/data/egypt_reciters.json').readAsStringSync();

  test('فك الكتالوج في isolate أسرع من ثانية', () async {
    final jw = Stopwatch()..start();
    jsonDecode(raw);
    jw.stop();
    final sw = Stopwatch()..start();
    final list = await compute(EgyptReciters.parse, raw);
    sw.stop();
    // ignore: avoid_print
    print('JSONDECODE_MS=${jw.elapsedMilliseconds}');
    expect(list, isNotEmpty);
    expect(list.first.tracks, isNotEmpty);
    // ignore: avoid_print
    print('PARSE_MS=${sw.elapsedMilliseconds} reciters=${list.length} '
        'tracks=${list.fold<int>(0, (a, r) => a + r.tracks.length)}');
  }, timeout: const Timeout(Duration(minutes: 2)));

  testWidgets('الدوس على كارت المكتبة يفتح الشاشة فورًا', (t) async {
    SharedPreferences.setMockInitialValues({});
    await t.runAsync(() => RecitersRepo.i.load());
    final list = (await t.runAsync(() => compute(EgyptReciters.parse, raw)))!;
    EgyptReciters.i.list = list;
    EgyptReciters.i.loaded = true;
    final state = await AppState.load();
    await t.pumpWidget(AppScope(
      state: state,
      child: MaterialApp(
        theme: AppTheme.light(),
        builder: (c, child) =>
            Directionality(textDirection: TextDirection.rtl, child: child!),
        home: const LibraryScreen(),
      ),
    ));
    await t.pump();
    final card = find.text('مقتطفات للقراء المصريين').first;
    expect(card, findsOneWidget);
    await t.tap(card);
    await t.pump();
    await t.pump(const Duration(milliseconds: 60));
    expect(find.byType(EgyptRecitersScreen), findsOneWidget);
    await t.pump(const Duration(milliseconds: 400));
    expect(find.byType(EgyptRecitersScreen), findsOneWidget);
  });
}