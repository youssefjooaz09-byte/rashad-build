import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:wakelock_plus/wakelock_plus.dart';

import '../../core/app_state.dart';
import '../../core/format.dart';
import '../../data/models.dart';
import '../../data/quran_repo.dart';
import '../../data/reciters_repo.dart';
import '../../theme/app_theme.dart';
import '../../core/keep_awake.dart';
import '../../theme/maab_theme.dart';
import 'ayah_player_screen.dart';
import 'mushaf_page.dart';
import 'player.dart';
import 'reciter_picker.dart';
import '../../theme/maab_states.dart';
import '../../theme/maab_widgets.dart';

/// قارئ المصحف: صفحة واحدة على الشاشة، بتتقلّب بسحب أفقي زي المصحف المطبوع.
/// ١٥ سطر في الصفحة مضبوطة على الحافتين، أرقام الآيات في زخارفها، اسم السورة عند
/// بدايتها بس، وسهم للسورة اللي بعدها. الضغط على أي سطر يفتح المشغّل، والآية
/// الشغالة بتتلوّن في مكانها، والبحث بيوصل لأي سورة بالاسم أو الرقم.
/// آخر صفحة وصلها القارئ بتتحفظ ويرجع لها لما يفتح المصحف تاني.
class MushafReaderScreen extends StatefulWidget {
  const MushafReaderScreen({
    super.key,
    this.initialPage,
    this.initialSurah,
    this.initialAyah,
    this.autoScroll = true,
  });

  /// لو null، القارئ بيفتح على آخر صفحة وصلها القارئ.
  final int? initialPage;

  /// بديل عن [initialPage] لما الصفحة لسه مش معروفة: المصحف بيتحمّل عند أول
  /// استخدام، فلو حسبنا الصفحة برّه وقت الضغط طلعت ١ والقارئ بيقف عليها.
  /// القارئ بيحوّل (سورة، آية) لصفحة بعد ما التحميل يخلص.
  final int? initialSurah;
  final int? initialAyah;
  final bool autoScroll;

  @override
  State<MushafReaderScreen> createState() => _MushafReaderScreenState();
}

class _MushafReaderScreenState extends State<MushafReaderScreen> {
  PageController? _pc;

  @override
  void initState() {
    super.initState();
    applyKeepAwake();
    // صفحات المصحف بتتحمّل عند أول استخدام، مش في الإقلاع.
    if (!MushafData.i.loaded) {
      MushafData.i.load().then((_) {
        if (!mounted) return;
        final s = widget.initialSurah;
        if (s == null) {
          setState(() {});
          return;
        }
        final target =
            MushafData.i.pageOf(s, widget.initialAyah ?? 1).clamp(1, _count);
        if (target == _page) {
          setState(() {});
          return;
        }
        // القفز بعد التحميل: من غيره أول ضغطة على سورة بتفضل على صفحة ١.
        setState(() => _page = target);
        final pc = _pc;
        if (pc != null && pc.hasClients) pc.jumpToPage(target - 1);
      }).catchError((Object _) {});
    }
  }

  AppState? _state;
  (int, int)? _playing;
  int _page = 1;

  int get _count => MushafData.i.pageCount == 0 ? 604 : MushafData.i.pageCount;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_pc != null) return;
    final state = AppScope.of(context);
    _state = state;
    final bySurah = widget.initialSurah;
    _page = (widget.initialPage ??
            (bySurah != null && MushafData.i.loaded
                ? MushafData.i.pageOf(bySurah, widget.initialAyah ?? 1)
                : state.lastMushafPage))
        .clamp(1, _count);
    _pc = PageController(initialPage: _page - 1);
    _playing = nowPlayingAyah.value;
    nowPlayingAyah.addListener(_onPlaying);
  }

  @override
  void dispose() {
    WakelockPlus.disable();
    nowPlayingAyah.removeListener(_onPlaying);
    _savePosition(_page);
    _pc?.dispose();
    super.dispose();
  }

  void _onPageChanged(int index) {
    final page = index + 1;
    if (page == _page) return;
    setState(() => _page = page);
    _savePosition(page);
  }

  Future<void> _saveChain = Future<void>.value();

  /// آخر موضع قراءة: الصفحة + أول آية فيها (سورة/آية) عشان «أكمل من حيث
  /// وقفت» يرجع لنفس المكان بالاسم مش بالرقم بس.
  ///
  /// الحفظ بيتسلسل: لو المستخدم قلّب بسرعة، الحفظ التاني بيستنى الأول يخلص،
  /// فمفيش تداخل بين كتابتين. ولو مفتاح الآية صفر (الصفحات لسه ما اتحمّلتش)،
  /// مفيش كتابة خالص — ولا حتى الصفحة، عشان ما نتخزّنش «صفحة جديدة باسم
  /// سورة قديمة».
  Future<void> _savePosition(int page) {
    final job = _saveChain.then((_) => _savePositionNow(page));
    _saveChain = job.then((_) {}, onError: (_) {});
    return job;
  }

  Future<void> _savePositionNow(int page) async {
    final keys = MushafData.i.ayahKeys.length >= page
        ? MushafData.i.ayahKeys[page - 1].expand((l) => l)
        : const <int>[];
    final key = keys.firstWhere((k) => k > 0, orElse: () => 0);
    if (key == 0) return;
    final surah = key ~/ 1000;
    final ayah = key % 1000;
    String? name;
    try {
      name = QuranRepo.i.surah(surah).shortName;
    } catch (_) {}
    await _state?.saveResume(page: page, surah: surah, ayah: ayah, surahName: name);
  }

  /// نقل لصفحة (بحث أو سهم السورة التالية)، أو تقليب صفحة واحدة بحركة.
  void _goTo(int page, {bool animate = false}) {
    final target = page.clamp(1, _count);
    if (target != _page) setState(() => _page = target);
    // القفز من البحث لازم يكتب آخر موضع كامل، وإلا «أكمل من حيث وقفت»
    // يفضل على المكان القديم.
    _savePosition(target);
    final pc = _pc;
    if (pc == null || !pc.hasClients || pc.page?.round() == target - 1) return;
    if (animate) {
      pc.animateToPage(target - 1, duration: const Duration(milliseconds: 280), curve: Curves.easeOut);
    } else {
      pc.jumpToPage(target - 1);
    }
  }

  double _dragDx = 0;

  /// التقليب بإيد واحدة بس: سحب واحد = صفحة واحدة، بالاتجاه اللي بيتقلّب بيه
  /// المصحف المطبوع (في العربي السحب لليمين بيفتح اللي بعدها).
  void _onDragEnd(DragEndDetails d) {
    final dx = _dragDx;
    _dragDx = 0;
    final velocity = d.primaryVelocity ?? 0;
    if (dx.abs() < 36 && velocity.abs() < 300) return;
    final forward = Directionality.of(context) == TextDirection.rtl ? dx > 0 : dx < 0;
    _goTo(forward ? _page + 1 : _page - 1, animate: true);
  }

  void _onPlaying() {
    final value = nowPlayingAyah.value;
    if (!mounted) return;
    final from = _page;
    var to = from;
    if (value != null && widget.autoScroll) {
      final page = MushafData.i.pageOf(value.$1, value.$2);
      if (page != from) to = page;
    }
    setState(() {
      _playing = value;
      _page = to;
    });
    if (to == from) return;
    final pc = _pc;
    if (pc != null && pc.hasClients) {
      pc.animateToPage(to - 1, duration: const Duration(milliseconds: 350), curve: Curves.easeOut);
    }
    // الموضع كامل (صفحة + سورة + آية) مش الصفحة لوحدها، وإلا كارت
    // «كمّل قراءة» يفتح الصفحة الجديدة باسم سورة/آية قديمة.
    _savePosition(to);
  }

  Future<void> _openPlayer(int surah, int ayah) async {
    final state = AppScope.of(context);
    final list = RecitersRepo.i.list;
    if (list.isEmpty) return;
    final reciter = list.firstWhere((r) => r.key == state.reciterKey, orElse: () => list.first);
    await Navigator.of(context).push(MaterialPageRoute(
      builder: (_) => AyahPlayerScreen(reciter: reciter, surah: QuranRepo.i.surah(surah), startAyah: ayah),
    ));
  }

  /// بحث السور: بالاسم (من غير تشكيل) أو برقم السورة، والنتيجة بتوصل لصفحتها.
  Future<void> _surahSheet() async {
    final surah = await showModalBottomSheet<int>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (_) => const _SurahSheet(),
    );
    if (surah != null && mounted) _goTo(MushafData.i.pageOf(surah, 1));
  }

  /// الصفحة بتاخد الشاشة كلها: من غير هوامش جانبية، وطول المساحة المتاحة،
  /// والنص بيكبر مع العرض عشان يفضل مقروء.
  Widget _pageView(int page) {
    return LayoutBuilder(
      builder: (context, c) => MaabGoldFrame(
        // الإطار الذهبي هنا وفي كارت الآية بس — زي ما ميوز حدّد.
        padding: const EdgeInsets.all(4),
        child: MushafPage(
          page: page,
          continuous: true,
          fill: true,
          height: c.maxHeight,
          highlight: _playing,
          onTapAyah: _openPlayer,
        ),
      ),
    );
  }

  /// تشغيل السورة اللي على الصفحة: اختيار القارئ ثم شاشة المشغّل.
  Future<void> _playSurah() async {
    final state = AppScope.of(context);
    final surahs = MushafData.i.surahsOn(_page);
    final surah = QuranRepo.i.surah(surahs.isEmpty ? 1 : surahs.first);
    final reciter = await showReciterPicker(
      context,
      surahNumber: surah.n,
      selectedKey: state.reciterKey,
    );
    if (reciter == null || !mounted) return;
    await Navigator.of(context).push(MaterialPageRoute(
      builder: (_) => AyahPlayerScreen(reciter: reciter, surah: surah),
    ));
  }

  @override
  Widget build(BuildContext context) {
    final p = MaabTheme.paletteOf(context);
    final data = MushafData.i;
    final pc = _pc;
    final surahs = data.loaded ? data.surahsOn(_page) : const <int>[];
    final title = surahs.isEmpty
        ? 'المصحف'
        : 'سورة ${QuranRepo.i.surah(surahs.first).shortName}';
    return Scaffold(
      backgroundColor: p.bg,
      appBar: PreferredSize(
        preferredSize: const Size.fromHeight(80),
        child: SafeArea(
          bottom: false,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(12, 8, 12, 6),
            child: Container(
              height: 62,
              padding: const EdgeInsets.symmetric(horizontal: 8),
              decoration: BoxDecoration(
                gradient: MaabGradients.cardGreen,
                borderRadius: BorderRadius.circular(20),
              ),
              child: Stack(
                alignment: Alignment.center,
                children: [
                  Text(
                    title,
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      fontFamily: MaabFonts.ui,
                      fontSize: 21,
                      fontWeight: FontWeight.w700,
                      color: Colors.white,
                    ),
                  ),
                  // شريط العلامة: بيثبّت الموضع الحالي كعلامة يدوية.
                  Align(
                    alignment: AlignmentDirectional.centerStart,
                    child: IconButton(
                      tooltip: 'حطّ علامة هنا',
                      onPressed: () async {
                        final state = AppScope.of(context);
                        // مفتاح الآية لازم يكون معروف؛ لو الصفحة لسه ما
                        // اتحمّلتش بنكتب علامة بلا آية («الآية ٠») — فبنرفض.
                        final key = MushafData.i.ayahKeys.length >= _page
                            ? MushafData.i.ayahKeys[_page - 1]
                                .expand((l) => l)
                                .firstWhere((k) => k > 0, orElse: () => 0)
                            : 0;
                        if (key <= 0) {
                          if (context.mounted) {
                            ScaffoldMessenger.maybeOf(context)?.showSnackBar(
                              const SnackBar(
                                  content: Text('لسه ما قدرناش نحدّد الآية هنا')),
                            );
                          }
                          return;
                        }
                        String? name;
                        try {
                          name = QuranRepo.i.surah(key ~/ 1000).shortName;
                        } catch (_) {}
                        await state.setBookmark(
                          _page,
                          key ~/ 1000,
                          key % 1000,
                          surahName: name,
                        );
                        if (context.mounted) {
                          ScaffoldMessenger.maybeOf(context)?.showSnackBar(
                            const SnackBar(content: Text('اتحطّت علامة هنا')),
                          );
                        }
                      },
                      icon: const Icon(Icons.bookmark_add_rounded),
                      color: Colors.white,
                    ),
                  ),
                  Align(
                    alignment: AlignmentDirectional.centerEnd,
                    child: InkWell(
                      onTap: _playSurah,
                      customBorder: const CircleBorder(),
                      child: Container(
                        width: 40,
                        height: 40,
                        decoration: const BoxDecoration(
                            color: Colors.white, shape: BoxShape.circle),
                        child: const Icon(Icons.play_arrow_rounded,
                            color: MaabColors.green700, size: 26),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
      body: pc == null
          ? const SizedBox.shrink()
          : Column(
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(12, 4, 12, 0),
                  child: Row(
                    children: [
                      MaabChip(
                        label: 'قراءة',
                        gold: true,
                        selected: true,
                        onTap: () {},
                      ),
                      const SizedBox(width: 8),
                      MaabChip(label: 'صوتي', onTap: _playSurah),
                      const SizedBox(width: 8),
                      MaabChip(label: 'فهرس', onTap: _surahSheet),
                    ],
                  ),
                ),
                Expanded(
                  child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onHorizontalDragStart: (_) => _dragDx = 0,
              onHorizontalDragUpdate: (d) => _dragDx += d.delta.dx,
              onHorizontalDragEnd: _onDragEnd,
              child: SafeArea(
                top: false,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(10, 8, 10, 4),
                  child: PageView.builder(
                    controller: pc,
                    physics: const NeverScrollableScrollPhysics(),
                    itemCount: data.pageCount,
                    onPageChanged: _onPageChanged,
                    itemBuilder: (context, i) => _pageView(i + 1),
                  ),
                ),
              ),
                  ),
                  ),
                ],
              ),
      // الشريط السفلي واحد للتطبيق كله؛ هنا المشغّل بس، وأزرار
      // قراءة/صوتي/فهرس بقت تحكّم جوه الشاشة نفسها.
      bottomNavigationBar: MaabPlayerBar(onOpen: _playSurah),
    );
  }
}

/// ورقة البحث عن سورة: بالاسم من غير تشكيل أو برقم السورة (عربي أو إنجليزي)،
/// وبترجّع رقم السورة اللي اتختارت.
class _SurahSheet extends StatefulWidget {
  const _SurahSheet();

  @override
  State<_SurahSheet> createState() => _SurahSheetState();
}

class _SurahSheetState extends State<_SurahSheet> {
  final _ctrl = TextEditingController();
  String _query = '';

  static const _eastern = '٠١٢٣٤٥٦٧٨٩';

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  static List<Surah> _filter(List<Surah> all, String raw) {
    final q = raw.trim();
    if (q.isEmpty) return all;
    final name = QuranRepo.normalize(q);
    final digits = q.replaceAllMapped(RegExp('[٠-٩]'), (m) => '${_eastern.indexOf(m[0]!)}');
    final number = RegExp(r'^\d+$').hasMatch(digits) ? digits.replaceFirst(RegExp(r'^0+'), '') : '';
    return [
      for (final s in all)
        if ((name.isNotEmpty && QuranRepo.normalize(s.shortName).contains(name)) ||
            (number.isNotEmpty && '${s.n}'.startsWith(number)))
          s,
    ];
  }

  @override
  Widget build(BuildContext context) {
    final p = MaabTheme.paletteOf(context);
    final theme = Theme.of(context);
    final all = [for (var s = 1; s <= 114; s++) QuranRepo.i.surah(s)];
    final hits = _filter(all, _query);
    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom),
      child: SizedBox(
        height: MediaQuery.of(context).size.height * 0.66,
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 10),
              child: TextField(
                controller: _ctrl,
                autofocus: true,
                textInputAction: TextInputAction.search,
                onChanged: (v) => setState(() => _query = v),
                decoration: InputDecoration(
                  hintText: 'ابحث باسم السورة أو رقمها',
                  prefixIcon: const Icon(Icons.search_rounded),
                  filled: true,
                  fillColor: p.surfaceAlt,
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: BorderSide(color: p.gold.withValues(alpha: 0.35)),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: BorderSide(color: p.gold.withValues(alpha: 0.8)),
                  ),
                ),
              ),
            ),
            Expanded(
              child: hits.isEmpty
                  ? const MaabStateView.empty(
                      title: 'مفيش سورة بالاسم أو الرقم ده',
                      message: 'اكتب اسم السورة أو رقمها من ١ لـ١١٤.',
                      icon: Symbols.search_off,
                    )
                  : ListView.builder(
                      itemCount: hits.length,
                      itemBuilder: (context, i) {
                        final s = hits[i];
                        return ListTile(
                          leading: Text(
                            ar(s.n),
                            style: TextStyle(color: p.goldInk, fontWeight: FontWeight.w700),
                          ),
                          title: Text(
                            s.shortName,
                            style: TextStyle(fontFamily: AppTheme.quranFont, fontSize: 23),
                          ),
                          subtitle: Text(
                            '${ar(s.ayahCount)} آية',
                            style: theme.textTheme.bodySmall?.copyWith(color: p.muted),
                          ),
                          onTap: () => Navigator.of(context).pop(s.n),
                        );
                      },
                    ),
            ),
          ],
        ),
      ),
    );
  }
}

/// شريط المشغّل الصغير: زر تشغيل، شريط تقدّم بيتسحب، الوقت، واسم القارئ.
/// بيظهر بس لما يكون فيه حاجة شغالة، وبيختفي طول ما شيت المشغّل مفتوح.
class MaabPlayerBar extends StatefulWidget {
  const MaabPlayerBar({super.key, this.onOpen});

  final VoidCallback? onOpen;

  @override
  State<MaabPlayerBar> createState() => _MaabPlayerBarState();
}

class _MaabPlayerBarState extends State<MaabPlayerBar> {
  final AudioController _c = AudioController.i;

  @override
  void initState() {
    super.initState();
    _c.addListener(_tick);
    playerSheetOpen.addListener(_tick);
  }

  @override
  void dispose() {
    _c.removeListener(_tick);
    playerSheetOpen.removeListener(_tick);
    super.dispose();
  }

  void _tick() {
    if (mounted) setState(() {});
  }

  static String _mmss(Duration d) {
    final m = d.inMinutes.remainder(60).toString().padLeft(2, '0');
    final s = d.inSeconds.remainder(60).toString().padLeft(2, '0');
    return '$m:$s';
  }

  @override
  Widget build(BuildContext context) {
    final p = MaabTheme.paletteOf(context);
    final item = _c.current;
    if (playerSheetOpen.value) return const SizedBox.shrink();
    final playing = item != null && _c.player.playing;
    final reciter = RecitersRepo.i.byKeyOrNull(AppScope.of(context).reciterKey);
    final name = item == null
        ? 'القارئ: ${reciter?.name ?? 'اختر قارئًا'}'
        : (item.subtitle.isEmpty ? item.title : item.subtitle);
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 2, 12, 6),
      child: Material(
        color: p.isDark ? p.surfaceAlt : p.surface,
        borderRadius: BorderRadius.circular(18),
        child: InkWell(
          onTap: widget.onOpen,
          borderRadius: BorderRadius.circular(18),
          child: Container(
            padding: const EdgeInsets.fromLTRB(10, 8, 10, 8),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: p.gold.withValues(alpha: 0.32)),
            ),
            child: Row(
              children: [
                Flexible(
                  child: Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                    decoration: BoxDecoration(
                      color: p.surface,
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(
                          color: p.gold.withValues(alpha: 0.75)),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.headphones_rounded,
                            size: 13, color: p.goldInk),
                        const SizedBox(width: 4),
                        Flexible(
                          child: Text(
                            name,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontFamily: MaabFonts.ui,
                              fontSize: 10.5,
                              fontWeight: FontWeight.w600,
                              color: p.goldInk,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      SizedBox(
                        height: 24,
                        child: StreamBuilder<Duration>(
                          stream: _c.player.positionStream,
                          builder: (context, snap) {
                            final pos = snap.data ?? Duration.zero;
                            final total = _c.player.duration ?? Duration.zero;
                            final maxMs = total.inMilliseconds.toDouble();
                            final value =
                                pos.inMilliseconds.clamp(0, total.inMilliseconds).toDouble();
                            return Row(
                              children: [
                                Expanded(
                                  child: SliderTheme(
                                    data: SliderTheme.of(context).copyWith(
                                      trackHeight: 3,
                                      thumbShape: const RoundSliderThumbShape(
                                          enabledThumbRadius: 6),
                                      overlayShape: SliderComponentShape.noOverlay,
                                      activeTrackColor: MaabColors.green700,
                                      inactiveTrackColor: p.border,
                                      thumbColor: p.gold,
                                    ),
                                    child: Slider(
                                      value: maxMs <= 0 ? 0 : value,
                                      max: maxMs <= 0 ? 1 : maxMs,
                                      onChanged: maxMs <= 0
                                          ? null
                                          : (x) => _c.player
                                              .seek(Duration(milliseconds: x.round())),
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 4),
                                Text(
                                  '${_mmss(pos)} / ${_mmss(total)}',
                                  style: TextStyle(
                                    fontFamily: MaabFonts.ui,
                                    fontSize: 10,
                                    color: p.muted,
                                  ),
                                ),
                              ],
                            );
                          },
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 6),
                // الزرار ظاهر دايمًا: بمزيكا بيوقف/يكمّل، ومن غير مزيكا بيفتح
                // منتقي القارئ بدل ما يختفي.
                _PlayButton(
                  playing: playing,
                  enabled: item != null || widget.onOpen != null,
                  onTap: item != null ? _c.toggle : (widget.onOpen ?? () {}),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _PlayButton extends StatelessWidget {
  const _PlayButton({
    required this.playing,
    required this.onTap,
    this.enabled = true,
  });

  final bool playing;
  final VoidCallback onTap;
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    return Opacity(
      opacity: enabled ? 1.0 : 0.4,
      child: InkWell(
        onTap: enabled ? onTap : null,
        customBorder: const CircleBorder(),
        child: Container(
          width: 38,
          height: 38,
          decoration: const BoxDecoration(color: MaabColors.green700, shape: BoxShape.circle),
          child: Icon(
            playing ? Icons.pause_rounded : Icons.play_arrow_rounded,
            size: 22,
            color: Colors.white,
          ),
        ),
      ),
    );
  }

}
