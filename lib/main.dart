import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:just_audio_background/just_audio_background.dart';
import 'package:path_provider/path_provider.dart';

import 'app.dart';
import 'core/app_state.dart';
import 'features/quran/player.dart';
import 'core/bg_update.dart';
import 'core/reminders.dart';
import 'data/adhan_library.dart';
import 'data/adhkar_repo.dart';
import 'data/content.dart';
import 'data/daily.dart';
import 'data/egypt_reciters.dart';
import 'data/extra_repo.dart';
import 'data/quran_repo.dart';
import 'data/tajweed.dart';
import 'features/quran/mushaf_page.dart';
import 'data/device_city.dart';
import 'data/reciters_repo.dart';
import 'data/site_daily.dart';
import 'theme/app_theme.dart';
import 'theme/maab_theme.dart';
import 'theme/palette.dart';
import 'package:package_info_plus/package_info_plus.dart';

/// يسجّل أي خطأ في ملف داخل التطبيق ليُعرف سبب أي تعطّل.
///
/// الملف محدود الحجم: لما يعدّي ٢٥٦ كيلوبايت بيفضل منه آخر ٦٤ كيلو بس،
/// فما بيكبرش بلا نهاية على جهاز المستخدم.
const int _logCapBytes = 256 * 1024;
const int _logKeepBytes = 64 * 1024;

Future<void> logError(Object error, StackTrace? stack) async {
  try {
    final dir = await getApplicationDocumentsDirectory();
    final f = File('${dir.path}/basair_errors.log');
    final line = '${DateTime.now().toIso8601String()}\n$error\n${stack ?? ''}\n---\n';
    if (await f.exists() && await f.length() > _logCapBytes) {
      final raw = await f.readAsString();
      final keep = raw.length > _logKeepBytes
          ? raw.substring(raw.length - _logKeepBytes)
          : raw;
      await f.writeAsString(keep);
    }
    await f.writeAsString(line, mode: FileMode.append);
  } catch (_) {}
}

void main() {
  runZonedGuarded(() {
    WidgetsFlutterBinding.ensureInitialized();
    FlutterError.onError = (d) {
      FlutterError.presentError(d);
      logError(d.exception, d.stack);
    };
    ErrorWidget.builder = (d) => Material(
          color: T.card,
          child: Directionality(
            textDirection: TextDirection.rtl,
            child: Center(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Text('تعذّر عرض هذا الجزء', style: TextStyle(color: T.muted)),
              ),
            ),
          ),
        );
    runApp(const _Boot());
  }, (e, s) => logError(e, s));
}

/// runApp أولًا، ثم تهيئة خفيفة مع شاشة تحميل، فلا يعلق الإقلاع أبدًا.
class _Boot extends StatefulWidget {
  const _Boot();

  @override
  State<_Boot> createState() => _BootState();
}

class _BootState extends State<_Boot> {
  AppState? _state;
  Object? _error;

  @override
  void initState() {
    super.initState();
    _start();
  }

  /// زرار «حاول تاني»: بيمسح الخطأ ويعيد نفس مسار الإقلاع من أوله.
  void _retry() {
    if (_state != null) return;
    setState(() => _error = null);
    _start();
  }

  Future<void> _start() async {
    try {
      final state = await AppState.load();
      unawaited(AudioController.i.applySaved(state));
      // زي الموقع: المدينة بتتحدّد من موقع الزائر. لو المستخدم اختار مدينة
      // بنفسه قبل كده، اختياره هو اللي يمشي.
      if (!state.cityChosenByUser) {
        unawaited(() async {
          final c = await cityFromDevice();
          if (c != null) await state.setCity(c, byUser: false);
        }());
      }
      // بيانات القرآن أساسية: لو فشلت مفيش تطبيق. الباقي معزول: أي ملف تالف
      // بيتسجّل في اللوج وباقي التطبيق بيفتح.
      //
      // كل الملفات بتتحمّل مع بعض (مش واحد ورا التاني): الإقلاع كان بيجمع
      // زمن كل ملف على اللي قبله، ودلوقتي بيستنى أطول ملف بس.
      unawaited(EgyptReciters.i.load());
      Future<void> soft(String name, Future<void> Function() f) async {
        try {
          await f();
        } catch (e, s) {
          await logError('$name: $e', s);
        }
      }

      // اللي الرئيسية والتابات محتاجاه فعلًا بيستنى؛ والتقيل (محتوى الحديث
      // والكتب والمصحف) بيتحمّل في الخلفية بعد أول إطار، وشاشته بتستناه بنفسها.
      // قياس: تحميل الكل مع بعض كان أبطأ من التتابع، فالتتابع اتساب زي ما هو
      // والتخفيف جه من شيل الملفات التقيلة من طريق أول إطار.
      unawaited(soft('Content', ContentRepo.i.load));
      unawaited(soft('Mushaf', MushafData.i.load));
      await Future.wait([
        QuranRepo.i.load(),
        soft('Tajweed', Tajweed.i.load),
        soft('Daily', Daily.i.load),
        soft('SiteDaily', SiteDaily.i.load),
        soft('Adhkar', AdhkarRepo.i.load),
        soft('Extra', ExtraRepo.i.load),
        soft('Reciters', RecitersRepo.i.load),
      ]);
      // لو القارئ المحفوظ اتشال من القائمة، بنصحّح المفتاح بدل ما التطبيق
      // يفتح بقارئ تاني من غير ما المستخدم يعرف.
      if (RecitersRepo.i.list.isNotEmpty && !RecitersRepo.i.hasKey(state.reciterKey)) {
        await state.setReciter(RecitersRepo.i.list.first.key);
      }
      if (!mounted) return;
      setState(() => _state = state);
      WidgetsBinding.instance.addPostFrameCallback((_) => _lateInit(state));
    } catch (e, s) {
      await logError(e, s);
      if (mounted) setState(() => _error = e);
    }
  }

  /// كل ما قد يفشل بسبب النظام يعمل بعد ظهور الواجهة، وكل خطوة معزولة.
  Future<void> _lateInit(AppState state) async {
    Future<void> step(Future<void> Function() f) async {
      try {
        await f().timeout(const Duration(seconds: 20));
      } catch (e, s) {
        await logError(e, s);
      }
    }

    await step(() async {
      try {
        final pi = await PackageInfo.fromPlatform();
        Adhan.androidPackage = pi.packageName;
      } catch (_) {}
    });
    await step(() => JustAudioBackground.init(
          androidNotificationChannelId: 'basair_playback',
          androidNotificationChannelName: 'تشغيل التلاوة',
          androidNotificationOngoing: true,
        ));
    await step(() => BgUpdate.schedule());
    await step(() => Reminders.i.init());
    await step(() => Reminders.i.ensureChannels());
    // إشعارات بس. سؤال المنبّهات الدقيقة بيحصل لما المستخدم يشغّل تنبيه بنفسه.
    await step(() => Reminders.i.requestPermissions(askExact: false));
    await step(() => Reminders.i.rescheduleAll(state));
    await step(() => Reminders.i.notifyMissedKhatm(state));
  }

  @override
  Widget build(BuildContext context) {
    final s = _state;
    if (s != null) return BasairApp(state: s);
    // شاشة الإقلاع بنفس هوية التطبيق من أول لحظة، وبتتبع وضع الجهاز لحد ما
    // الإعدادات المحفوظة تتقرأ، فمافيش وميض فاتح لمستخدم الوضع الغامق.
    final bootDark =
        WidgetsBinding.instance.platformDispatcher.platformBrightness ==
            Brightness.dark;
    final bootLight = AppTheme.build(false);
    final bootDarkTheme = AppTheme.build(true);
    T.apply(bootDark);
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      locale: const Locale('ar'),
      theme: bootLight,
      darkTheme: bootDarkTheme,
      themeMode: bootDark ? ThemeMode.dark : ThemeMode.light,
      home: Directionality(
        textDirection: TextDirection.rtl,
        child: Scaffold(
          body: Center(
            child: _error == null
                ? Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      // شعار التطبيق من أول لحظة، بدل دايرة تحميل فاضية.
                      Text(
                        'رشاد',
                        style: TextStyle(
                          fontFamily: MaabFonts.brand,
                          fontSize: 40,
                          height: 1.2,
                          color: bootDark
                              ? MaabColors.gold400
                              : MaabColors.gold600,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        'بصيرة تنير دربك',
                        style: TextStyle(
                          fontFamily: MaabFonts.ui,
                          fontSize: 12.5,
                          color: T.muted,
                        ),
                      ),
                      const SizedBox(height: 18),
                      SizedBox(
                        width: 22,
                        height: 22,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: bootDark
                              ? MaabColors.gold400
                              : MaabColors.gold600,
                        ),
                      ),
                    ],
                  )
                : Padding(
                    padding: const EdgeInsets.all(24),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          'تعذّر تشغيل التطبيق. الخطأ متسجّل داخل التطبيق.',
                          textAlign: TextAlign.center,
                          style: TextStyle(color: T.muted),
                        ),
                        const SizedBox(height: 16),
                        FilledButton(
                          onPressed: _retry,
                          child: const Text('حاول تاني'),
                        ),
                      ],
                    ),
                  ),
          ),
        ),
      ),
    );
  }
}
