import 'package:flutter/material.dart';

import '../../core/device_info.dart';
import '../../core/format.dart';
import '../../data/egypt_reciters.dart';
import '../../theme/maab_states.dart';
import '../../theme/maab_theme.dart';
import '../../theme/maab_widgets.dart';
import 'player.dart';

/// «مقتطفات للقراء المصريين»: شيوخ مصر وتحت كل واحد تسجيلاته المجودة،
/// بالوصف المنشور في المصدر (archive.org) من غير أي صياغة من التطبيق.
class EgyptRecitersScreen extends StatefulWidget {
  const EgyptRecitersScreen({super.key});

  @override
  State<EgyptRecitersScreen> createState() => _EgyptRecitersScreenState();
}

class _EgyptRecitersScreenState extends State<EgyptRecitersScreen> {
  final _repo = EgyptReciters.i;

  @override
  void initState() {
    super.initState();
    _repo.addListener(_onRepo);
    _load();
  }

  Future<void> _load() async {
    await _repo.load();
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    _repo.removeListener(_onRepo);
    super.dispose();
  }

  void _onRepo() {
    if (mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final p = MaabTheme.paletteOf(context);
    return Scaffold(
      appBar: MaabGreenAppBar(title: 'مقتطفات للقراء المصريين'),
      // الشاشة بتفتح فورًا؛ التجهيز بيبان كمؤشر صغير جواها مش شاشة مقفولة.
      body: !_repo.loaded
          ? ListView(
              padding: const EdgeInsets.fromLTRB(20, 10, 20, 24),
              children: const [
                LinearProgressIndicator(minHeight: 2),
                SizedBox(height: 18),
                Text('بنجهّز التسجيلات…', textAlign: TextAlign.center),
              ],
            )
          : _repo.failed
              ? MaabStateView.retry(
                  title: 'مش قادر أقرا كتالوج التسجيلات',
                  message: 'حاول تاني.',
                  onRetry: _load,
                )
              : _repo.list.isEmpty
                  ? const MaabStateView.empty(
                      title: 'مفيش تسجيلات متاحة',
                      message: 'لسه مفيش مقاطع متحققة في القسم ده.',
                      icon: Symbols.library_music,
                    )
                  : ListView.separated(
                      padding: const EdgeInsets.fromLTRB(20, 12, 20, 100),
                      itemCount: _repo.list.length,
                      separatorBuilder: (_, i) => const SizedBox(height: 8),
                      itemBuilder: (ctx, i) {
                        final r = _repo.list[i];
                        return Card(
                          child: ListTile(
                            leading: CircleAvatar(
                              backgroundColor: p.goldInk.withValues(alpha: 0.14),
                              child: Icon(Icons.record_voice_over_rounded, color: p.goldInk),
                            ),
                            title: Text(r.name, style: theme.textTheme.titleMedium),
                            subtitle: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text('${ar(r.tracks.length)} تلاوة',
                                    style: theme.textTheme.bodySmall),
                                if (r.note.isNotEmpty)
                                  Text(r.note,
                                      style: theme.textTheme.labelSmall?.copyWith(color: p.muted)),
                              ],
                            ),
                            trailing: const Icon(Icons.chevron_right_rounded),
                            onTap: () => Navigator.of(context).push(
                              MaterialPageRoute<void>(builder: (_) => EgyptReciterTracksScreen(reciter: r)),
                            ),
                          ),
                        );
                      },
                    ),
    );
  }
}

/// مقاطع شيخ واحد: بحث + تشغيل، والوصف المعروض هو وصف المصدر بالحرف.
class EgyptReciterTracksScreen extends StatefulWidget {
  const EgyptReciterTracksScreen({super.key, required this.reciter});
  final EgyptReciter reciter;

  @override
  State<EgyptReciterTracksScreen> createState() => _EgyptReciterTracksScreenState();
}

class _EgyptReciterTracksScreenState extends State<EgyptReciterTracksScreen> {
  final _audio = AudioController.i;
  String _needle = '';

  bool _batch = false;
  int _batchDone = 0;
  int _batchTotal = 0;
  bool _cancelBatch = false;

  /// الحجم بوحدات عشرية (١ جيجا = مليار بايت) زي ما الأندرويد وشركات النت بيحسبوا.
  String _size(int bytes) {
    if (bytes <= 0) return '٠ ميجا';
    if (bytes >= 1000000000) {
      final tenths = (bytes / 1000000000 * 10).round();
      final frac = tenths % 10;
      final whole = EgyptTrack.arNum(tenths ~/ 10);
      return frac == 0 ? '$whole جيجا' : '$whole٫${EgyptTrack.arNum(frac)} جيجا';
    }
    if (bytes >= 1000000) return '${EgyptTrack.arNum((bytes / 1000000).round())} ميجا';
    return '${EgyptTrack.arNum((bytes / 1000).round())} كيلو';
  }

  /// تنزيل مجموعة: بيعرض الحجم والمساحة ونوع الشبكة الأول، وبيتأكد إن فيه مكان،
  /// وبيقبل الإلغاء — والإلغاء بينضّف الأجزاء الناقصة.
  Future<void> _downloadAll(List<EgyptTrack> tracks) async {
    if (_batch) return;
    final pending = [
      for (final t in tracks)
        if (!_audio.downloaded.contains(_item(t).id)) t,
    ];
    if (pending.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('كل المقاطع محفوظة على الجهاز')),
      );
      return;
    }
    final total = pending.fold<int>(0, (a, t) => a + (t.bytes > 0 ? t.bytes : 0));
    final free = await DeviceInfo.freeBytes();
    final net = await DeviceInfo.networkType();
    if (!mounted) return;
    final enough = free == null || total <= (free * 0.9);
    final lines = <String>[
      'هتنزّل ${EgyptTrack.arNum(pending.length)} مقطع.',
      if (total > 0) 'الحجم التقريبي: ${_size(total)}.',
      if (free != null) 'المساحة الفاضية: ${_size(free)}.',
      if (!enough) 'المساحة مش كافية للتنزيل ده. اختار مجموعة أصغر أو نزّل مقطع مقطع.',
      if (enough && net == 'mobile') 'انت مش على Wi-Fi — التنزيل هيستهلك باقة الموبايل.',
    ];
    final go = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: const Text('تنزيل كل التلاوات'),
        content: Text(lines.join('\n')),
        actions: [
          TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('إلغاء')),
          FilledButton(
            onPressed: enough ? () => Navigator.pop(c, true) : null,
            child: const Text('ابدأ التنزيل'),
          ),
        ],
      ),
    );
    if (go != true || !mounted) return;
    setState(() {
      _batch = true;
      _cancelBatch = false;
      _batchDone = 0;
      _batchTotal = pending.length;
    });
    for (final t in pending) {
      if (_cancelBatch) break;
      await _audio.download(_item(t));
      if (!mounted) break;
      setState(() => _batchDone++);
    }
    if (_cancelBatch) {
      await _audio.cancelAll();
      await _audio.clearPartials();
    }
    if (mounted) setState(() => _batch = false);
  }

  AudioItem _item(EgyptTrack t) =>
      AudioItem(id: 'eg:${t.url}', title: t.displayTitle, subtitle: widget.reciter.name, url: t.url);

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final p = MaabTheme.paletteOf(context);
    final n = _needle.trim();
    final tracks = [
      for (final t in widget.reciter.tracks)
        if (n.isEmpty || t.displayTitle.contains(n)) t,
    ];
    final pendingTracks = [
      for (final t in tracks)
        if (!_audio.downloaded.contains(_item(t).id)) t,
    ];
    final pendingBytes = pendingTracks.fold<int>(0, (a, t) => a + (t.bytes > 0 ? t.bytes : 0));
    return Scaffold(
      appBar: AppBar(title: Text(widget.reciter.name)),
      body: ListenableBuilder(
        listenable: _audio,
        builder: (context, _) => Column(children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 4),
            child: TextField(
              decoration: const InputDecoration(
                hintText: 'ابحث في التسجيلات',
                prefixIcon: Icon(Icons.search_rounded),
              ),
              onChanged: (v) => setState(() => _needle = v),
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Row(children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: tracks.isEmpty
                      ? null
                      : () => _audio.playQueue([for (final t in tracks) _item(t)], 0),
                  icon: Icon(Icons.play_circle_outline_rounded, color: p.goldInk),
                  label: const Text('تشغيل الكل'),
                ),
              ),
              const SizedBox(width: 8),
              OutlinedButton.icon(
                onPressed: tracks.isEmpty || _batch ? null : () => _downloadAll(tracks),
                icon: const Icon(Icons.download_rounded),
                label: const Text('نزّل الكل'),
              ),
            ]),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 6, 16, 0),
            child: _batch
                ? Column(children: [
                    LinearProgressIndicator(
                      value: _batchTotal == 0 ? null : _batchDone / _batchTotal,
                      minHeight: 3,
                    ),
                    Row(children: [
                      Expanded(
                        child: Text(
                          'بنزّل ${EgyptTrack.arNum(_batchDone)} من ${EgyptTrack.arNum(_batchTotal)}',
                          style: theme.textTheme.labelSmall,
                        ),
                      ),
                      TextButton(
                        onPressed: () {
                          setState(() => _cancelBatch = true);
                          // نوقف التنزيل الجاري حالًا مش بعد ما الملف يخلص.
                          _audio.cancelAll();
                        },
                        child: const Text('إلغاء'),
                      ),
                    ]),
                  ])
                : Text(
                    pendingTracks.isEmpty
                        ? 'كل المقاطع محفوظة على الجهاز'
                        : 'مش محمّل: ${EgyptTrack.arNum(pendingTracks.length)} مقطع · ${_size(pendingBytes)}',
                    style: theme.textTheme.labelSmall?.copyWith(color: p.muted),
                  ),
          ),
          Expanded(
            child: tracks.isEmpty
                ? const MaabStateView.empty(
                    title: 'مفيش نتيجة بالاسم ده',
                    message: 'جرّب كلمة تانية.',
                    icon: Symbols.search_off,
                  )
                : ListView.builder(
                    padding: const EdgeInsets.fromLTRB(20, 4, 20, 100),
                    itemCount: tracks.length,
                    itemBuilder: (ctx, i) {
                      final t = tracks[i];
                      final it = _item(t);
                      final playing = _audio.current?.id == it.id && _audio.player.playing;
                      final dl = _audio.downloading[it.id];
                      final saved = _audio.downloaded.contains(it.id);
                      return ListTile(
                        leading: IconButton(
                          icon: Icon(playing ? Icons.stop_circle_rounded : Icons.play_circle_outline_rounded,
                              color: p.goldInk, size: 30),
                          onPressed: () => playing ? _audio.stop() : _audio.playOne(it),
                        ),
                        title: Text(t.displayTitle, maxLines: 2, overflow: TextOverflow.ellipsis),
                        subtitle: Text(
                            [
                              if (t.details.isNotEmpty) t.details,
                              if (t.partial) 'غير مكتمل',
                              if (saved) 'محفوظ على الجهاز',
                            ].join(' · '),
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: theme.textTheme.labelSmall?.copyWith(color: p.muted)),
                        trailing: dl != null
                            ? SizedBox(
                                width: 34,
                                height: 34,
                                child: Padding(
                                  padding: const EdgeInsets.all(8),
                                  child: CircularProgressIndicator(strokeWidth: 2.4, value: dl <= 0 ? null : dl),
                                ),
                              )
                            : IconButton(
                                tooltip: saved ? 'امسح التنزيل' : 'نزّل المقطع',
                                icon: Icon(saved ? Icons.download_done_rounded : Icons.download_rounded,
                                    color: saved ? p.goldInk : null),
                                onPressed: saved ? () => _audio.removeDownload(it) : () => _audio.download(it),
                              ),
                      );
                    },
                  ),
          ),
        ]),
      ),
    );
  }
}

