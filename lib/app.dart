import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';

import 'core/app_state.dart';
import 'features/quran/player.dart';
import 'shell.dart';
import 'widgets/mini_player.dart';
import 'theme/design.dart';
import 'theme/maab_theme.dart';
import 'theme/palette.dart';

class BasairApp extends StatefulWidget {
  const BasairApp({super.key, required this.state});

  final AppState state;

  @override
  State<BasairApp> createState() => _BasairAppState();
}

class _BasairAppState extends State<BasairApp> with WidgetsBindingObserver {
  Brightness _platform =
      WidgetsBinding.instance.platformDispatcher.platformBrightness;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangePlatformBrightness() {
    final next = WidgetsBinding.instance.platformDispatcher.platformBrightness;
    if (next != _platform) setState(() => _platform = next);
  }

  @override
  Widget build(BuildContext context) {
    final state = widget.state;
    return AppScope(
      state: state,
      child: AnimatedBuilder(
        animation: state,
        builder: (context, _) {
          final mode = state.themeMode;
          final isDark = mode == ThemeMode.dark ||
              (mode == ThemeMode.system && _platform == Brightness.dark);
          // الشاشات القديمة لسه بتقرأ من D و T، فبنسطّرهم على نفس الوضع
          // المختار؛ الشاشات الجديدة بتقرأ من MaabTheme.
          D.apply(isDark);
          T.apply(isDark);
          return MaterialApp(
            navigatorKey: miniNavKey,
            title: 'رشاد',
            debugShowCheckedModeBanner: false,
            locale: const Locale('ar'),
            supportedLocales: const [Locale('ar')],
            localizationsDelegates: const [
              GlobalMaterialLocalizations.delegate,
              GlobalWidgetsLocalizations.delegate,
              GlobalCupertinoLocalizations.delegate,
            ],
            theme: MaabTheme.light(),
            darkTheme: MaabTheme.dark(),
            themeMode: isDark ? ThemeMode.dark : ThemeMode.light,
            builder: (context, child) {
              final mq = MediaQuery.of(context);
              return AnimatedBuilder(
                animation: AudioController.i,
                builder: (context, _) {
                  final playing = AudioController.i.active;
                  return Column(
                    children: [
                      Expanded(
                        child: MediaQuery(
                          data: playing
                              ? mq.copyWith(
                                  padding: mq.padding.copyWith(bottom: 0),
                                  viewPadding:
                                      mq.viewPadding.copyWith(bottom: 0),
                                )
                              : mq,
                          child: child ?? const SizedBox.shrink(),
                        ),
                      ),
                      const MiniPlayer(),
                    ],
                  );
                },
              );
            },
            home: const Shell(),
          );
        },
      ),
    );
  }
}
