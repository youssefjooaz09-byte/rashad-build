import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'dart:async';

import 'package:just_audio/just_audio.dart';

import '../quran/player.dart';

import '../../core/app_state.dart';
import '../../core/format.dart';
import '../../data/content.dart';
import '../../data/extra_repo.dart';
import '../../data/radio_sources.dart';
import '../../theme/maab_theme.dart';
import '../../theme/maab_widgets.dart';
import '../circles/circles_screens.dart' show openUrl, tile;
import '../library/library_screen.dart' show BooksScreen;

/// رابط تحميل الـAPK الثابت (للمشاركة).
const String kApkUrl =
    'https://youssefjooaz09-byte.github.io/basair/basair-latest.apk';
const String kSiteUrl =
    'https://youssefjooaz09-byte.github.io/amal-liakhirtak/';

/// صفحة سياسة الخصوصية على الموقع.
const String kPrivacyUrl =
    'https://youssefjooaz09-byte.github.io/amal-liakhirtak/privacy.html';
const String kFacebook = 'https://www.facebook.com/share/1G125uLmT7/';

// --------------------------------------------------------------------- radio

class RadioScreen extends StatefulWidget {
  const RadioScreen({super.key});
  @override
  State<RadioScreen> createState() => _RadioScreenState();
}

class _RadioScreenState extends State<RadioScreen> {
  final AudioController _audio = AudioController.i;

  /// المصدر الحالي، والمصادر اللي اتجربت في المحاولة الحالية.
  int _src = 0;
  final Set<int> _tried = <int>{};
  bool _starting = false;
  bool _allFailed = false;
  bool _slow = false;

  Timer? _slowTimer;
  Timer? _stallTimer;
  Duration _lastPos = Duration.zero;
  int _stuckTicks = 0;

  RadioSource get _source => kRadioSources[_src];

  bool get _isRadio => _audio.current?.id.startsWith('radio:') ?? false;
  bool get _playing =>
      _isRadio &&
      _audio.player.playing &&
      _audio.player.processingState == ProcessingState.ready;
  bool get _connecting =>
      !_playing &&
      !_allFailed &&
      (_starting ||
          (_isRadio &&
              _audio.error == null &&
              (_audio.loading ||
                  _audio.player.playing ||
                  _audio.player.processingState == ProcessingState.loading ||
                  _audio.player.processingState ==
                      ProcessingState.buffering)));

  @override
  void initState() {
    super.initState();
    _audio.addListener(_onAudio);
  }

  @override
  void dispose() {
    _audio.removeListener(_onAudio);
    _slowTimer?.cancel();
    _stallTimer?.cancel();
    super.dispose();
  }

  /// لو المصدر رجّع خطأ، بنجرّب اللي بعده لوحده بدل ما نقف على شاشة خطأ.
  void _onAudio() {
    if (!mounted || _starting || _allFailed) return;
    if (_isRadio && _audio.error != null) _failover();
  }

  AudioItem _item(String url) => AudioItem(
    id: 'radio:${_source.url}',
    title: 'إذاعة القرآن الكريم',
    subtitle: 'القاهرة',
    url: url,
    live: true,
  );

  Future<void> _start() async {
    _slowTimer?.cancel();
    _stallTimer?.cancel();
    if (mounted) {
      setState(() {
        _starting = true;
        _slow = false;
        _allFailed = false;
      });
    }
    // رابط radiojar بيرد 302 على سيرفر http، وأندرويد بيمنع http، فبنشغّل
    // نسخته الـhttps على نفس السيرفر.
    final url = await resolvePlayableUrl(_source.url);
    if (!mounted) return;
    await _audio.playOne(_item(url));
    if (!mounted) return;
    setState(() => _starting = false);
    if (_audio.error != null) {
      _failover();
      return;
    }
    _lastPos = Duration.zero;
    _stuckTicks = 0;
    _slowTimer = Timer(const Duration(seconds: 12), () {
      if (mounted && !_playing && !_allFailed) {
        setState(() => _slow = true);
        _failover();
      }
    });
    _stallTimer = Timer.periodic(
      const Duration(seconds: 4),
      (_) => _checkStall(),
    );
  }

  /// بث بيسكت وهو شغال (بيفضل واقف مكانه) بيتعامل زي المصدر اللي فشل.
  void _checkStall() {
    if (!mounted) return;
    final p = _audio.player.position;
    if (!_playing) {
      _stuckTicks = 0;
      _lastPos = p;
      return;
    }
    if (p == _lastPos) {
      _stuckTicks++;
      if (_stuckTicks >= 3) _failover();
    } else {
      _stuckTicks = 0;
      _lastPos = p;
    }
  }

  void _failover() {
    if (_allFailed || _starting) return;
    _slowTimer?.cancel();
    _stallTimer?.cancel();
    _tried.add(_src);
    final next = [
      for (var i = 0; i < kRadioSources.length; i++)
        if (!_tried.contains(i)) i,
    ];
    if (next.isEmpty) {
      setState(() {
        _allFailed = true;
        _slow = false;
      });
      return;
    }
    _src = next.first;
    unawaited(_start());
  }

  Future<void> _toggle() async {
    if (_isRadio && _audio.error == null && _audio.player.playing) {
      await _audio.toggle();
      return;
    }
    _tried.clear();
    await _start();
  }

  void _retry() {
    _tried.clear();
    _src = 0;
    unawaited(_start());
  }

  void _nextSource() {
    _tried.clear();
    _src = (_src + 1) % kRadioSources.length;
    unawaited(_start());
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final p = MaabTheme.paletteOf(context);
    return Scaffold(
      appBar: MaabGreenAppBar(title: 'إذاعة القرآن الكريم'),
      body: AnimatedBuilder(
        animation: _audio,
        builder: (context, _) {
          final failed = _allFailed;
          final stuck = _slow && !_playing && !failed;
          return ListView(
            padding: const EdgeInsets.fromLTRB(20, 24, 20, 28),
            children: [
              Center(
                child: Container(
                  width: 210,
                  height: 210,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: MaabGradients.cardGreen,
                    border: Border.all(
                      color: p.gold.withValues(alpha: 0.4),
                      width: 2,
                    ),
                  ),
                  child: IconButton(
                    iconSize: 64,
                    color: p.goldInk,
                    onPressed: _toggle,
                    icon: _connecting
                        ? SizedBox(
                            width: 44,
                            height: 44,
                            child: CircularProgressIndicator(
                              strokeWidth: 3,
                              color: p.goldInk,
                            ),
                          )
                        : Icon(
                            _playing
                                ? Icons.pause_rounded
                                : Icons.play_arrow_rounded,
                          ),
                  ),
                ),
              ),
              const SizedBox(height: 22),
              Center(
                child: Text(
                  'إذاعة القرآن الكريم من القاهرة',
                  style: theme.textTheme.titleMedium,
                ),
              ),
              const SizedBox(height: 6),
              Center(
                child: Text(
                  _connecting
                      ? 'جاري الاتصال…'
                      : 'بث مباشر — يحتاج اتصالًا بالإنترنت',
                  style: theme.textTheme.labelSmall,
                ),
              ),
              const SizedBox(height: 4),
              Center(
                child: Text(
                  'المصدر: ${_source.label}',
                  style: theme.textTheme.labelSmall?.copyWith(
                    color: p.muted,
                    fontSize: 11,
                  ),
                ),
              ),
              if (stuck || failed) ...[
                const SizedBox(height: 16),
                Text(
                  failed
                      ? 'مش قادرين نوصل للإذاعة دلوقتي. اتأكد إن فيه اتصال بالإنترنت وجرّب تاني.'
                      : 'الاتصال أبطأ من المعتاد، بنجرّب مصدر تاني.',
                  textAlign: TextAlign.center,
                  style: theme.textTheme.labelMedium?.copyWith(
                    color: theme.colorScheme.error,
                  ),
                ),
                const SizedBox(height: 8),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    OutlinedButton(
                      onPressed: _retry,
                      child: const Text('إعادة المحاولة'),
                    ),
                    const SizedBox(width: 10),
                    FilledButton(
                      onPressed: _nextSource,
                      child: const Text('جرّب مصدرًا آخر'),
                    ),
                  ],
                ),
              ],
            ],
          );
        },
      ),
    );
  }
}

// ------------------------------------------------------------ mosque gallery

class MosquesScreen extends StatelessWidget {
  const MosquesScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final p = MaabTheme.paletteOf(context);
    final list = ExtraRepo.i.mosques;
    return Scaffold(
      appBar: MaabGreenAppBar(title: 'معرض صور المساجد'),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(12, 8, 12, 24),
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(4, 0, 4, 10),
            child: Text(
              'صور من ويكيميديا كومنز بتراخيص حرة. تحتاج اتصالًا بالإنترنت، ويُذكر المصور تحت كل صورة.',
              style: theme.textTheme.labelSmall,
            ),
          ),
          GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 2,
              crossAxisSpacing: 8,
              mainAxisSpacing: 8,
              childAspectRatio: 0.85,
            ),
            itemCount: list.length,
            itemBuilder: (context, i) {
              final m = list[i];
              return InkWell(
                borderRadius: BorderRadius.circular(14),
                onTap: () => showDialog<void>(
                  context: context,
                  builder: (_) => Dialog(
                    backgroundColor: p.bg,
                    insetPadding: const EdgeInsets.all(8),
                    child: InteractiveViewer(
                      child: Image.network(
                        m.full,
                        fit: BoxFit.contain,
                        // صور ويكيميديا الأصلية ممكن تبقى ٦٠٠٠ بكسل؛ السقف ده
                        // بيمنع تخصيص عشرات الميجابايت في الذاكرة.
                        cacheWidth: 1600,
                        errorBuilder: (_, e, s) => const SizedBox(
                          height: 200,
                          child: Center(child: Text('تعذّر تحميل الصورة')),
                        ),
                      ),
                    ),
                  ),
                ),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(14),
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      Image.network(
                        m.thumb,
                        fit: BoxFit.cover,
                        loadingBuilder: (c, child, p) => p == null
                            ? child
                            : Container(color: theme.cardTheme.color),
                        errorBuilder: (_, e, s) => Container(
                          color: theme.cardTheme.color,
                          child: Icon(
                            Icons.broken_image_rounded,
                            color: p.muted,
                          ),
                        ),
                      ),
                      Positioned(
                        left: 0,
                        right: 0,
                        bottom: 0,
                        child: Container(
                          padding: const EdgeInsets.all(6),
                          color: p.bg.withValues(alpha: 0.55),
                          child: Text(
                            m.credit.isEmpty ? m.title : m.credit,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(fontSize: 9, color: p.muted),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        ],
      ),
    );
  }
}

// --------------------------------------------------------------------- shelf

class ShelfScreen extends StatelessWidget {
  const ShelfScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    final theme = Theme.of(context);
    final books = ContentRepo.i.library
        .where((b) => state.onShelf(b.id))
        .toList();
    return Scaffold(
      appBar: MaabGreenAppBar(title: 'رفّ كتبي'),
      body: books.isEmpty
          ? Center(
              child: Padding(
                padding: const EdgeInsets.all(28),
                child: Text(
                  'لا كتب على رفّك بعد.\nافتح «المكتبة الإسلامية» واضغط النجمة بجانب أي كتاب ليظهر هنا.',
                  textAlign: TextAlign.center,
                  style: theme.textTheme.bodyMedium?.copyWith(height: 1.9),
                ),
              ),
            )
          : ListView(
              padding: const EdgeInsets.fromLTRB(20, 10, 20, 28),
              children: [
                ...books.map(
                  (b) => Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: tile(
                      context: context,
                      icon: Icons.book_rounded,
                      title: b.t,
                      subtitle: '${b.a} · ${ar(b.mb.round())} م.ب',
                      onTap: () => Navigator.of(context).push(
                        MaterialPageRoute(builder: (_) => const BooksScreen()),
                      ),
                    ),
                  ),
                ),
              ],
            ),
    );
  }
}

// ------------------------------------------------------ contact / share / report

class ContactScreen extends StatelessWidget {
  const ContactScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      appBar: MaabGreenAppBar(title: 'تواصل مع المطور'),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 16, 20, 28),
        children: [
          Text(
            'للاقتراحات والملاحظات، تواصل معنا على فيسبوك:',
            style: theme.textTheme.bodyMedium,
          ),
          const SizedBox(height: 16),
          FilledButton.icon(
            onPressed: () =>
                openUrl(context, kFacebook, fail: 'تعذّر فتح فيسبوك'),
            icon: const Icon(Icons.public_rounded, size: 18),
            label: const Text('صفحة فيسبوك'),
          ),
        ],
      ),
    );
  }
}

class ShareScreen extends StatelessWidget {
  const ShareScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    const text = 'حمّل تطبيق رشاد\n$kApkUrl';
    return Scaffold(
      appBar: MaabGreenAppBar(title: 'شارك التطبيق'),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 18, 20, 28),
        children: [
          Text(
            'ساعد غيرك يستفيد: ابعت رشاد لأهلك وأصحابك.',
            style: theme.textTheme.bodyMedium?.copyWith(height: 1.8),
          ),
          const SizedBox(height: 18),
          FilledButton.icon(
            onPressed: () => openUrl(
              context,
              'https://wa.me/?text=${Uri.encodeComponent(text)}',
              fail: 'تعذّر فتح واتساب',
            ),
            icon: const Icon(Icons.share_rounded, size: 18),
            label: const Text('مشاركة عبر واتساب'),
          ),
          const SizedBox(height: 10),
          OutlinedButton.icon(
            onPressed: () async {
              await Clipboard.setData(const ClipboardData(text: text));
              if (context.mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('تم نسخ النص والرابط')),
                );
              }
            },
            icon: const Icon(Icons.copy_rounded, size: 18),
            label: const Text('نسخ الرابط'),
          ),
        ],
      ),
    );
  }
}


