import 'dart:async';

import 'package:flutter/material.dart';
import 'package:just_audio/just_audio.dart';

import '../../core/app_state.dart';
import '../../core/audio_tag.dart';
import '../../data/qisas_repo.dart';
import '../../features/quran/player.dart';
import '../../theme/maab_theme.dart';
import '../../theme/maab_widgets.dart';
import '../../theme/maab_states.dart';

String _dur(int s) {
  final m = s ~/ 60;
  final r = s % 60;
  return '$m:${r.toString().padLeft(2, '0')}';
}

/// قائمة حكايات الأنبياء (بالراوي المصري).
class QisasAudioScreen extends StatelessWidget {
  const QisasAudioScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final p = MaabTheme.paletteOf(context);
    return Scaffold(
      appBar: MaabGreenAppBar(title: 'قصص الأنبياء بالراوي'),
      body: FutureBuilder<List<QisasStory>>(
        future: QisasRepo.i.load(),
        builder: (context, snap) {
          final stories = snap.data;
          if (stories == null) {
            return const Center(child: CircularProgressIndicator());
          }
          return ListView.separated(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
            itemCount: stories.isEmpty ? 1 : stories.length,
            separatorBuilder: (_, __) => const SizedBox(height: 10),
            itemBuilder: (context, i) {
          if (stories.isEmpty) {
            return const MaabStateView.empty(
              title: 'مفيش قصص محمّلة',
              message: 'الملف بيحمّل من أصول التطبيق؛ لو الشاشة فاضية يبقى الأصل ناقص.',
              icon: Symbols.auto_stories,
            );
          }
              final s = stories[i];
              return Material(
                color: p.surface,
                borderRadius: BorderRadius.circular(18),
                child: InkWell(
                  borderRadius: BorderRadius.circular(18),
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute(builder: (_) => QisasAudioStoryScreen(story: s)),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                    child: Row(
                      children: [
                        const MaabDisc(Icons.headphones_rounded, size: 44, iconSize: 22),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(s.title, style: theme.textTheme.titleMedium?.copyWith(color: p.text)),
                              const SizedBox(height: 2),
                              Text('راوي مصري · ${_dur(s.seconds)}', style: theme.textTheme.bodySmall?.copyWith(color: p.muted)),
                            ],
                          ),
                        ),
                        const MaabChevron(),
                      ],
                    ),
                  ),
                ),
              );
            },
          );
        },
      ),
    );
  }
}

/// تشغيل حكاية: أجزاء بالترتيب + نص الجزء الجاري.
class QisasAudioStoryScreen extends StatefulWidget {
  const QisasAudioStoryScreen({super.key, required this.story});
  final QisasStory story;

  @override
  State<QisasAudioStoryScreen> createState() => _QisasAudioStoryScreenState();
}

class _QisasAudioStoryScreenState extends State<QisasAudioStoryScreen> {
  final _player = AudioPlayer();

  /// كل الأجزاء كمصادر صوت بوسم MediaItem (إلزامي مع just_audio_background).
  late final List<AudioSource> _sources = [
    for (final p in widget.story.parts)
      taggedUri(p.url, '${widget.story.title} — الجزء ${p.index}'),
  ];

  static const _needNet = 'محتاج إنترنت لتشغيل القصة. اتصل بالشبكة وجرّب تاني.';
  int _index = 0;
  Duration _pos = Duration.zero;
  Duration _total = Duration.zero;
  bool _playing = false;
  bool _ready = false;
  String? _error;
  double _speed = 1.0;
  AppState? _state;
  Timer? _saveTimer;
  bool _restored = false;

  StreamSubscription<Duration>? _posSub;
  StreamSubscription<Duration?>? _durSub;
  StreamSubscription<PlayerState>? _stateSub;
  StreamSubscription<int?>? _indexSub;

  QisasPart get _part => widget.story.parts[_index];

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final st = AppScope.of(context);
    if (identical(_state, st)) return;
    _state = st;
    _speed = st.qisasSpeed;
  }

  /// يرجّع الموضع اللي المستخدم سابه في نفس القصة، لو موجود.
  Future<void> _restorePosition() async {
    if (_restored) return;
    _restored = true;
    final pos = _state?.qisasPos;
    if (pos == null || pos.story != widget.story.id) return;
    final i = pos.part.clamp(0, widget.story.parts.length - 1);
    if (i != _index) {
      await _player.seek(Duration.zero, index: i);
      if (mounted) setState(() => _index = i);
    }
    if (pos.second > 0) {
      await _player.seek(Duration(seconds: pos.second));
    }
  }

  /// الحفظ كل ٥ ثواني أثناء التشغيل، وعند تغيير الجزء، وعند الخروج.
  void _scheduleSave() {
    _saveTimer?.cancel();
    _saveTimer = Timer.periodic(const Duration(seconds: 5), (_) => _save());
  }

  void _save() {
    final st = _state;
    if (st == null) return;
    st.saveQisasPos(story: widget.story.id, part: _index, second: _pos.inSeconds);
  }

  Future<void> _setSpeed(double v) async {
    setState(() => _speed = v);
    try {
      await _player.setSpeed(v);
    } catch (_) {}
    await _state?.setQisasSpeed(v);
  }

  @override
  void initState() {
    super.initState();
    _posSub = _player.positionStream.listen((p) {
      if (mounted) setState(() => _pos = p);
    });
    _durSub = _player.durationStream.listen((d) {
      if (mounted) setState(() => _total = d ?? Duration.zero);
    });
    _indexSub = _player.currentIndexStream.listen((i) {
      if (mounted && i != null && i != _index && i < widget.story.parts.length) {
        setState(() => _index = i);
        _save();
      }
    });
    _stateSub = _player.playerStateStream.listen((s) {
      if (!mounted) return;
      setState(() => _playing = s.playing && s.processingState != ProcessingState.completed);
    });
    _player.playbackEventStream.listen((_) {}, onError: (Object e, StackTrace st) {
      if (mounted) setState(() => _error = _needNet);
    });
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _error = null;
      _ready = false;
    });
    try {
      await _player.setAudioSources(_sources, initialIndex: 0, initialPosition: Duration.zero);
      try {
        await _player.setSpeed(_speed);
      } catch (_) {}
      await _restorePosition();
      _scheduleSave();
      if (mounted) setState(() => _ready = true);
    } catch (_) {
      if (mounted) {
        setState(() => _error = _needNet);
      }
    }
  }

  Future<void> _play(int i) async {
    if (!_ready) {
      await _load();
      if (!_ready) return;
    }
    // مشغّل التلاوات العام يقف عشان مفيش صوتين مع بعض.
    await AudioController.i.stop();
    await _player.seek(Duration.zero, index: i);
    await _player.play();
  }

  Future<void> _toggle() async {
    if (_playing) {
      await _player.pause();
    } else {
      if (!_ready) {
        await _load();
        if (!_ready) return;
      }
      await AudioController.i.stop();
      await _player.play();
    }
  }

  @override
  void dispose() {
    _save();
    _saveTimer?.cancel();
    _posSub?.cancel();
    _durSub?.cancel();
    _stateSub?.cancel();
    _indexSub?.cancel();
    _player.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final p = MaabTheme.paletteOf(context);
    final parts = widget.story.parts;
    final total = _total.inMilliseconds == 0 ? Duration(seconds: _part.seconds) : _total;
    final maxMs = total.inMilliseconds == 0 ? 1 : total.inMilliseconds;
    return Scaffold(
      appBar: AppBar(title: Text(widget.story.title)),
      body: Column(
        children: [
          Container(
            color: p.bg,
            padding: const EdgeInsets.fromLTRB(16, 10, 16, 14),
            child: Column(
              children: [
                Row(
                  children: [
                    Text('الجزء ${_index + 1} من ${parts.length}',
                        style: theme.textTheme.labelLarge?.copyWith(color: p.text)),
                    const Spacer(),
                    Text('${_dur(_pos.inSeconds)} / ${_dur(total.inSeconds)}',
                        style: theme.textTheme.bodySmall?.copyWith(color: p.muted)),
                  ],
                ),
                Slider(
                  value: _pos.inMilliseconds.clamp(0, maxMs).toDouble(),
                  max: maxMs.toDouble(),
                  onChanged: (v) => _player.seek(Duration(milliseconds: v.round())),
                ),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    IconButton(
                      onPressed: _index > 0 ? () => _play(_index - 1) : null,
                      icon: const Icon(Icons.skip_next_rounded),
                    ),
                    IconButton.filled(
                      onPressed: _toggle,
                      iconSize: 32,
                      icon: Icon(_playing ? Icons.pause_rounded : Icons.play_arrow_rounded),
                    ),
                    IconButton(
                      onPressed: _index < parts.length - 1 ? () => _play(_index + 1) : null,
                      icon: const Icon(Icons.skip_previous_rounded),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text('السرعة', style: theme.textTheme.bodySmall?.copyWith(color: p.muted)),
                    const SizedBox(width: 8),
                    for (final v in const [0.75, 1.0, 1.25, 1.5, 2.0])
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 2),
                        child: ChoiceChip(
                          label: Text('${v == 1.0 ? '1' : v}×'),
                          selected: (_speed - v).abs() < 0.01,
                          onSelected: (_) => _setSpeed(v),
                        ),
                      ),
                  ],
                ),
                if (_error != null)
                  Padding(
                    padding: const EdgeInsets.only(top: 6),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Flexible(
                          child: Text(_error!,
                              textAlign: TextAlign.center,
                              style: theme.textTheme.bodySmall?.copyWith(color: p.bad)),
                        ),
                        const SizedBox(width: 8),
                        TextButton(onPressed: _load, child: const Text('حاول تاني')),
                      ],
                    ),
                  ),
              ],
            ),
          ),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 28),
              children: [
                if (_part.text.trim().isEmpty)
                  Text(
                    'نصّ الجزء ده لسه ما اتكتبش.',
                    style: theme.textTheme.bodySmall?.copyWith(color: p.muted),
                  )
                else
                  Text(
                    _part.text,
                    style: TextStyle(fontFamily: 'Amiri', fontSize: 19, height: 2.0, color: p.text),
                  ),
                const SizedBox(height: 18),
                Text('بقية الأجزاء', style: theme.textTheme.labelLarge?.copyWith(color: p.muted)),
                const SizedBox(height: 6),
                for (var i = 0; i < parts.length; i++)
                  ListTile(
                    dense: true,
                    contentPadding: EdgeInsets.zero,
                    leading: Icon(
                      i == _index ? Icons.graphic_eq_rounded : Icons.play_circle_outline_rounded,
                      color: i == _index ? p.text : p.muted,
                    ),
                    title: Text('الجزء ${i + 1}', style: theme.textTheme.bodyMedium),
                    trailing: Text(_dur(parts[i].seconds), style: theme.textTheme.bodySmall?.copyWith(color: p.muted)),
                    onTap: () => _play(i),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

