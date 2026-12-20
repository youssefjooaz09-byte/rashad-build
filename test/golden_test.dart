@Tags(['golden'])
library;

import 'package:basair/core/app_state.dart';
import 'package:basair/core/clock.dart';
import 'package:basair/data/quran_repo.dart';
import 'package:basair/features/hadith/hadith_screen.dart';
import 'package:basair/features/library/library_screen.dart';
import 'package:basair/features/qisas/qisas_screen.dart';
import 'package:basair/data/qisas_repo.dart';
import 'package:basair/features/quiz/quiz_screen.dart';
import 'package:basair/features/more/all_sections_screen.dart';
import 'package:basair/features/more/more_screens.dart';
import 'package:basair/features/settings/settings_screen.dart';
import 'package:basair/features/settings/reminders_screen.dart';
import 'package:basair/features/quran/surah_screen.dart';
import 'package:basair/shell.dart';
import 'package:basair/features/worship/muezzin_screen.dart';
import 'package:basair/features/quran/reciters_screen.dart';
import 'package:basair/features/quran/ayah_player_screen.dart';
import 'package:basair/data/reciters_repo.dart';
import 'package:basair/data/ayah_timing.dart';
import 'package:basair/data/ayah_audio.dart';
import 'package:basair/features/quran/player.dart';
import 'package:basair/widgets/mini_player.dart';
import 'package:basair/features/worship/adhan_screen.dart';
import 'package:basair/features/worship/prayer_screen.dart';
import 'package:basair/features/worship/prayer_settings_screen.dart';
import 'package:basair/features/worship/place_picker.dart';
import 'package:basair/data/content.dart';
import 'package:basair/data/extra_repo.dart';
import 'package:basair/data/remote_lessons.dart';
import 'package:basair/features/circles/circles_screens.dart';
import 'package:basair/data/daily.dart';
import 'package:basair/theme/app_theme.dart';

import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Loads the bundled fonts so the render shows real Arabic shaping.
Future<void> _loadFonts() async {
  final icons = FontLoader('MaterialIcons')
    ..addFont(
      Future.value(
        ByteData.sublistView(
          File(
            '/home/sandbox/flutter/bin/cache/artifacts/material_fonts/MaterialIcons-Regular.otf',
          ).readAsBytesSync(),
        ),
      ),
    );
  await icons.load();
  final symbolsDir = Directory('/home/sandbox/.pub-cache/hosted/pub.dev')
      .listSync()
      .whereType<Directory>()
      .firstWhere((d) => d.path.contains('material_symbols_icons'));
  final symbols = FontLoader(
    'packages/material_symbols_icons/MaterialSymbolsOutlined',
  )..addFont(
      Future.value(
        ByteData.sublistView(
          File(
            '${symbolsDir.path}/lib/fonts/MaterialSymbolsOutlined.ttf',
          ).readAsBytesSync(),
        ),
      ),
    );
  await symbols.load();
  for (final entry in <String, List<String>>{
    'ArefRuqaa': ['assets/fonts/ArefRuqaa-Regular.ttf'],
    'Amiri': ['assets/fonts/Amiri-Regular.ttf', 'assets/fonts/Amiri-Bold.ttf'],
    'QuranMushaf': ['assets/fonts/AmiriQuran.ttf'],
    'Tajawal': [
      'assets/fonts/Tajawal-Regular.ttf',
      'assets/fonts/Tajawal-Medium.ttf',
      'assets/fonts/Tajawal-Bold.ttf',
    ],
  }.entries) {
    final loader = FontLoader(entry.key);
    for (final path in entry.value) {
      loader.addFont(rootBundle.load(path));
    }
    await loader.load();
  }
}

Future<Widget> _app(
  Widget home, {
  bool dark = true,
  Map<String, Object> seed = const {},
}) async {
  SharedPreferences.setMockInitialValues(seed);
  final state = await AppState.load();
  return AppScope(
    state: state,
    child: MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: dark ? AppTheme.dark() : AppTheme.light(),
      builder: (context, child) =>
          Directionality(textDirection: TextDirection.rtl, child: child!),
      home: home,
    ),
  );
}

void main() {
  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    // وقت ثابت حتى لا تتغير لقطة الرئيسية مع تغيّر الصلاة القادمة.
    appNow = () => DateTime(2026, 12, 5, 21, 0);
    await QuranRepo.i.load();
    await ContentRepo.i.load();
    await Daily.i.load();
    await _loadFonts();
  });

  // الساعة العامة للاختبارات اللي بعد الملف ده.
  tearDownAll(() => appNow = DateTime.now);

  testWidgets('mushaf reading screen', (tester) async {
    tester.view.physicalSize = const Size(1080, 2280);
    tester.view.devicePixelRatio = 3.0;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      await _app(const SurahScreen(surahNumber: 2, initialAyah: 255)),
    );
    await tester.pumpAndSettle();

    await expectLater(
      find.byType(SurahScreen),
      matchesGoldenFile('golden/mushaf_surah2.png'),
    );
  });

  testWidgets('home', (tester) async {
    tester.view.physicalSize = const Size(1080, 3000);
    tester.view.devicePixelRatio = 3.0;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      await _app(const Shell(), seed: {'lastSurah': 2, 'lastAyah': 255}),
    );
    await tester.runAsync(() async {
      final ctx = tester.element(find.byType(Shell));
      await precacheImage(const AssetImage('assets/img/logo_green.png'), ctx);
    });
    await tester.pump(const Duration(seconds: 1));
    await expectLater(find.byType(Shell), matchesGoldenFile('golden/home.png'));
  });

  testWidgets('sheikh lessons', (tester) async {
    await tester.runAsync(() => ExtraRepo.i.load());
    // التطبيق بقى فيه شيوخ أكتر من التلاتة الأصليين؛ المهم إنهم لسه موجودين.
    expect(
      ExtraRepo.i.lessonAuthors.toSet(),
      containsAll({'الشيخ أمجد سمير', 'الشيخ سمير مصطفى', 'الشيخ محمد الغليظ'}),
    );
    tester.view.physicalSize = const Size(1080, 2280);
    tester.view.devicePixelRatio = 3.0;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(await _app(const LessonsScreen()));
    await tester.pumpAndSettle();
    await expectLater(
      find.byType(LessonsScreen),
      matchesGoldenFile('golden/lessons.png'),
    );
  });

  testWidgets('sheikh lessons from the site', (tester) async {
    await tester.runAsync(() => ExtraRepo.i.load());
    // بيانات حقيقية من ملفات الموقع (نسخة محفوظة في test/fixtures).
    final body = File('test/fixtures/sheikhs-huwayni.js').readAsStringSync();
    final parsed = RemoteLessons.parseSheikh(body)!;
    expect(parsed.$2.length, 29);
    RemoteLessons.i.sheikhs = [
      RemoteSheikh(
        key: 'huwayni',
        name: parsed.$1,
        series: parsed.$2,
        otherChunks: 8,
        total: 4350,
      ),
    ];
    addTearDown(() => RemoteLessons.i.sheikhs = const []);
    tester.view.physicalSize = const Size(1080, 2280);
    tester.view.devicePixelRatio = 3.0;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(await _app(const LessonsScreen()));
    await tester.pumpAndSettle();
    // دروس الموقع تظهر كصفوف في أول القائمة من غير أي تمرير.
    expect(find.text('دروس من الموقع'), findsOneWidget);
    expect(find.text(parsed.$1), findsOneWidget);
    await expectLater(
      find.byType(LessonsScreen),
      matchesGoldenFile('golden/lessons_site.png'),
    );
    await tester.tap(find.text(parsed.$1));
    await tester.pumpAndSettle();
    expect(find.text(parsed.$2.first.title), findsOneWidget);
    await expectLater(
      find.byType(Scaffold).last,
      matchesGoldenFile('golden/lessons_sheikh.png'),
    );
  });

  testWidgets('sheikh chunk folders', (tester) async {
    await tester.runAsync(() => ExtraRepo.i.load());
    final parsed = RemoteLessons.parseSheikh(
      File('test/fixtures/sheikhs-huwayni.js').readAsStringSync(),
    )!;
    RemoteLessons.i.sheikhs = [
      RemoteSheikh(
        key: 'huwayni',
        name: parsed.$1,
        series: parsed.$2,
        otherChunks: 8,
        total: 4350,
      ),
    ];
    addTearDown(() => RemoteLessons.i.sheikhs = const []);
    tester.view.physicalSize = const Size(1080, 2280);
    tester.view.devicePixelRatio = 3.0;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(await _app(const LessonsScreen()));
    await tester.pumpAndSettle();
    await tester.tap(find.text(parsed.$1));
    await tester.pumpAndSettle();
    final seriesList = find.byType(ListView).last;
    for (
      var i = 0;
      i < 15 && find.text('فيديوهات أخرى ٨').evaluate().isEmpty;
      i++
    ) {
      await tester.drag(seriesList, const Offset(0, -600));
      await tester.pumpAndSettle();
    }
    expect(find.text('فيديوهات أخرى ٨'), findsOneWidget);
    await expectLater(
      find.byType(Scaffold).last,
      matchesGoldenFile('golden/lessons_sheikh_chunks.png'),
    );
  });

  testWidgets('lessons offline message', (tester) async {
    await tester.runAsync(() => ExtraRepo.i.load());
    // الجلب فشل (زي ما بيحصل من غير نت): لازم تظهر رسالة وإعادة محاولة.
    RemoteLessons.debugRefreshOverride = () async {};
    addTearDown(() => RemoteLessons.debugRefreshOverride = null);
    tester.view.physicalSize = const Size(1080, 2280);
    tester.view.devicePixelRatio = 3.0;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(await _app(const LessonsScreen()));
    await tester.pumpAndSettle();
    expect(find.text('إعادة المحاولة'), findsOneWidget);
    expect(find.text('دروس من الموقع'), findsNothing);
    await expectLater(
      find.byType(LessonsScreen),
      matchesGoldenFile('golden/lessons_offline.png'),
    );
  });

  testWidgets('sources section is present', (tester) async {
    tester.view.physicalSize = const Size(1080, 2280);
    tester.view.devicePixelRatio = 3.0;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(await _app(const SettingsScreen()));
    await tester.pumpAndSettle();
    await expectLater(
      find.byType(SettingsScreen),
      matchesGoldenFile('golden/settings.png'),
    );
    await tester.pumpWidget(await _app(const AllSectionsScreen()));
    await tester.pumpAndSettle();
    expect(find.text('المصادر'), findsWidgets);
    await expectLater(
      find.byType(AllSectionsScreen),
      matchesGoldenFile('golden/all_sections.png'),
    );
  });

  testWidgets('adhan sources and licences', (tester) async {
    tester.view.physicalSize = const Size(1080, 2280);
    tester.view.devicePixelRatio = 3.0;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(await _app(const AdhanScreen()));
    await tester.pumpAndSettle();
    final list = find.byType(ListView).first;
    for (
      var i = 0;
      i < 8 && find.text('مصادر الأصوات وتراخيصها').evaluate().isEmpty;
      i++
    ) {
      await tester.drag(list, const Offset(0, -500));
      await tester.pumpAndSettle();
    }
    await tester.tap(find.text('مصادر الأصوات وتراخيصها'));
    await tester.pumpAndSettle();
    await tester.dragUntilVisible(
      find.textContaining('ويكيميديا كومنز'),
      list,
      const Offset(0, -300),
    );
    await tester.pumpAndSettle();
    expect(find.textContaining('ويكيميديا كومنز'), findsWidgets);
    await expectLater(
      find.byType(AdhanScreen),
      matchesGoldenFile('golden/adhan_sources.png'),
    );
  });

  testWidgets('settings privacy link', (tester) async {
    tester.view.physicalSize = const Size(1080, 2280);
    tester.view.devicePixelRatio = 3.0;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(await _app(const SettingsScreen()));
    await tester.pumpAndSettle();
    final list = find.byType(Scrollable).first;
    for (
      var i = 0;
      i < 10 && find.text('سياسة الخصوصية').evaluate().isEmpty;
      i++
    ) {
      await tester.drag(list, const Offset(0, -600));
      await tester.pumpAndSettle();
    }
    expect(find.text('سياسة الخصوصية'), findsOneWidget);
    await tester.ensureVisible(find.text('سياسة الخصوصية'));
    await tester.pumpAndSettle();
    await expectLater(
      find.byType(SettingsScreen),
      matchesGoldenFile('golden/settings_privacy.png'),
    );
  });

  testWidgets('contact screen is facebook only', (tester) async {
    tester.view.physicalSize = const Size(1080, 2280);
    tester.view.devicePixelRatio = 3.0;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(await _app(const ContactScreen()));
    await tester.pumpAndSettle();
    expect(find.text('صفحة فيسبوك'), findsOneWidget);
    expect(find.text('محادثة واتساب'), findsNothing);
    expect(find.text('إبلاغ عن خطأ'), findsNothing);
    await expectLater(
      find.byType(ContactScreen),
      matchesGoldenFile('golden/contact.png'),
    );
  });

  testWidgets('library hub', (tester) async {
    tester.view.physicalSize = const Size(1080, 2280);
    tester.view.devicePixelRatio = 3.0;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(await _app(const LibraryScreen()));
    await tester.pumpAndSettle();
    await expectLater(
      find.byType(LibraryScreen),
      matchesGoldenFile('golden/library.png'),
    );
  });

  testWidgets('qisas stories list', (tester) async {
    await tester.runAsync(() => QisasRepo.i.load());
    tester.view.physicalSize = const Size(1080, 2280);
    tester.view.devicePixelRatio = 3.0;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(await _app(const QisasAudioScreen()));
    await tester.pumpAndSettle();
    await expectLater(
      find.byType(QisasAudioScreen),
      matchesGoldenFile('golden/qisas.png'),
    );
  });

  testWidgets('hadith chapter', (tester) async {
    tester.view.physicalSize = const Size(1080, 2280);
    tester.view.devicePixelRatio = 3.0;
    addTearDown(tester.view.reset);
    final book = ContentRepo.i.books.first;
    await tester.pumpWidget(
      await _app(HadithChapterScreen(book: book, chapter: book.chapters.first)),
    );
    await tester.pumpAndSettle();
    await expectLater(
      find.byType(HadithChapterScreen),
      matchesGoldenFile('golden/hadith.png'),
    );
  });

  testWidgets('quiz', (tester) async {
    tester.view.physicalSize = const Size(1080, 2280);
    tester.view.devicePixelRatio = 3.0;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(await _app(const QuizScreen()));
    await tester.pumpAndSettle();
    await expectLater(
      find.byType(QuizScreen),
      matchesGoldenFile('golden/quiz.png'),
    );
  });

  testWidgets('reminders', (tester) async {
    tester.view.physicalSize = const Size(1080, 2280);
    tester.view.devicePixelRatio = 3.0;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(await _app(const RemindersScreen()));
    await tester.pumpAndSettle();
    await expectLater(
      find.byType(RemindersScreen),
      matchesGoldenFile('golden/reminders.png'),
    );
  });

  testWidgets('surah boundary', (tester) async {
    tester.view.physicalSize = const Size(1080, 2280);
    tester.view.devicePixelRatio = 3.0;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(await _app(const SurahScreen(surahNumber: 113)));
    await tester.pumpAndSettle();
    for (var i = 0; i < 3; i++) {
      await tester.drag(find.byType(Scrollable), const Offset(0, -260));
      await tester.pumpAndSettle();
    }

    await expectLater(
      find.byType(SurahScreen),
      matchesGoldenFile('golden/mushaf_boundary.png'),
    );
  });

  for (final c in <(String, Widget Function())>[
    ('prayer', () => const PrayerScreen()),
    ('prayer_settings', () => const PrayerSettingsScreen()),
    ('place_picker', () => const PlacePickerScreen()),
    ('adhan', () => const AdhanScreen()),
  ]) {
    testWidgets('worship ${c.$1}', (tester) async {
      tester.view.physicalSize = const Size(1080, 2280);
      tester.view.devicePixelRatio = 3.0;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(await _app(c.$2()));
      await tester.runAsync(
        () => Future.delayed(const Duration(milliseconds: 600)),
      );
      await tester.pump(const Duration(seconds: 1));
      await tester.pump(const Duration(seconds: 2));
      // شاشة المواقيت تعتمد على الوقت الحالي، فلا تُقارَن بلقطة ثابتة.
      if (c.$1 == 'prayer') {
        expect(find.text('الأيام القادمة', skipOffstage: false), findsOneWidget);
        return;
      }
      await expectLater(
        find.byType(Scaffold).first,
        matchesGoldenFile('golden/${c.$1}.png'),
      );
    });
  }

  testWidgets('mini player over the reader', (tester) async {
    tester.view.physicalSize = const Size(1080, 2280);
    tester.view.devicePixelRatio = 3.0;
    addTearDown(tester.view.reset);
    final c = AudioController.i;
    c.queue = const [
      AudioItem(
        id: 'a',
        title: 'سورة آل عمران',
        subtitle: 'ياسر الدوسري',
        url: 'https://example.com/a.mp3',
      ),
      AudioItem(
        id: 'b',
        title: 'سورة النساء',
        subtitle: 'ياسر الدوسري',
        url: 'https://example.com/b.mp3',
      ),
    ];
    addTearDown(() => c.queue = const []);
    SharedPreferences.setMockInitialValues({});
    final state = await AppState.load();
    await tester.pumpWidget(
      AppScope(
        state: state,
        child: MaterialApp(
          navigatorKey: miniNavKey,
          debugShowCheckedModeBanner: false,
          theme: AppTheme.dark(),
          builder: (context, child) => Column(
            children: [
              Expanded(child: child!),
              const MiniPlayer(),
            ],
          ),
          home: const SurahScreen(surahNumber: 1),
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 300));
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('golden/mini_player.png'),
    );
  });

  Future<void> shot(
    WidgetTester tester,
    Widget w,
    String name, {
    Finder? f,
  }) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 3.0;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(await _app(w, dark: false));
    await tester.pump(const Duration(milliseconds: 600));
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('golden/$name.png'),
    );
  }

  testWidgets('muezzin main', (tester) async {
    await shot(tester, const MuezzinScreen(), 'muezzin_main');
    await tester.pumpWidget(const SizedBox());
  });
  testWidgets('muezzin per-prayer', (tester) async {
    await shot(tester, const Scaffold(body: SingleChildScrollView(child: MuezzinPrayersSection())), 'muezzin_prayers');
  });
  testWidgets('muezzin library', (tester) async {
    await shot(tester, const MuezzinLibraryScreen(), 'muezzin_library');
  });
  testWidgets('reciters tab', (tester) async {
    await tester.runAsync(() => RecitersRepo.i.load());
    await shot(tester, const RecitersScreen(), 'reciters');
  });
  testWidgets('ayah player without sync', (tester) async {
    await tester.runAsync(() => RecitersRepo.i.load());
    final r = RecitersRepo.i.list.firstWhere(
      (r) =>
          r.streamable &&
          !AyahAudio.hasAyahAudio(r.key) &&
          !AyahTimingRepo.i.hasTiming(r.key),
    );
    await shot(
      tester,
      AyahPlayerScreen(reciter: r, surah: QuranRepo.i.surah(1)),
      'ayah_player_nosync',
    );
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('ayah player follows a timed recitation (Dosari, Fatiha)', (
    tester,
  ) async {
    await tester.runAsync(() => RecitersRepo.i.load());
    final r = RecitersRepo.i.list.firstWhere((r) => r.key == 'yasser-dosari');
    final surah = QuranRepo.i.surah(1);
    final timings = AyahTiming.parse([
      for (final t in const [
        [1, 300, 3240],
        [2, 3240, 9280],
        [3, 9280, 15800],
        [4, 15800, 22160],
        [5, 22160, 29180],
        [6, 29180, 32140],
        [7, 32140, 46340],
      ])
        {'ayah': t[0], 'start_time': t[1], 'end_time': t[2]},
    ]);
    final pos = ValueNotifier(const Duration(seconds: 1));
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 3.0;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      await _app(
        AyahPlayerScreen(
          reciter: r,
          surah: surah,
          timingsOverride: timings,
          positionOverride: pos,
          durationOverride: const Duration(seconds: 47),
          showBackdrop: false,
        ),
        dark: false,
      ),
    );
    await tester.pump(const Duration(milliseconds: 300));
    // صورة القارئ لازم تكون مفكوكة قبل الصورة الذهبية، وإلا بتختلف من
    // تشغيل لتشغيل حسب سرعة فك الترميز.
    await tester.runAsync(() async {
      final path = RecitersRepo.i.photos[r.key]?['p'];
      if (path != null && path.isNotEmpty) {
        await precacheImage(
          AssetImage(path),
          tester.element(find.byType(MaterialApp)),
        );
      }
    });
    await tester.pump();
    expect(find.textContaining(surah.ayahs[0].text), findsWidgets);
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('golden/ayah_player_ayah1.png'),
    );

    pos.value = const Duration(seconds: 12);
    await tester.pump(const Duration(milliseconds: 300));
    // الشيت بقى هو المشغل، والسورة الكاملة ظاهرة وراه كخلفية — فالآية الأولى
    // بتفضل موجودة في القائمة. المهم إن الكارت اتقدّم للآية الجارية.
    expect(find.textContaining(surah.ayahs[2].text), findsWidgets);
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('golden/ayah_player_ayah3.png'),
    );

    pos.value = const Duration(seconds: 30);
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.textContaining(surah.ayahs[5].text), findsWidgets);
    await tester.pumpWidget(const SizedBox());
  });
}
