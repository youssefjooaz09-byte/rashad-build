import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:material_symbols_icons/symbols.dart';
import 'package:package_info_plus/package_info_plus.dart';

import 'core/app_state.dart';
import 'core/reminders.dart';
import 'core/tabs.dart';
import 'core/updater.dart';
import 'features/home/home_screen.dart';
import 'features/more/all_sections_screen.dart';
import 'features/quran/reciters_screen.dart';
import 'features/quran/quran_screen.dart';
import 'features/settings/settings_screen.dart';
import 'features/worship/adhkar_screen.dart';
import 'theme/maab_widgets.dart';
import 'theme/maab_theme.dart';

/// الهيكل: خمس وجهات سفلية زي الموقع (الرئيسية، القرآن، الأذكار، التلاوات، المزيد)
/// وكل قسم قديم لسه متاح من شاشة «جميع الأقسام» أو من المكتبة.
class Shell extends StatefulWidget {
  const Shell({super.key});

  @override
  State<Shell> createState() => _ShellState();
}

class _ShellState extends State<Shell> with WidgetsBindingObserver {
  int _index = 0;
  bool _startApplied = false;

  /// نافيجيتور مستقل لكل تاب: كل تاب بيفضل فاكر مكانه، والرجوع بيرجّع
  /// جوه التاب الحالي الأول.
  final List<GlobalKey<NavigatorState>> _navKeys =
      List.generate(ShellTabs.count, (_) => GlobalKey<NavigatorState>());

  NavigatorState? get _activeNav => _navKeys[_index].currentState;

  /// تبديل تاب. نفس التاب تاني = ارجع لجذره (مش push).
  void _goTab(int i, {bool toRoot = true}) {
    if (i < 0 || i >= ShellTabs.count) return;
    if (i == _index) {
      if (toRoot) _navKeys[i].currentState?.popUntil((r) => r.isFirst);
      return;
    }
    setState(() => _index = i);
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    ShellTabs.addListener(_onTabRequest);
    WidgetsBinding.instance.addPostFrameCallback((_) => _checkUpdate());
  }

  /// طلب تبديل وجهة جاي من شاشة جوه الهيكل (زي الإجراءات السريعة).
  void _onTabRequest() {
    // طلب واحد كل مرة من الطابور: طلبين ورا بعض ما بيضيعوش بعض.
    final req = ShellTabs.takeRequest();
    if (req == null || !mounted) return;
    final i = req.index;
    final push = req.builder;
    _goTab(i);
    if (push != null) {
      // بعد ما التاب يتفتح، بندفع الشاشة على نافيجيتوره.
      WidgetsBinding.instance.addPostFrameCallback((_) {
        final nav = _navKeys[i].currentState;
        if (nav == null) return;
        nav.push(MaterialPageRoute<void>(builder: push));
      });
    }
  }

  bool _prompting = false;

  Future<void> _checkUpdate() async {
    // القفل بيتقفل قبل أي await، وإلا فتح/رجوع ورا بعض بيفتحوا ديالوجين.
    // وكل مسارات الخروج جوّه try/finally عشان القفل ما يفضلش مقفول لو
    // مفيش تحديث أو التنبيه ما ظهرش.
    if (_prompting) return;
    _prompting = true;
    try {
      // النسخة اللي جاية من Google Play بتتحدّث من المتجر نفسه؛ تنبيه تحميل
      // APK في الحالة دي مخالف لسياسة Play. بيفضل للنسخ المثبّتة يدويًا.
      try {
        final pi = await PackageInfo.fromPlatform();
        if (pi.installerStore == 'com.android.vending') return;
      } catch (_) {}
      // الفحص بيصمت تمامًا عند أي خطأ أو انقطاع نت، وبيسأل مرة واحدة بس.
      final info = await Updater.pending() ?? await Updater.checkDaily();
      if (info == null || !mounted) return;
      if (await Updater.promptedBefore(info.build)) return;
      if (!mounted) return;
      // العلامة بتتكتب بعد ما التنبيه يظهر فعلًا: لو الديالوج ما ظهرش لأي
      // سبب، النسخة ما تتسجّلش كـ«اتسأل عنها» وتفضل الفرصة مفتوحة.
      await showMaabUpdatePrompt(context, info);
      await Updater.markPrompted(info.build);
    } finally {
      _prompting = false;
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_startApplied) return;
    _startApplied = true;
    // The section the user picked in settings opens the app; it is only a
    // starting point, the tabs stay free to move afterwards.
    final start = AppScope.of(context).startTab;
    if (start > 0 && start < _screens.length) _index = start;
  }

  @override
  void dispose() {
    ShellTabs.removeListener(_onTabRequest);
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    // Coming back to the app keeps the prayer schedule following the calendar.
    if (state == AppLifecycleState.resumed) {
      final state = context.getInheritedWidgetOfExactType<AppScope>()?.notifier;
      if (state != null) Reminders.i.maybeRefresh(state);
      // فحص التحديث كمان عند الرجوع، بحد أقصى مرة كل ساعة من جوه checkDaily.
      unawaited(_checkUpdate());
    }
  }

  static const _screens = <Widget>[
    HomeScreen(),
    QuranScreen(),
    AdhkarScreen(),
    RecitersScreen(),
    AllSectionsScreen(),
  ];

  static const _dests = <({IconData icon, String label, String? asset, String? emoji})>[
    (icon: Symbols.home, label: 'الرئيسية', asset: 'assets/img/nav_home.png', emoji: null),
    (icon: Symbols.menu_book, label: 'القرآن', asset: 'assets/img/nav_quran.png', emoji: null),
    (icon: Symbols.spa, label: 'الأذكار', asset: 'assets/img/nav_adhkar.png', emoji: null),
    (icon: Symbols.headphones, label: 'التلاوات', asset: 'assets/img/nav_reciters.png', emoji: null),
    (icon: Symbols.grid_view, label: 'المزيد', asset: 'assets/img/nav_more.png', emoji: null),
  ];

  @override
  Widget build(BuildContext context) {
    final p = MaabTheme.paletteOf(context);
    // الرجوع: جوه التاب الأول (نافيجيتوره)، وبعد كده لجذر التاب، وبعد كده
    // للرئيسية، وآخر حاجة يخرج من التطبيق. canPop:false عشان إحنا اللي
    // نقرر الترتيب ده، ولازم نسأل نافيجيتور التاب النشط الأول.
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (didPop) return;
        final nav = _activeNav;
        if (nav != null && nav.canPop()) {
          nav.pop();
          return;
        }
        if (_index != ShellTabs.home) {
          setState(() => _index = ShellTabs.home);
          return;
        }
        SystemNavigator.pop();
      },
      child: Scaffold(
        backgroundColor: p.bg,
        body: IndexedStack(
          index: _index,
          children: [
            for (var i = 0; i < ShellTabs.count; i++)
              Navigator(
                key: _navKeys[i],
                onGenerateRoute: (settings) => MaterialPageRoute(
                  builder: (_) => _screens[i],
                  settings: settings,
                ),
              ),
          ],
        ),
        bottomNavigationBar: MaabNavBar(
          items: [
            for (var i = 0; i < _dests.length; i++)
              MaabNavItem(
                icon: _dests[i].icon,
                asset: _dests[i].asset,
                emoji: _dests[i].emoji,
                label: _dests[i].label,
                selected: _index == i,
                onTap: () => _goTab(i),
              ),
          ],
        ),
      ),
    );
  }
}
