import 'dart:async';

import 'package:flutter/material.dart';
import 'package:share_plus/share_plus.dart';
import 'package:scrollable_positioned_list/scrollable_positioned_list.dart';

import '../../core/format.dart';
import '../../data/ayah_audio.dart';
import '../../data/ayah_timing.dart';
import '../../data/content.dart';
import '../../data/models.dart';
import '../../data/reciters_repo.dart';
import '../../theme/app_theme.dart';
import '../../theme/maab_theme.dart';
import 'moshaf_sync.dart';
import 'player.dart';

/// كيف تُبنى المزامنة لهذا الشيخ:
/// - [timing]: ملف سورة كامل من mp3quran + توقيتات لكل آية.
/// - [perAyah]: ملف مستقل لكل آية من everyayah.
/// - [none]: لا توقيت ولا ملفات آية-بآية، فنقولها بصراحة ولا نُخمّن.
enum SyncMode { timing, perAyah, none }

/// مشغل شاشة القراءة: هيدر السورة والقارئ، بطاقة الآية الجارية، شريط التقدم،
/// أزرار التكرار والسابق والتشغيل والتالي، وطيّ الهيدر وإظهار/إخفاء النص.
class AyahPlayerScreen extends StatefulWidget {
  const AyahPlayerScreen({
    super.key,
    required this.reciter,
    required this.surah,
    this.startAyah = 1,
    this.timingsOverride,
    this.showBackdrop = true,
    this.positionOverride,
    this.durationOverride,
  });

  final Reciter reciter;
  final Surah surah;

  /// يبدأ التشغيل من الآية دي (من القارئ لما يدوس على سطر).
  final int startAyah;

  /// للاختبار فقط: توقيتات وموضع وصوت جاهزة بدل تشغيل صوت حقيقي، لإثبات أن
  /// الآية الظاهرة تتغير مع الموضع.
  final List<AyahTiming>? timingsOverride;

  /// خلفية الشيت (قائمة الآيات). الاختبارات الذهبية بتطفيها عشان الصورة
  /// تبقى ثابتة، والتطبيق دايمًا شغال بيها.
  final bool showBackdrop;
  final ValueNotifier<Duration>? positionOverride;
  final Duration? durationOverride;

  @override
  State<AyahPlayerScreen> createState() => _AyahPlayerScreenState();
}

class _AyahPlayerScreenState extends State<AyahPlayerScreen>
    with SingleTickerProviderStateMixin {
  late AnimationController _spin = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 14),
  );

  void _onFakePos() {
    final p = widget.positionOverride?.value ?? Duration.zero;
    setState(() => _pos = p);
    final n = AyahTiming.at(_timings!, p)?.ayah;
    if (n != null) _setCurrent(n);
  }

  final AudioController _audio = AudioController.i;
  final ItemScrollController _items = ItemScrollController();

  late final SyncMode _mode;

  MoshafSync? _sync;
  List<AyahTiming>? _timings;

  int _current = 1;
  bool _showText = true;
  final bool _listOpen = false;
  bool _busy = true;
  bool _gap = false;
  String? _error;

  Duration _pos = Duration.zero;
  Duration _dur = Duration.zero;

  StreamSubscription<Duration>? _posSub;
  StreamSubscription<Duration?>? _durSub;

  Surah get _surah => widget.surah;
  Reciter get _reciter => widget.reciter;

  @override
  void initState() {
    super.initState();
    playerSheetOpen.value = true;
    _current = widget.startAyah.clamp(1, _surah.ayahCount);
    nowPlayingAyah.value = (_surah.n, _current);
    // لو السورة ناقصة آية-بآية عند الشيخ ده، منقفش في طريق مسدود:
    // بنشغّل السورة كاملة من mp3quran ونقول للمستخدم ليه.
    _gap = widget.timingsOverride == null &&
        AyahAudio.missingSurah(_reciter.key, _surah.n);
    _mode = widget.timingsOverride != null
        ? SyncMode.timing
        : (AyahAudio.hasAyahAudio(_reciter.key) && !_gap)
        ? SyncMode.perAyah
        : (AyahTimingRepo.i.hasTiming(_reciter.key)
              ? SyncMode.timing
              : SyncMode.none);

    if (widget.timingsOverride != null) {
      _timings = widget.timingsOverride;
      _busy = false;
      _dur = widget.durationOverride ?? Duration.zero;
      widget.positionOverride?.addListener(_onFakePos);
      _onFakePos();
      _spin = AnimationController(
        vsync: this,
        duration: const Duration(seconds: 14),
      );
      return;
    }

    _posSub = _audio.player.positionStream.listen((p) {
      if (mounted) setState(() => _pos = p);
    });
    _durSub = _audio.player.durationStream.listen((d) {
      if (mounted) setState(() => _dur = d ?? Duration.zero);
    });
    _audio.addListener(_onAudio);
    _audio.addListener(_syncSpin);
    _start();
  }

  @override
  void dispose() {
    playerSheetOpen.value = false;
    nowPlayingAyah.value = null;
    widget.positionOverride?.removeListener(_onFakePos);
    _audio.removeListener(_syncSpin);
    _spin.dispose();
    _audio.removeListener(_onAudio);
    _posSub?.cancel();
    _durSub?.cancel();
    _sync?.dispose();
    super.dispose();
  }

  void _syncSpin() {
    if (!mounted) return;
    if (_audio.player.playing && !_spin.isAnimating) {
      _spin.repeat();
    } else if (!_audio.player.playing && _spin.isAnimating) {
      _spin.stop();
    }
  }

  void _onAudio() {
    if (!mounted) return;
    if (_mode == SyncMode.perAyah) {
      final n = _audio.index + 1;
      if (n != _current && n <= _surah.ayahCount) _setCurrent(n);
    }
  }

  void _setCurrent(int n) {
    if (n == _current) return;
    nowPlayingAyah.value = (_surah.n, n);
    setState(() => _current = n);
    _scrollToCurrent();
  }

  void _scrollToCurrent() {
    if (!_listOpen) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || !_items.isAttached) return;
      final i = _current - 1;
      if (i < 0 || i >= _surah.ayahCount) return;
      _items.scrollTo(
        index: i,
        duration: const Duration(milliseconds: 350),
        curve: Curves.easeOut,
        alignment: 0.25,
      );
    });
  }

  Future<void> _start() async {
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      if (_mode == SyncMode.perAyah) {
        final items = <AudioItem>[];
        for (final a in _surah.ayahs) {
          final url = AyahAudio.url(
            reciterKey: _reciter.key,
            surah: _surah.n,
            ayah: a.n,
          );
          if (url == null) continue;
          items.add(
            AudioItem(
              id: url,
              title: 'آية ${ar(a.n)}',
              subtitle: _reciter.name,
              url: url,
            ),
          );
        }
        if (items.isEmpty) throw StateError('no ayah audio');
        await _audio.playQueue(items, 0);
      } else {
        await _audio.playSurah(_reciter, _surah);
        if (_mode == SyncMode.timing) {
          _timings = await AyahTimingRepo.i.load(
            reciterKey: _reciter.key,
            surah: _surah.n,
          );
          final sync = MoshafSync(reciterKey: _reciter.key, surah: _surah.n);
          sync.addListener(() {
            final n = sync.currentAyah;
            if (n != null) _setCurrent(n);
          });
          _sync = sync;
          await sync.attach(_audio.player.positionStream);
        }
      }
    } catch (_) {
      _error = 'تعذّر تشغيل التلاوة. اتأكد من الإنترنت وحاول تاني.';
    }
    if (mounted) setState(() => _busy = false);
    if (widget.startAyah > 1 && mounted) await _seekAyah(widget.startAyah);
  }

  /// يبدأ الآية [n] من أولها.
  Future<void> _seekAyah(int n) async {
    if (n < 1 || n > _surah.ayahCount) return;
    _setCurrent(n);
    if (_mode == SyncMode.perAyah) {
      await _audio.jumpTo(n - 1);
      return;
    }
    if (_mode == SyncMode.timing) {
      final list = _timings;
      if (list == null) return;
      for (final t in list) {
        if (t.ayah == n) {
          await _audio.player.seek(Duration(milliseconds: t.startMs));
          return;
        }
      }
    }
  }

  Future<void> _toggleRepeat() async {
    await _audio.setMode(
      _audio.mode == PlayMode.repeatOne
          ? PlayMode.sequential
          : PlayMode.repeatOne,
    );
    setState(() {});
  }

  Future<void> _togglePlay() async {
    if (_busy) return;
    await _audio.toggle();
    setState(() {});
  }

  Ayah get _ayah => _surah.ayahs[(_current - 1).clamp(0, _surah.ayahCount - 1)];

  String get _sourceLabel => switch (_mode) {
    SyncMode.timing => 'المصدر: mp3quran.net',
    SyncMode.perAyah => 'المصدر: everyayah.com',
    SyncMode.none => 'المصدر: mp3quran.net',
  };

  String _clock(Duration d) => clockLatin(d);

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final playing = widget.timingsOverride != null
        ? false
        : _audio.player.playing;
    // مصدر واحد للمدة: القيمة الحيّة من المشغّل، والحالة المحفوظة للتجارب فقط.
    final liveDur = widget.durationOverride == null ? _audio.player.duration : null;
    final dur = (liveDur != null && liveDur > Duration.zero) ? liveDur : _dur;
    final pos = widget.positionOverride == null ? _audio.player.position : _pos;
    final total = dur.inMilliseconds == 0 ? 1 : dur.inMilliseconds;
    final value = pos.inMilliseconds.clamp(0, total).toDouble();
    final remaining = dur - pos;

    return Scaffold(
      body: SafeArea(
        child: Stack(
          children: [
            if (widget.showBackdrop)
            Positioned.fill(
              child: Column(
                children: [
                  if (_gap) _gapNote(theme),
                  if (_mode == SyncMode.none && !_gap) _noSyncNote(theme),
                  if (_error != null) _errorNote(theme),
                  // مفيش توقيت: النص كله في الكارت اللي تحت، فمفيش داعي
                  // لتكراره هنا ولا لحاجة واقفة مكانه.
                  Expanded(
                    child: _mode == SyncMode.none
                        ? const SizedBox.shrink()
                        : _ayahList(theme),
                  ),
                ],
              ),
            ),
            Align(
              alignment: Alignment.bottomCenter,
              child: _sheet(
                theme,
                playing: playing,
                total: total,
                value: value,
                remaining: remaining,
                position: pos,
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// قرص دائري بصورة القارئ يلفّ أثناء التلاوة (أو حرفه الأول إن لم تتوفر صورة).
  Widget _disc({double radius = 30}) {
    final p = MaabTheme.paletteOf(context);
    final path = RecitersRepo.i.photos[_reciter.key]?['p'];
    final inner = (path != null && path.isNotEmpty)
        ? CircleAvatar(radius: radius, backgroundImage: AssetImage(path))
        : CircleAvatar(
            radius: 30,
            backgroundColor: p.surfaceAlt,
            child: Text(
              _reciter.name.isEmpty ? '؟' : _reciter.name.substring(0, 1),
              style: TextStyle(
                fontFamily: AppTheme.quranFont,
                fontSize: radius * 0.85,
                color: p.text,
              ),
            ),
          );
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        border: Border.all(color: p.gold.withValues(alpha: 0.7), width: 1.5),
      ),
      // في وضع التجربة القرص ثابت، وإلا دوران الأنيميشن بيخلّي الصورة
      // الذهبية تختلف من تشغيل لتشغيل.
      child: widget.timingsOverride != null
          ? inner
          : RotationTransition(turns: _spin, child: inner),
    );
  }

  /// الشيت السفلي: المشغل الوحيد. مقبض، هيدر (صورة القارئ + السورة والمدى +
  /// اسم القارئ + عين النص)، كارت الآية، شريط التقدم بالوقتين، صف النقل،
  /// وصف إجراءات صغيرة — كلها من اللي التطبيق بيعمله فعلًا.
  Widget _sheet(
    ThemeData theme, {
    required bool playing,
    required int total,
    required double value,
    required Duration remaining,
    required Duration position,
  }) {
    final p = MaabTheme.paletteOf(context);
    return Container(
      decoration: BoxDecoration(
        color: p.bg,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(26)),
        border: Border(top: BorderSide(color: p.border)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.12),
            blurRadius: 22,
            offset: const Offset(0, -6),
          ),
        ],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Padding(
            padding: const EdgeInsets.only(top: 10, bottom: 8),
            child: Container(
              width: 44,
              height: 4,
              decoration: BoxDecoration(
                color: p.muted.withValues(alpha: 0.45),
                borderRadius: BorderRadius.circular(4),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(14, 0, 14, 2),
            child: Row(
              children: [
                _disc(radius: 24),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Flexible(
                            child: Text(
                              _surah.shortName,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: theme.textTheme.titleSmall?.copyWith(
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                          const SizedBox(width: 5),
                          // كل جزء في Text لوحده جوه صف LTR: كده ترتيب
                          // ١-٧ مش خاضع لإعادة ترتيب الـbidi خالص.
                          Directionality(
                            textDirection: TextDirection.ltr,
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                for (final part in [
                                  '(',
                                  ar(_current),
                                  '-',
                                  ar(_surah.ayahCount),
                                  ')',
                                ])
                                  Text(
                                    part,
                                    style: theme.textTheme.titleSmall
                                        ?.copyWith(
                                          fontWeight: FontWeight.w700,
                                        ),
                                  ),
                              ],
                            ),
                          ),
                        ],
                      ),
                      Text(
                        _reciter.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.labelMedium?.copyWith(
                          color: p.goldInk,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      Text(
                        _sourceLabel,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(fontSize: 10, color: p.muted),
                      ),
                    ],
                  ),
                ),
                IconButton(
                  tooltip: _showText ? 'إخفاء النص' : 'إظهار النص',
                  onPressed: () => setState(() => _showText = !_showText),
                  icon: Icon(
                    _showText
                        ? Icons.visibility_rounded
                        : Icons.visibility_off_rounded,
                    color: p.muted,
                  ),
                ),
              ],
            ),
          ),
          if (_showText)
            ConstrainedBox(
              // الكارت بيبقى أطول لما مفيش توقيت، لأنه وقتها هو مكان القراءة.
              constraints: BoxConstraints(
                maxHeight: _mode == SyncMode.none ? 260 : 150,
              ),
              child: SingleChildScrollView(child: _currentCard(theme)),
            ),
          _controls(
            theme,
            playing: playing,
            total: total,
            value: value,
            remaining: remaining,
            position: position,
          ),
          _actionsRow(theme),
        ],
      ),
    );
  }

  Widget _actionsRow(ThemeData theme) {
    final bottom = MediaQuery.of(context).viewPadding.bottom;
    return Padding(
      padding: EdgeInsets.fromLTRB(6, 0, 6, 4 + bottom),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceAround,
        children: [
          Expanded(
            child: _action(
              Icons.stop_circle_outlined,
              'إيقاف',
              () => _audio.stop(),
            ),
          ),
          Expanded(
            child: _action(Icons.timer_outlined, 'مؤقت النوم', _sleepSheet),
          ),
          Expanded(
            child: _action(Icons.share_outlined, 'مشاركة', _shareVerse),
          ),
          Expanded(
            child: _action(Icons.menu_book_outlined, 'التدبر', _tafsirSheet),
          ),
        ],
      ),
    );
  }

  Widget _action(IconData icon, String label, VoidCallback onTap) {
    final p = MaabTheme.paletteOf(context);
    return InkWell(
      borderRadius: BorderRadius.circular(14),
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 22, color: p.muted),
            const SizedBox(height: 3),
            Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: Theme.of(context).textTheme.labelSmall?.copyWith(color: p.muted),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _shareVerse() async {
    final text = '${_ayah.text}\n\n${_surah.shortName} · ${ar(_ayah.n)}\n${_reciter.name}';
    await SharePlus.instance.share(ShareParams(text: text));
  }

  Future<void> _sleepSheet() async {
    await showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      builder: (ctx) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            for (final m in const [10, 20, 30, 45, 60])
              ListTile(
                dense: true,
                title: Text('يتوقف بعد ${ar(m)} دقيقة'),
                onTap: () {
                  _audio.setSleep(Duration(minutes: m));
                  Navigator.of(ctx).pop();
                },
              ),
            if (_audio.sleepAt != null)
              ListTile(
                dense: true,
                leading: const Icon(Icons.close_rounded),
                title: const Text('إلغاء المؤقت'),
                onTap: () {
                  _audio.setSleep(null);
                  Navigator.of(ctx).pop();
                },
              ),
          ],
        ),
      ),
    );
  }

  Future<void> _tafsirSheet() async {
    final t = ContentRepo.i.tafsirOf(_surah.n, _ayah.n);
    await showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(18, 0, 18, 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('تدبر الآية', style: Theme.of(ctx).textTheme.titleMedium),
              const SizedBox(height: 8),
              Flexible(
                child: SingleChildScrollView(
                  child: Text(
                    t ?? 'مفيش تدبر متاح لهذه الآية عندنا.',
                    style: Theme.of(
                      ctx,
                    ).textTheme.bodyMedium?.copyWith(height: 1.9),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _noSyncNote(ThemeData theme) {
    final p = MaabTheme.paletteOf(context);
    return Container(
    width: double.infinity,
    color: p.surfaceAlt,
    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
    child: Row(
      children: [
        Icon(Icons.info_outline_rounded, size: 16, color: p.goldInk),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            'التلوين الآية بآية غير متاح مع تسجيل الشيخ ده، والنص تحت للقراءة مع التلاوة.',
            style: theme.textTheme.labelSmall?.copyWith(
              color: p.goldInk,
              height: 1.5,
            ),
          ),
        ),
      ],
    ),
  );
  }

  Widget _gapNote(ThemeData theme) {
    final p = MaabTheme.paletteOf(context);
    return Container(
    width: double.infinity,
    color: p.surfaceAlt,
    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
    child: Row(
      children: [
        Icon(Icons.info_outline_rounded, size: 16, color: p.goldInk),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            'التلوين الآية بآية غير متاح لهذه التلاوة، والتلاوة شغالة كاملة.',
            style: theme.textTheme.labelSmall?.copyWith(
              color: p.goldInk,
              height: 1.5,
            ),
          ),
        ),
      ],
    ),
  );
  }

  Widget _errorNote(ThemeData theme) {
    final p = MaabTheme.paletteOf(context);
    return Container(
    width: double.infinity,
    color: p.bad.withValues(alpha: 0.10),
    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
    child: Row(
      children: [
        Expanded(
          child: Text(
            _error!,
            style: theme.textTheme.labelSmall?.copyWith(color: p.bad),
          ),
        ),
        TextButton(onPressed: _start, child: const Text('حاول تاني')),
      ],
    ),
  );
  }

  Widget _currentCard(ThemeData theme) {
    final p = MaabTheme.paletteOf(context);
    final ayah = _ayah;
    // من غير توقيت مفيش «آية جارية»، فالكارت بيعرض نص السورة كله للقراءة مع
    // الصوت: بيسكرول، ومن غير تظليل ومن غير ما يدّعي إنه متزامن.
    final noSync = _mode == SyncMode.none;
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 8),
      child: Align(
        alignment: Alignment.center,
        child: Container(
          width: double.infinity,
          constraints: BoxConstraints(
            minHeight: 96,
            maxHeight: noSync ? 240 : 132,
          ),
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
          decoration: BoxDecoration(
            color: p.surface,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: p.gold.withValues(alpha: 0.35)),
            boxShadow: [
              BoxShadow(
                color: p.text.withValues(alpha: 0.06),
                blurRadius: 18,
                offset: const Offset(0, 6),
              ),
            ],
          ),
          // كارت مضغوط زي المرجع: بيسيب باقي الشيت للنقل والإجراءات،
          // والآية الطويلة بتسكرول جواه بدل ما تتقص.
          child: LayoutBuilder(
            builder: (context, box) => SingleChildScrollView(
              child: ConstrainedBox(
                // بنملّي ارتفاع الكارت عشان النص يتوسّط رأسيًا،
                // ولو الآية طويلة بيسكرول من غير ما تتقص.
                constraints: BoxConstraints(minHeight: box.maxHeight),
                child: Center(
                  child: Text(
                    noSync
                        ? [
                            for (final a in _surah.ayahs)
                              '${a.text} ﴿${ar(a.n)}﴾',
                          ].join(' ')
                        : (_showText
                              ? '${ayah.text} ﴿${ar(ayah.n)}﴾'
                              : '••••••••'),
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontFamily: AppTheme.quranFont,
                      fontSize: 19,
                      height: 1.9,
                      color: p.text,
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _ayahList(ThemeData theme) {
    final p = MaabTheme.paletteOf(context);
    return ScrollablePositionedList.builder(
      itemScrollController: _items,
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
      itemCount: _surah.ayahCount,
      itemBuilder: (context, i) {
        final a = _surah.ayahs[i];
        final on = a.n == _current;
        return Padding(
          padding: const EdgeInsets.only(bottom: 8),
          child: Material(
            color: on ? p.surfaceAlt : Colors.transparent,
            borderRadius: BorderRadius.circular(14),
            child: InkWell(
              borderRadius: BorderRadius.circular(14),
              onTap: () => _seekAyah(a.n),
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 8,
                ),
                child: Text.rich(
                  TextSpan(
                    children: [
                      TextSpan(text: '${a.text} '),
                      TextSpan(
                        text: '﴿${ar(a.n)}﴾',
                        style: TextStyle(
                          color: p.goldInk,
                          fontSize: 15,
                          fontFamily: AppTheme.quranFont,
                        ),
                      ),
                    ],
                  ),
                  style: TextStyle(
                    fontFamily: AppTheme.quranFont,
                    fontSize: 19,
                    height: 2.0,
                    color: p.text,
                    fontWeight: on ? FontWeight.w600 : FontWeight.normal,
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _controls(
    ThemeData theme, {
    required bool playing,
    required int total,
    required double value,
    required Duration remaining,
    required Duration position,
  }) {
    final p = MaabTheme.paletteOf(context);
    final canSeek = _mode != SyncMode.none;
    return Container(
      padding: const EdgeInsets.fromLTRB(12, 6, 12, 14),
      decoration: BoxDecoration(
        color: p.bg,
        border: Border(top: BorderSide(color: p.border)),
      ),
      child: Column(
        children: [
          Slider(
            value: value,
            max: total.toDouble(),
            onChanged: _busy
                ? null
                : (v) => _audio.player.seek(Duration(milliseconds: v.round())),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 6),
            child: Row(
              children: [
                Directionality(
                  textDirection: TextDirection.ltr,
                  child: Text(
                    '-${_clock(remaining.isNegative ? Duration.zero : remaining)}',
                    style: theme.textTheme.labelSmall?.copyWith(color: p.muted),
                  ),
                ),
                const Spacer(),
                Directionality(
                  textDirection: TextDirection.ltr,
                  child: Text(
                    _clock(position),
                    style: theme.textTheme.labelSmall?.copyWith(color: p.muted),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 2),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              IconButton(
                tooltip: 'تكرار الآية',
                onPressed: _toggleRepeat,
                icon: Icon(
                  _audio.mode == PlayMode.repeatOne
                      ? Icons.repeat_one_rounded
                      : Icons.repeat_rounded,
                ),
                color: _audio.mode == PlayMode.repeatOne ? p.goldInk : p.muted,
              ),
              IconButton(
                tooltip: 'الآية السابقة',
                iconSize: 30,
                onPressed: _busy || !canSeek || _current <= 1
                    ? null
                    : () => _seekAyah(_current - 1),
                icon: const Icon(
                  Icons.skip_next_rounded,
                  textDirection: TextDirection.ltr,
                ),
              ),
              const SizedBox(width: 6),
              // الزر ظاهر دايمًا، ووقت التحميل بيدور جواه سبينر
              // بدل ما يختفي ويبان مكانه قوس ناقص.
              SizedBox(
                width: 60,
                height: 60,
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    IconButton.filled(
                      onPressed: _busy ? null : _togglePlay,
                      iconSize: 34,
                      style: IconButton.styleFrom(
                        backgroundColor: p.gold,
                        // نص أخضر غامق ثابت على الذهبي في الوضعين، مثل MaabGoldButton.
                        foregroundColor: MaabColors.green900,
                        disabledBackgroundColor:
                            p.gold.withValues(alpha: 0.45),
                        disabledForegroundColor: p.bg,
                        minimumSize: const Size(56, 56),
                      ),
                      icon: Icon(
                        playing
                            ? Icons.pause_rounded
                            : Icons.play_arrow_rounded,
                      ),
                    ),
                    if (_busy)
                      SizedBox(
                        width: 46,
                        height: 46,
                        child: CircularProgressIndicator(
                          strokeWidth: 2.4,
                          color: p.onGreen,
                        ),
                      ),
                  ],
                ),
              ),
              const SizedBox(width: 6),
              IconButton(
                tooltip: 'الآية التالية',
                iconSize: 30,
                onPressed: _busy || !canSeek || _current >= _surah.ayahCount
                    ? null
                    : () => _seekAyah(_current + 1),
                icon: const Icon(
                  Icons.skip_previous_rounded,
                  textDirection: TextDirection.ltr,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

