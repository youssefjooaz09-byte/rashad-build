import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:basair/core/app_state.dart';
import 'package:basair/data/content.dart';
import 'package:basair/data/quran_repo.dart';
import 'package:basair/features/content/search_screen.dart';
import 'package:basair/theme/app_theme.dart';

void main() {
  testWidgets('search returns results', (t) async {
    SharedPreferences.setMockInitialValues({});
    await QuranRepo.i.load();
    await ContentRepo.i.load();
    t.view.physicalSize = const Size(1080, 2400);
    t.view.devicePixelRatio = 3.0;
    addTearDown(t.view.reset);
    final state = await AppState.load();
    await t.pumpWidget(AppScope(
      state: state,
      child: MaterialApp(
        theme: AppTheme.light(),
        builder: (c, ch) => Directionality(textDirection: TextDirection.rtl, child: ch!),
        home: const SearchScreen(),
      ),
    ));
    await t.pump();
    await t.enterText(find.byType(TextField).first, 'الرحمن');
    await t.pump(const Duration(milliseconds: 600));
    await t.pump(const Duration(milliseconds: 300));
    final texts = t.widgetList<Text>(find.byType(Text)).map((w) => w.data ?? '').toList();
    // ignore: avoid_print
    print('SEARCH_HITS ${texts.where((x) => x.contains('الرحمن')).length} of ${texts.length}');
    // ignore: avoid_print
    print('HAS_EMPTY ${texts.any((x) => x.contains('مفيش نتائج'))}');
    // ignore: avoid_print
    print('HAS_QURAN_LABEL ${texts.any((x) => x.trim() == 'القرآن')}');
  });
}
