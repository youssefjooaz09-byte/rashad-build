// فحص الضغط: كل زر/عنصر قابل للضغط في الشاشات الأساسية بيتداس لوحده، وأي
// استثناء أو شاشة فاضية بيتكتب في /tmp/audit/taps.log.
import 'dart:io';

import 'package:basair/core/app_state.dart';
import 'package:basair/data/content.dart';
import 'package:basair/data/extra_repo.dart';
import 'package:basair/data/qisas_repo.dart';
import 'package:basair/data/quiz_bank.dart';
import 'package:basair/data/quran_repo.dart';
import 'package:basair/data/reciters_repo.dart';
import 'package:basair/features/home/home_screen.dart';
import 'package:basair/features/library/library_screen.dart';
import 'package:basair/features/quran/quran_screen.dart';
import 'package:basair/features/quiz/quiz_screen.dart';
import 'package:basair/features/quran/reciters_screen.dart';
import 'package:basair/features/settings/settings_screen.dart';
import 'package:basair/features/worship/adhkar_screen.dart';
import 'package:basair/features/worship/prayer_screen.dart';
import 'package:basair/features/worship/tasbih_screen.dart';
import 'package:basair/shell.dart';
import 'package:basair/theme/app_theme.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:basair/data/site_daily.dart';
import 'package:shared_preferences/shared_preferences.dart';

final _log = File('/tmp/audit/taps.log');
void _rec(String s) => _log.writeAsStringSync('$s\n', mode: FileMode.append);

Future<Widget> _app(Widget home) async {
  final state = await AppState.load();
  return AppScope(
    state: state,
    child: MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light(),
      builder: (c, ch) =>
          Directionality(textDirection: TextDirection.rtl, child: ch!),
      home: home,
    ),
  );
}

final _screens = <String, Widget>{
  'home': const HomeScreen(),
  'shell': const Shell(),
  'quran': const QuranScreen(),
  'library': const LibraryScreen(),
  'settings': const SettingsScreen(),
  'adhkar': const AdhkarScreen(),
  'prayer': const PrayerScreen(),
  'tasbih': const TasbihScreen(),
  'quiz': const QuizScreen(),
  'reciters': const RecitersScreen(),
};

void main() {
  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    Directory('/tmp/audit').createSync(recursive: true);
    _log.writeAsStringSync('', mode: FileMode.write);
    SharedPreferences.setMockInitialValues(<String, Object>{});
    await QuranRepo.i.load();
    await ContentRepo.i.load();
    await ExtraRepo.i.load();
    await QisasRepo.i.load();
    await RecitersRepo.i.load();
    await QuizBank.i.load();
  });

  _screens.forEach((name, screen) {
    testWidgets('tap $name', (t) async {
      t.view.physicalSize = const Size(390, 844) * 3.0;
      t.view.devicePixelRatio = 3.0;
      addTearDown(t.view.reset);
      // عدد العناصر القابلة للضغط في الشاشة الأصلية
      SharedPreferences.setMockInitialValues(<String, Object>{});
      await t.pumpWidget(await _app(screen));
      await t.pump();
      await t.pump(const Duration(milliseconds: 300));
      while (t.takeException() != null) {}
      final finders = <Finder>[
        find.byType(IconButton),
        find.byType(ListTile),
        find.byType(FilledButton),
        find.byType(TextButton),
        find.byType(ElevatedButton),
        find.byType(InkWell),
      ];
      var total = 0;
      for (final f in finders) {
        total += f.evaluate().length;
      }
      _rec('INFO|$name|tappables=$total');
      var i = 0;
      for (final f in finders) {
        final n = f.evaluate().length;
        for (var k = 0; k < n && i < 12; k++, i++) {
          SharedPreferences.setMockInitialValues(<String, Object>{});
          await t.pumpWidget(const SizedBox.shrink());
          await t.pumpWidget(await _app(screen));
          await t.pump();
          await t.pump(const Duration(milliseconds: 500));
          while (t.takeException() != null) {}
          try {
            if (k >= f.evaluate().length) continue;
            final el = f.at(k);
            await t.tap(el, warnIfMissed: false);
            await t.pump();
            await t.pump(const Duration(milliseconds: 400));
            await t.pump(const Duration(milliseconds: 400));
          } catch (e) {
            _rec('TAPTHROW|$name|#$i|${e.toString().split('\n').first}');
            continue;
          }
          var got = false;
          for (var j = 0; j < 10; j++) {
            final e = t.takeException();
            if (e == null) break;
            got = true;
            _rec('TAPEXC|$name|#$i|${e.toString().split('\n').first}');
          }
          final empty = find.byType(Scaffold).evaluate().isEmpty;
          if (empty) _rec('TAPEMPTY|$name|#$i|no scaffold after tap');
          if (!got) _rec('OK|$name|#$i');
        }
      }
    });
  });
}
