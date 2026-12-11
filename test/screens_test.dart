import 'package:basair/core/app_state.dart';
import 'package:basair/data/content.dart';
import 'package:basair/data/extra_repo.dart';
import 'package:basair/data/quran_repo.dart';
import 'package:basair/features/content/achievements_screen.dart';
import 'package:basair/features/content/glossary_screen.dart';
import 'package:basair/features/content/names_screen.dart';
import 'package:basair/features/content/sahaba_screen.dart';
import 'package:basair/features/qisas/qisas_kitab_screen.dart';
import 'package:basair/features/hadith/hadith_screen.dart';
import 'package:basair/features/hadith/tafsir_screen.dart';
import 'package:basair/features/library/library_screen.dart';
import 'package:basair/features/media/majalis_screen.dart';
import 'package:basair/features/media/stories_screen.dart';
import 'package:basair/features/quiz/quiz_screen.dart';
import 'package:basair/features/ramadan/ramadan_screen.dart';
import 'package:basair/features/settings/reminders_screen.dart';
import 'package:basair/features/act/act_screens.dart';
import 'package:basair/features/circles/circles_screens.dart';
import 'package:basair/features/more/all_sections_screen.dart';
import 'package:basair/features/more/more_screens.dart';
import 'package:basair/theme/app_theme.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:basair/data/site_daily.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:basair/data/live_streams.dart';
import 'package:basair/features/live/live_screen.dart';

Future<Widget> _app(Widget home) async {
  SharedPreferences.setMockInitialValues(<String, Object>{});
  final state = await AppState.load();
  return AppScope(
    state: state,
    child: MaterialApp(
      theme: AppTheme.dark(),
      debugShowCheckedModeBanner: false,
      home: home,
    ),
  );
}

void main() {
  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    await QuranRepo.i.load();
    await ContentRepo.i.load();
    await ExtraRepo.i.load();
    await SahabaData.load();
    await SiteDaily.i.load();
  });

  final screens = <String, Widget>{
    'library hub': const LibraryScreen(),
    'hadith books': const HadithScreen(),
    'tafsir list': const TafsirScreen(),
    'names': const NamesScreen(),
    'glossary': const GlossaryScreen(),
    'qisas ibn kathir': const QisasKitabScreen(),
    'sahaba': const SahabaScreen(),
    'quiz': const QuizScreen(),
    'stories': const StoriesScreen(),
    'majalis': const MajalisScreen(),
    'ramadan': const RamadanScreen(),
    'achievements': const AchievementsScreen(),
    'reminders': const RemindersScreen(),
    'scholars': const ScholarsScreen(),
    'sheikh lessons': const LessonsScreen(),
    'khatm': const KhatmScreen(),
    'wird': const WirdScreen(),
    'journal': const JournalScreen(),
    'cards': const CardsScreen(),
    'shelf': const ShelfScreen(),
    'contact': const ContactScreen(),
    'share': const ShareScreen(),
    'all sections': const AllSectionsScreen(),
  };

  screens.forEach((name, screen) {
    testWidgets('$name builds', (tester) async {
      await tester.pumpWidget(await _app(screen));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    });
  });

  testWidgets('opening a hadith book shows its chapters', (tester) async {
    await tester.pumpWidget(await _app(const HadithScreen()));
    await tester.pumpAndSettle();
    await tester.tap(find.text('صحيح البخاري'));
    await tester.pumpAndSettle();
    expect(find.text('بدء الوحي'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('a hadith chapter renders its hadiths', (tester) async {
    final book = ContentRepo.i.books.first;
    await tester.pumpWidget(await _app(HadithBookScreen(book: book)));
    await tester.pumpAndSettle();
    await tester.tap(find.text(book.chapters.first.t));
    await tester.pumpAndSettle();
    expect(find.byType(CircularProgressIndicator), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('live section lists the two mosques and names the source', (t) async {
    await t.pumpWidget(await _app(const LiveScreen()));
    await t.pumpAndSettle();
    expect(find.text('المسجد الحرام'), findsOneWidget);
    expect(find.text('المسجد النبوي'), findsOneWidget);
    expect(find.textContaining('مصدر خارجي'), findsOneWidget);
  });

  testWidgets('live player degrades to a message and a retry, not a dead spinner',
      (t) async {
    // من غير بلوجن فيديو في الاختبار، الفتح بيفشل — وده بالظبط اللي بنختبره:
    // المستخدم لازم يشوف كلام وزر «حاول تاني».
    await t.pumpWidget(await _app(LivePlayerScreen(stream: kLiveStreams.first)));
    await t.pump();
    await t.pump(const Duration(milliseconds: 400));
    expect(find.textContaining('نوصل للبث'), findsOneWidget);
    // زرار إعادة المحاولة واحد بس، تحت الكادر مش جواه.
    expect(find.text('إعادة المحاولة'), findsOneWidget);
    expect(find.text('حاول تاني'), findsNothing);
  });
}
