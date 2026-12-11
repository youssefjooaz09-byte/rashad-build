// فحص شامل: كل شاشة بتترسم على أحجام شاشات مختلفة وفي الوضعين، وأي استثناء
// أو overflow أو سبينر بيلف على الفاضي بيتكتب في /tmp/audit/smoke.log.
import 'dart:io';

import 'package:basair/core/app_state.dart';
import 'package:basair/data/content.dart';
import 'package:basair/data/extra_repo.dart';
import 'package:basair/data/qisas_repo.dart';
import 'package:basair/data/quran_repo.dart';
import 'package:basair/data/quiz_bank.dart';
import 'package:basair/data/reciters_repo.dart';
import 'package:basair/features/act/act_screens.dart';
import 'package:basair/features/circles/circles_screens.dart';
import 'package:basair/features/content/achievements_screen.dart';
import 'package:basair/features/content/fatwa_screen.dart';
import 'package:basair/features/content/favourites_screen.dart';
import 'package:basair/features/content/fiqh_screen.dart';
import 'package:basair/features/content/glossary_screen.dart';
import 'package:basair/features/content/names_screen.dart';
import 'package:basair/features/content/new_muslim_screen.dart';
import 'package:basair/features/content/sahaba_screen.dart';
import 'package:basair/features/content/search_screen.dart';
import 'package:basair/features/content/sirah_screen.dart';
import 'package:basair/features/content/topics_screen.dart';
import 'package:basair/features/hadith/hadith_screen.dart';
import 'package:basair/features/hadith/tafsir_screen.dart';
import 'package:basair/features/home/home_screen.dart';
import 'package:basair/features/home/sections_overview_screen.dart';
import 'package:basair/features/library/library_screen.dart';
import 'package:basair/features/live/live_screen.dart';
import 'package:basair/features/media/ibtihalat_screen.dart';
import 'package:basair/features/media/majalis_screen.dart';
import 'package:basair/features/media/stories_screen.dart';
import 'package:basair/features/media/videos_screen.dart';
import 'package:basair/features/more/all_sections_screen.dart';
import 'package:basair/features/more/more_screens.dart';
import 'package:basair/features/qisas/qisas_kitab_screen.dart';
import 'package:basair/features/qisas/qisas_screen.dart' show QisasAudioScreen;
import 'package:basair/features/quiz/quiz_screen.dart';
import 'package:basair/features/quran/ayah_card_screen.dart';
import 'package:basair/features/quran/quran_screen.dart';
import 'package:basair/features/quran/quran_search_screen.dart';
import 'package:basair/features/quran/reciters_screen.dart';
import 'package:basair/features/quran/site_reader_screen.dart';
import 'package:basair/features/quran/surah_screen.dart';
import 'package:basair/features/ramadan/ramadan_screen.dart';
import 'package:basair/features/settings/reminders_screen.dart';
import 'package:basair/features/settings/settings_screen.dart';
import 'package:basair/features/settings/sources_screen.dart';
import 'package:basair/features/settings/storage_screen.dart';
import 'package:basair/features/tajweed/tajweed_screen.dart';
import 'package:basair/features/worship/adhkar_screen.dart';
import 'package:basair/features/worship/duas_screen.dart';
import 'package:basair/features/worship/hijri_screen.dart';
import 'package:basair/features/worship/place_picker.dart';
import 'package:basair/features/worship/prayer_screen.dart';
import 'package:basair/features/worship/prayer_settings_screen.dart';
import 'package:basair/features/worship/qibla_screen.dart';
import 'package:basair/features/worship/tasbih_screen.dart';
import 'package:basair/shell.dart';
import 'package:basair/theme/app_theme.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:basair/data/site_daily.dart';
import 'package:shared_preferences/shared_preferences.dart';

final _log = File('/tmp/audit/smoke.log');

void _rec(String s) => _log.writeAsStringSync('$s\n', mode: FileMode.append);

Future<Widget> _app(Widget home, {required bool dark, double scale = 1.0}) async {
  final state = await AppState.load();
  return AppScope(
    state: state,
    child: MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: dark ? AppTheme.dark() : AppTheme.light(),
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(context).copyWith(textScaler: TextScaler.linear(scale)),
        child: Directionality(textDirection: TextDirection.rtl, child: child!),
      ),
      home: home,
    ),
  );
}

final _screens = <String, Widget>{
  'home': const HomeScreen(),
  'shell': const Shell(),
  'overview': const SectionsOverviewScreen(),
  'all sections': const AllSectionsScreen(),
  'settings': const SettingsScreen(),
  'library': const LibraryScreen(),
  'hadith': const HadithScreen(),
  'tafsir': const TafsirScreen(),
  'names': const NamesScreen(),
  'glossary': const GlossaryScreen(),
  'qisas kitab': const QisasKitabScreen(),
  'qisas audio': const QisasAudioScreen(),
  'sahaba': const SahabaScreen(),
  'quiz': const QuizScreen(),
  'stories': const StoriesScreen(),
  'majalis': const MajalisScreen(),
  'videos': const VideosScreen(),
  'ibtihalat': const IbtihalatScreen(),
  'ramadan': const RamadanScreen(),
  'achievements': const AchievementsScreen(),
  'reminders': const RemindersScreen(),
  'sources': const SourcesScreen(),
  'storage': const StorageScreen(),
  'scholars': const ScholarsScreen(),
  'lessons': const LessonsScreen(),
  'khatm': const KhatmScreen(),
  'wird': const WirdScreen(),
  'journal': const JournalScreen(),
  'cards': const CardsScreen(),
  'shelf': const ShelfScreen(),
  'contact': const ContactScreen(),
  'share': const ShareScreen(),
  'fatwa': const FatwaScreen(),
  'fiqh': const FiqhScreen(
    title: 'فقه العبادات',
    needles: <String>['الطهارة', 'الصلاة'],
    intro: 'أبواب الطهارة والصلاة.',
  ),
  'sirah': const SeerahScreen(),
  'new muslim': const NewMuslimScreen(),
  'topics': const TopicsScreen(),
  'tajweed': const TajweedScreen(),
  'adhkar': const AdhkarScreen(),
  'duas': const DuasScreen(),
  'prayer': const PrayerScreen(),
  'prayer settings': const PrayerSettingsScreen(),
  'place picker': const PlacePickerScreen(),
  'qibla': const QiblaScreen(),
  'tasbih': const TasbihScreen(),
  'hijri': const HijriScreen(),
  'reciters': const RecitersScreen(),
  'radio': const RadioScreen(),
  'search': const SearchScreen(),
  'quran search': const QuranSearchScreen(),
  'favourites': const FavouritesScreen(),
  'live': const LiveScreen(),
  'quran': const QuranScreen(),
  'surah': const SurahScreen(surahNumber: 2),
  'site index': const SiteQuranIndexScreen(),
  'site reader': const SiteSurahReaderScreen(surah: 2),
  'ayah card': const AyahCardScreen(surah: 2, ayah: 255),
  'mosques': const MosquesScreen(),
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
    await SahabaData.load();
    await SiteDaily.i.load();
    await QisasRepo.i.load();
    await RecitersRepo.i.load();
    await QuizBank.i.load();
  });

  final sizes = <({String name, Size size, double scale})>[
    (name: 'small320', size: const Size(320, 568), scale: 1.0),
    (name: 'phone390', size: const Size(390, 844), scale: 1.0),
    (name: 'tablet800', size: const Size(800, 1280), scale: 1.0),
    (name: 'bigfont390', size: const Size(390, 844), scale: 1.35),
  ];

  for (final dark in <bool>[false, true]) {
    for (final s in sizes) {
      final sname = s.name;
      final size = s.size;
      _screens.forEach((name, screen) {
        testWidgets('$name $sname ${dark ? 'dark' : 'light'}', (t) async {
          t.view.physicalSize = size * 3.0;
          t.view.devicePixelRatio = 3.0;
          addTearDown(t.view.reset);
          final errs = <String>[];
          try {
            await t.pumpWidget(await _app(screen, dark: dark, scale: s.scale));
            await t.pump();
            await t.pump(const Duration(milliseconds: 400));
            await t.pump(const Duration(milliseconds: 400));
          } catch (e) {
            errs.add('THROW ${e.toString().split('\n').first}');
          }
          for (var i = 0; i < 12; i++) {
            final e = t.takeException();
            if (e == null) break;
            final s = e.toString().split('\n').first;
            errs.add('EXC $s');
          }
          final spinner =
              find.byType(CircularProgressIndicator).evaluate().isNotEmpty;
          for (final e in errs) {
            _rec('AUDIT|$name|$sname|${dark ? 'dark' : 'light'}|$e');
          }
          if (spinner && errs.isEmpty) {
            _rec('AUDIT|$name|$sname|${dark ? 'dark' : 'light'}|SPINNER');
          }
        });
      });
    }
  }
}
