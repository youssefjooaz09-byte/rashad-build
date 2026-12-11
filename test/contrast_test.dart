// اختبار تباين النصوص: كل شاشة بتترسم في الوضعين، وكل نصّ بيتقاس على
// الخلفية اللي هو فوقها فعلًا. الحد: 4.5:1 للنصّ العادي و3:1 للنصّ الكبير
// (24px فأكثر، أو 18.66px فأكثر بخط عريض). الغرض: أي لون نصّ متثبّت على
// وضع واحد يفشل هنا قبل ما يوصل للمستخدم.
import 'dart:math' as math;

import 'package:basair/core/app_state.dart';
import 'package:basair/data/content.dart';
import 'package:basair/data/extra_repo.dart';
import 'package:basair/data/quran_repo.dart';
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
import 'package:basair/features/quran/reciters_screen.dart';
import 'package:basair/features/quiz/quiz_screen.dart';
import 'package:basair/features/ramadan/ramadan_screen.dart';
import 'package:basair/features/settings/reminders_screen.dart';
import 'package:basair/features/settings/settings_screen.dart';
import 'package:basair/features/settings/sources_screen.dart';
import 'package:basair/features/settings/storage_screen.dart';
import 'package:basair/features/tajweed/tajweed_screen.dart';
import 'package:basair/features/worship/adhkar_screen.dart';
import 'package:basair/features/worship/duas_screen.dart';
import 'package:basair/features/worship/hijri_screen.dart';
import 'package:basair/features/worship/prayer_screen.dart';
import 'package:basair/features/worship/qibla_screen.dart';
import 'package:basair/features/worship/tasbih_screen.dart';
import 'package:basair/shell.dart';
import 'package:basair/theme/design.dart';
import 'package:basair/theme/maab_states.dart';
import 'package:basair/theme/maab_theme.dart';
import 'package:basair/theme/palette.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:basair/data/site_daily.dart';
import 'package:shared_preferences/shared_preferences.dart';

Future<Widget> _app(Widget home, {required bool dark}) async {
  SharedPreferences.setMockInitialValues(<String, Object>{});
  final state = await AppState.load();
  // زي app.dart بالظبط: الشاشات القديمة بتقرأ من D و T
  D.apply(dark);
  T.apply(dark);
  return AppScope(
    state: state,
    child: MaterialApp(
      theme: MaabTheme.light(),
      darkTheme: MaabTheme.dark(),
      themeMode: dark ? ThemeMode.dark : ThemeMode.light,
      locale: const Locale('ar'),
      debugShowCheckedModeBanner: false,
      builder: (context, child) =>
          Directionality(textDirection: TextDirection.rtl, child: child!),
      home: home,
    ),
  );
}

double _lum(Color c) {
  double ch(double v) =>
      v <= 0.03928 ? v / 12.92 : math.pow((v + 0.055) / 1.055, 2.4).toDouble();
  return 0.2126 * ch(c.r) + 0.7152 * ch(c.g) + 0.0722 * ch(c.b);
}

double _ratio(Color a, Color b) {
  final la = _lum(a), lb = _lum(b);
  final hi = la > lb ? la : lb;
  final lo = la > lb ? lb : la;
  return (hi + 0.05) / (lo + 0.05);
}

/// الخلفيات المرسومة تحت النصّ، من الأقرب للأبعد. بنجمعهم ونركّبهم فوق
/// بعض بالترتيب، فالشفافية بتتحسب صح بدل ما تتجاهل.
/// لو الطريق اتقفل بتدرّج أو صورة، بيرجّع null وبنعدّي النصّ بدل ما نخترع
/// خلفية (النصوص فوق التدرّجات بتتراجع في الـ goldens).
List<Color>? _bgLayers(BuildContext ctx) {
  final layers = <Color>[];
  var blocked = false;
  var layered = false;
  var closed = false;
  void take(Color? c) {
    if (c == null) return;
    layers.add(c);
    if (c.a >= 0.999) closed = true;
  }

  ctx.visitAncestorElements((el) {
    final w = el.widget;
    if (w is Container) {
      final d = w.decoration;
      if (d is BoxDecoration) {
        if (d.gradient != null) {
          blocked = true;
          return false;
        }
        take(d.color);
      } else if (d is ShapeDecoration) {
        if (d.gradient != null) {
          blocked = true;
          return false;
        }
        take(d.color);
      }
      if (!closed) take(w.color);
    } else if (w is Ink) {
      // الـ Ink بيرسم خلفيته في RenderObject؛ لو فيه تدرّج بنعدّي النصّ
      // (زي زرار الذهب) وبنراجعه في الـ goldens.
      final d = w.decoration;
      if (d is BoxDecoration) {
        if (d.gradient != null) {
          blocked = true;
          return false;
        }
        take(d.color);
      }
    } else if (w is ColoredBox) {
      take(w.color);
    } else if (w is DecoratedBox) {
      final d = w.decoration;
      if (d is BoxDecoration) {
        if (d.gradient != null) {
          blocked = true;
          return false;
        }
        take(d.color);
      } else if (d is ShapeDecoration) {
        if (d.gradient != null) {
          blocked = true;
          return false;
        }
        take(d.color);
      }
    } else if (w is ChoiceChip || w is FilterChip) {
      // الكيب بترسم خلفيتها في RenderObject مش في DecoratedBox
      final t = Theme.of(el).chipTheme;
      final sel = w is ChoiceChip ? w.selected : (w as FilterChip).selected;
      final own =
          w is ChoiceChip ? w.selectedColor : (w as FilterChip).selectedColor;
      final plain =
          w is ChoiceChip ? w.backgroundColor : (w as FilterChip).backgroundColor;
      take(sel
          ? (own ?? t.selectedColor ?? t.backgroundColor)
          : (plain ?? t.backgroundColor));
    } else if (w is Stack) {
      layered = true;
    } else if (w is Material) {
      take(w.color);
    } else if (w is Card) {
      take(Theme.of(el).cardTheme.color);
    } else if (w is Scaffold) {
      take(Theme.of(el).scaffoldBackgroundColor);
    }
    return !closed;
  });
  if (blocked || layers.isEmpty) return null;
  if (layered && layers.length == 1) return null;
  return layers;
}

Color _flatten(List<Color> layers) {
  var bg = layers.last;
  for (var i = layers.length - 2; i >= 0; i--) {
    bg = Color.alphaBlend(layers[i], bg);
  }
  return bg;
}

void _noop() {}

final _screens = <String, Widget>{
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
  'qibla': const QiblaScreen(),
  'tasbih': const TasbihScreen(),
  'hijri': const HijriScreen(),
  'reciters': const RecitersScreen(),
  'radio': const RadioScreen(),
  'search': const SearchScreen(),
  'favourites': const FavouritesScreen(),
  'live': const LiveScreen(),
  'state empty': const Scaffold(
    body: MaabStateView.empty(
      title: 'مفيش نتائج',
      message: 'جرّب كلمة تانية أو جزء منها.',
      icon: Symbols.search_off_rounded,
    ),
  ),
  'state error': Scaffold(
    body: MaabStateView.retry(
      title: 'حصل خطأ',
      message: 'اتأكد من الإنترنت وجرّب تاني.',
      onRetry: _noop,
    ),
  ),
  'state banner': const Scaffold(
    body: Align(
      alignment: Alignment.topCenter,
      child: MaabStateBanner(
        message: 'تعذّر تحميل القائمة من الموقع. محتاجة إنترنت.',
        onRetry: _noop,
      ),
    ),
  ),
};

void main() {
  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    await QuranRepo.i.load();
    await ContentRepo.i.load();
    await ExtraRepo.i.load();
    await SahabaData.load();
    await SiteDaily.i.load();
  });

  for (final dark in <bool>[false, true]) {
    final mode = dark ? 'غامق' : 'فاتح';
    _screens.forEach((name, screen) {
      testWidgets('$name — تباين $mode', (tester) async {
        tester.view.physicalSize = const Size(1170, 2532);
        tester.view.devicePixelRatio = 3.0;
        addTearDown(tester.view.reset);
        await tester.pumpWidget(await _app(screen, dark: dark));
        // مش pumpAndSettle: فيه شاشات فيها سبينر بيلف على طول
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 400));

        final bad = <String>[];
        for (final el in find.byType(Text).evaluate()) {
          final t = el.widget as Text;
          final plain = t.data ?? t.textSpan?.toPlainText() ?? '';
          if (plain.trim().isEmpty) continue;
          final style = DefaultTextStyle.of(el).style.merge(t.style);
          final color = style.color;
          if (color == null || color.a < 0.05) continue;
          final layers = _bgLayers(el);
          if (layers == null) continue;
          final bg = _flatten(layers);
          final fg = Color.alphaBlend(color, bg);
          final size = style.fontSize ?? 14.0;
          final weight = style.fontWeight ?? FontWeight.w400;
          final large =
              size >= 24 || (size >= 18.66 && weight.index >= FontWeight.w700.index);
          final min = large ? 3.0 : 4.5;
          final r = _ratio(fg, bg);
          if (r < min - 0.02) {
            bad.add('«${plain.length > 24 ? '${plain.substring(0, 24)}…' : plain}» '
                '${r.toStringAsFixed(2)}:1 (المطلوب $min) '
                'نصّ ${_hex(fg)} على ${_hex(bg)} — ${size.toStringAsFixed(1)}px');
          }
        }
        expect(bad, isEmpty, reason: bad.join('\n'));
      });
    });
  }

  // تبويبات شريط العنوان: أي TabBar جوّه AppBar لازم لونه يبان على خلفية
  // الشريط. الفحص بيقرا اللون الفعلي (من الـ widget أو من الثيم اللي
  // حواليه) وبيقارنه بلون الشريط نفسه، فالغلط اللي كان في شاشة القراء
  // (نصّ غامق على أخضر) بيتلقط هنا بدل ما يتشحن.
  for (final dark in <bool>[false, true]) {
    final mode = dark ? 'غامق' : 'فاتح';
    _screens.forEach((name, screen) {
      testWidgets('$name — تبويبات شريط العنوان $mode', (tester) async {
        tester.view.physicalSize = const Size(1170, 2532);
        tester.view.devicePixelRatio = 3.0;
        addTearDown(tester.view.reset);
        await tester.pumpWidget(await _app(screen, dark: dark));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 400));

        final bad = <String>[];
        for (final barEl in find.byType(AppBar).evaluate()) {
          final bar = barEl.widget as AppBar;
          final theme = Theme.of(barEl);
          final bg = bar.backgroundColor ??
              theme.appBarTheme.backgroundColor ??
              theme.scaffoldBackgroundColor;
          final tabs = find
              .descendant(
                of: find.byWidget(bar),
                matching: find.byType(TabBar),
              )
              .evaluate();
          for (final el in tabs) {
            final tb = el.widget as TabBar;
            final th = Theme.of(el).tabBarTheme;
            final pairs = <(String, Color?)>[
              ('المختار', tb.labelColor ?? th.labelColor),
              ('غير المختار', tb.unselectedLabelColor ?? th.unselectedLabelColor),
            ];
            for (final (kind, c) in pairs) {
              if (c == null) {
                bad.add('«$name» $kind: مافيش لون محدّد للتبويب — '
                    'بيلبس لون الثيم الافتراضي على شريط ${_hex(bg)}');
                continue;
              }
              final fg = Color.alphaBlend(c, bg);
              final r = _ratio(fg, bg);
              if (r < 4.5 - 0.02) {
                bad.add('«$name» $kind ${_hex(fg)} على ${_hex(bg)} = '
                    '${r.toStringAsFixed(2)}:1 (المطلوب 4.5)');
              }
            }
          }
        }
        expect(bad, isEmpty, reason: bad.join('\n'));
      });
    });
  }
}

String _hex(Color c) =>
    '#${((c.r * 255).round() << 16 | (c.g * 255).round() << 8 | (c.b * 255).round()).toRadixString(16).padLeft(6, '0').toUpperCase()}';
