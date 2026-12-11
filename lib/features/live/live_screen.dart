import 'dart:async';

import 'package:flutter/material.dart';
import 'package:video_player/video_player.dart';

import '../../data/live_streams.dart';
import '../../theme/maab_theme.dart';
import '../../theme/maab_widgets.dart';

/// قسم «الحرمين · بث مباشر»: قايمة المكانين، وكل واحد بيفتح مشغّل البث.
class LiveScreen extends StatelessWidget {
  const LiveScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final p = MaabTheme.paletteOf(context);
    return Scaffold(
      appBar: MaabGreenAppBar(title: 'الحرمين · بث مباشر'),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 10, 16, 28),
        children: [
          Text(
            'بث مباشر من المسجد الحرام في مكة المكرمة والمسجد النبوي في المدينة المنورة.',
            style: theme.textTheme.bodyMedium?.copyWith(height: 1.8),
          ),
          const SizedBox(height: 8),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            decoration: BoxDecoration(
              color: p.surfaceAlt,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: p.border),
            ),
            child: Row(
              children: [
                Icon(Icons.info_outline_rounded, size: 16, color: p.goldInk),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'البث جاي من مصدر خارجي: قنوات هيئة الإذاعة والتلفزيون السعودية. '
                    'محتاج إنترنت، ولو المصدر وقف أو الشبكة قطعت بنقولك على طول.',
                    style: theme.textTheme.labelSmall?.copyWith(height: 1.7),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          for (final s in kLiveStreams) ...[
            _LiveCard(stream: s),
            const SizedBox(height: 12),
          ],
          Text(
            'المصدر: ${kLiveStreams.first.sourceName}. رشاد مش بيسجّل البث ولا بيحفظه، '
            'وبيعرضه زي ما هو من القناة.',
            style: theme.textTheme.labelSmall?.copyWith(height: 1.7),
          ),
        ],
      ),
    );
  }
}

class _LiveCard extends StatelessWidget {
  const _LiveCard({required this.stream});
  final LiveStream stream;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final p = MaabTheme.paletteOf(context);
    return Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: BorderRadius.circular(18),
        onTap: () => Navigator.of(context).push(
          MaterialPageRoute(builder: (_) => LivePlayerScreen(stream: stream)),
        ),
        child: Container(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 16),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(18),
            gradient: MaabGradients.cardGreen,
            boxShadow: [
              BoxShadow(
                // ظل أخضر غامق ثابت: الكارت أخضر غامق في الوضعين.
                color: MaabColors.green900.withValues(alpha: 0.18),
                blurRadius: 16,
                offset: const Offset(0, 6),
              ),
            ],
          ),
          child: Row(
            children: [
              Container(
                width: 46,
                height: 46,
                decoration: BoxDecoration(
                  color: p.onGreen.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Icon(Icons.mosque_rounded, color: p.onGreen, size: 26),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      stream.title,
                      style: theme.textTheme.titleLarge?.copyWith(
                        color: p.onGreen,
                        fontSize: 19,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      stream.place,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: p.onGreen.withValues(alpha: 0.78),
                      ),
                    ),
                    Text(
                      stream.channel,
                      style: theme.textTheme.labelSmall?.copyWith(
                        color: p.onGreen.withValues(alpha: 0.66),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                decoration: BoxDecoration(
                  color: p.gold,
                  borderRadius: BorderRadius.circular(11),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    // نصّ داكن ثابت فوق الذهبي: الزر الذهبي فاتح في الوضعين.
                    Icon(Icons.play_arrow_rounded, size: 16, color: MaabColors.ink),
                    const SizedBox(width: 4),
                    Text(
                      'شغّل البث',
                      style: theme.textTheme.labelSmall?.copyWith(
                        color: MaabColors.ink,
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// مشغّل البث: بيحاول يفتح الرابط، ولو الشبكة قطعت أو المصدر وقف بيقول
/// للمستخدم ويديه زر «حاول تاني» بدل سبينر بيلف للأبد.
class LivePlayerScreen extends StatefulWidget {
  const LivePlayerScreen({super.key, required this.stream});
  final LiveStream stream;

  @override
  State<LivePlayerScreen> createState() => _LivePlayerScreenState();
}

class _LivePlayerScreenState extends State<LivePlayerScreen> {
  VideoPlayerController? _c;
  bool _loading = true;
  bool _muted = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _start();
  }

  Future<void> _start() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    final old = _c;
    _c = null;
    await old?.dispose();
    final c = VideoPlayerController.networkUrl(Uri.parse(widget.stream.url));
    _c = c;
    try {
      await c.initialize().timeout(const Duration(seconds: 20));
      await c.setVolume(_muted ? 0 : 1);
      await c.play();
      c.addListener(_watch);
      if (mounted) setState(() => _loading = false);
    } on TimeoutException {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = 'البث مش راضي يفتح. يمكن الشبكة بطيئة أو القناة مش متاحة دلوقتي.';
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = 'مش قادرين نوصل للبث. اتأكد من الإنترنت وجرّب تاني.';
      });
    }
  }

  /// لو البث اتقطع بعد ما اشتغل، منسيبش شاشة سودا من غير كلام.
  void _watch() {
    final c = _c;
    if (c == null || !mounted || _error != null) return;
    if (c.value.hasError) {
      setState(() => _error = 'البث اتقطع من المصدر. جرّب تاني بعد شوية.');
    }
  }

  Future<void> _toggleMute() async {
    final c = _c;
    if (c == null) return;
    final next = !_muted;
    await c.setVolume(next ? 0 : 1);
    if (mounted) setState(() => _muted = next);
  }

  @override
  void dispose() {
    _c?.removeListener(_watch);
    _c?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final p = MaabTheme.paletteOf(context);
    final c = _c;
    final ready = !_loading && _error == null && c != null && c.value.isInitialized;
    return Scaffold(
      backgroundColor: p.bg,
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            Text(widget.stream.title, style: const TextStyle(fontSize: 15)),
            Text(
              widget.stream.place,
              style: theme.textTheme.labelSmall,
            ),
          ],
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 28),
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(18),
            child: Container(
              color: Colors.black,
              child: AspectRatio(
                aspectRatio: ready && c.value.aspectRatio > 0
                    ? c.value.aspectRatio
                    : 16 / 9,
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    if (ready) VideoPlayer(c),
                    if (_loading) ...[
                      const CircularProgressIndicator(color: Colors.white),
                      const SizedBox(height: 12),
                      Text(
                        'بنفتح البث…',
                        style: theme.textTheme.labelSmall?.copyWith(
                          color: Colors.white,
                        ),
                      ),
                    ],
                    if (_error != null)
                      Padding(
                        padding: const EdgeInsets.all(18),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            const Icon(Icons.wifi_off_rounded,
                                color: Colors.white70, size: 30),
                            const SizedBox(height: 10),
                            Text(
                              _error!,
                              textAlign: TextAlign.center,
                              style: theme.textTheme.bodySmall?.copyWith(
                                color: Colors.white,
                                height: 1.6,
                              ),
                            ),
                          ],
                        ),
                      ),
                    if (ready)
                      Positioned(
                        top: 10,
                        right: 10,
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 9, vertical: 4),
                          decoration: BoxDecoration(
                            color: p.bad,
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Text(
                            'مباشر',
                            style: theme.textTheme.labelSmall?.copyWith(
                              color: Colors.white,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              OutlinedButton.icon(
                onPressed: ready ? _toggleMute : null,
                icon: Icon(
                  _muted ? Icons.volume_off_rounded : Icons.volume_up_rounded,
                  size: 18,
                ),
                label: Text(_muted ? 'شغّل الصوت' : 'اكتم الصوت'),
              ),
              const SizedBox(width: 10),
              OutlinedButton.icon(
                onPressed: _loading ? null : _start,
                icon: const Icon(Icons.refresh_rounded, size: 18),
                label: const Text('إعادة المحاولة'),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            decoration: BoxDecoration(
              color: p.surfaceAlt,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: p.border),
            ),
            child: Row(
              children: [
                Icon(Icons.info_outline_rounded, size: 16, color: p.goldInk),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'البث من ${widget.stream.sourceName} (${widget.stream.channel}). '
                    'مصدر خارجي، ولو وقف من عندهم مفيش حاجة نقدر نعملها غير إننا نقولك.',
                    style: theme.textTheme.labelSmall?.copyWith(height: 1.7),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

