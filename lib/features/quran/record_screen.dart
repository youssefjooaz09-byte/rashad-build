import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:just_audio/just_audio.dart';

import '../../core/audio_tag.dart';
import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:record/record.dart';

import '../../core/audio_fx.dart';
import '../../core/format.dart';
import '../../data/quran_repo.dart';
import '../../theme/app_theme.dart';
import '../../theme/maab_theme.dart';
import '../../theme/maab_widgets.dart';

/// سجّل تلاوتك: shows the mushaf text of the chosen surah, records the user's
/// voice with the phone microphone, keeps the recordings on the device, and
/// plays them back with a speed control. Nothing is uploaded anywhere.
/// أقصى مدة تسجيل واحدة (١٥ دقيقة).
const int kMaxRecordSeconds = 15 * 60;

class RecordScreen extends StatefulWidget {
  const RecordScreen({super.key});

  @override
  State<RecordScreen> createState() => _RecordScreenState();
}

class _RecordScreenState extends State<RecordScreen> {
  final AudioRecorder _recorder = AudioRecorder();
  final AudioPlayer _player = AudioPlayer();

  Directory? _dir;
  List<File> _files = const [];
  int _surah = 1;
  bool _recording = false;
  bool _capHit = false;
  double _speed = 1.0;
  String? _playingPath;
  String? _message;
  DateTime? _startedAt;
  Timer? _tick;
  int _seconds = 0;
  FxPreset _fx = FxPreset.none;
  bool _applying = false;
  String? _pendingPath;
  bool _micOk = false;

  @override
  void initState() {
    super.initState();
    _prepare();
  }

  @override
  void dispose() {
    _tick?.cancel();
    _recorder.dispose();
    _player.dispose();
    super.dispose();
  }

  /// إفصاح قبل أول تسجيل: بيفرّق بين التسجيل اللي بيفضل على الجهاز
  /// وبين «التسميع» اللي بيروح لخدمة التعرّف على الكلام بتاعة النظام.
  Future<bool> _micDisclosureOk() async {
    if (_micOk) return true;
    final prefs = await SharedPreferences.getInstance();
    if (prefs.getBool('mic_disclosure_ok') ?? false) {
      _micOk = true;
      return true;
    }
    if (!mounted) return false;
    final ok = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: const Text('قبل ما تسجّل'),
        content: const Text(
          'تسجيل تلاوتك بيستخدم ميكروفون الجهاز، والتسجيل بيتحفظ على جهازك بس، '
          'ومش بيتبعت لأي مكان ولا بيتشارك مع حد.\n\n'
          'الحاجة الوحيدة اللي بتطلع من الجهاز هي «التسميع»: وقت ما تشغّله، الصوت '
          'بيروح لخدمة التعرّف على الكلام بتاعة الموبايل (غالبًا جوجل) عشان تقارن قراءتك، '
          'وده بيحصل وقت التسميع بس.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(c, false),
            child: const Text('إلغاء'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(c, true),
            child: const Text('موافق'),
          ),
        ],
      ),
    );
    if (ok != true) return false;
    await prefs.setBool('mic_disclosure_ok', true);
    _micOk = true;
    return true;
  }

  Future<void> _prepare() async {
    try {
      final docs = await getApplicationDocumentsDirectory();
      final dir = Directory('${docs.path}/recordings');
      if (!await dir.exists()) await dir.create(recursive: true);
      _dir = dir;
      await _reload();
    } catch (_) {
      if (mounted) setState(() => _message = 'تعذّر تجهيز مجلد التسجيلات على هذا الجهاز.');
    }
  }

  Future<void> _reload() async {
    final dir = _dir;
    if (dir == null) return;
    final files = dir
        .listSync()
        .whereType<File>()
        .where((f) => f.path.endsWith('.m4a') || f.path.endsWith('.aac') || f.path.endsWith('.wav'))
        .toList()
      ..sort((a, b) => b.statSync().modified.compareTo(a.statSync().modified));
    if (mounted) setState(() => _files = files);
  }

  Future<void> _toggleRecord() async {
    if (_recording) {
      try {
        await _recorder.stop();
      } catch (_) {}
      _tick?.cancel();
      if (mounted) {
        setState(() {
          _recording = false;
          _message = _capHit
              ? 'التسجيل وقف عند الحد الأقصى (١٥ دقيقة) واتحفظ على جهازك.'
              : 'تم حفظ التسجيل على جهازك';
          _capHit = false;
        });
      }
      await _applyEffectIfNeeded();
      await _reload();
      return;
    }

    final dir = _dir;
    if (dir == null) return;
    try {
      if (!await _micDisclosureOk()) return;
      if (!await _recorder.hasPermission()) {
        if (mounted) setState(() => _message = 'لم يُسمح باستخدام الميكروفون. اسمح به من إعدادات التطبيق.');
        return;
      }
      // Effects need raw PCM, so a recording made with an effect on is a WAV.
      final useWav = _fx != FxPreset.none;
      final stamp = DateTime.now().millisecondsSinceEpoch;
      final name = 'tilawa-$stamp.${useWav ? 'wav' : 'm4a'}';
      await _recorder.start(
        useWav
            ? const RecordConfig(encoder: AudioEncoder.wav, sampleRate: 44100, numChannels: 1)
            : const RecordConfig(encoder: AudioEncoder.aacLc, bitRate: 128000, sampleRate: 44100),
        path: '${dir.path}/$name',
      );
      _pendingPath = '${dir.path}/$name';
      _startedAt = DateTime.now();
      _seconds = 0;
      _tick?.cancel();
      _tick = Timer.periodic(const Duration(seconds: 1), (_) {
        if (!mounted) return;
        final secs = DateTime.now().difference(_startedAt!).inSeconds;
        setState(() => _seconds = secs);
        // سقف ١٥ دقيقة: تسجيل WAV بالمؤثرات بياخد ~٥ م.ب في الدقيقة،
        // فالسقف بيحمي الذاكرة والمساحة.
        if (secs >= kMaxRecordSeconds) {
          _tick?.cancel();
          // بنعلّم إن السقف هو اللي وقّف التسجيل، عشان رسالة الحفظ
          // ما تمسحش الرسالة اللي بتقول للمستخدم السبب.
          _capHit = true;
          unawaited(_toggleRecord());
        }
      });
      if (mounted) {
        setState(() {
          _recording = true;
          _message = null;
        });
      }
    } catch (_) {
      if (mounted) setState(() => _message = 'تعذّر بدء التسجيل على هذا الجهاز.');
    }
  }

  /// Runs the chosen effect over the WAV that was just recorded. A recording
  /// that is not 16-bit PCM is kept as it is rather than being thrown away.
  Future<void> _applyEffectIfNeeded() async {
    final path = _pendingPath;
    _pendingPath = null;
    if (path == null || _fx == FxPreset.none || !path.endsWith('.wav')) return;
    final file = File(path);
    if (!await file.exists()) return;
    if (mounted) setState(() => _applying = true);
    try {
      final bytes = await file.readAsBytes();
      final processed = applyPreset(bytes, _fx);
      if (processed != null) {
        final out = File(path.replaceAll('.wav', '-${_fx.name}.wav'));
        await out.writeAsBytes(processed, flush: true);
        await file.delete();
        if (mounted) setState(() => _message = 'اتحفظ التسجيل بمؤثر «${_fx.label}»');
      } else if (mounted) {
        setState(() => _message = 'اتحفظ التسجيل بدون مؤثر (الصيغة مش مدعومة للمؤثرات)');
      }
    } catch (_) {
      if (mounted) setState(() => _message = 'اتحفظ التسجيل، لكن المؤثر مااتطبقش.');
    } finally {
      if (mounted) setState(() => _applying = false);
    }
  }

  Future<void> _play(File f) async {
    try {
      if (_playingPath == f.path && _player.playing) {
        await _player.pause();
        if (mounted) setState(() {});
        return;
      }
      await _player.setAudioSource(taggedFile(f.path, 'تلاوتي'));
      await _player.setSpeed(_speed);
      await _player.play();
      if (mounted) setState(() => _playingPath = f.path);
    } catch (_) {
      if (mounted) setState(() => _message = 'تعذّر تشغيل التسجيل.');
    }
  }

  String _clock(int s) => clock(Duration(seconds: s));

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final p = MaabTheme.paletteOf(context);
    final surah = QuranRepo.i.surah(_surah);

    return Scaffold(
      appBar: MaabGreenAppBar(title: 'سجّل تلاوتك'),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 28),
        children: [
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(color: p.surfaceAlt, borderRadius: BorderRadius.circular(14)),
            child: Text(
              'اختر السورة، اقرأ من النص أمامك، وسجّل بصوتك. كل التسجيلات تبقى على جهازك ولا تُرفع لأي خادم.',
              style: theme.textTheme.labelSmall?.copyWith(height: 1.7),
            ),
          ),
          const SizedBox(height: 12),
          DropdownButtonFormField<int>(
            initialValue: _surah,
            decoration: const InputDecoration(labelText: 'السورة'),
            items: [
              for (final s in QuranRepo.i.surahs) DropdownMenuItem(value: s.n, child: Text('${s.n}. ${s.shortName}')),
            ],
            onChanged: (v) => setState(() => _surah = v ?? _surah),
          ),
          const SizedBox(height: 12),
          Container(
            height: 190,
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(color: p.surface, borderRadius: BorderRadius.circular(16)),
            child: ListView(
              children: [
                for (final a in surah.ayahs)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: Text('${a.text} ﴿${ar(a.n)}﴾', style: theme.textTheme.bodyLarge?.copyWith(fontFamily: AppTheme.quranFont, fontSize: 20, height: 2)),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          const SizedBox(height: 14),
          Row(
            children: [
              Text('مؤثر الصوت', style: theme.textTheme.titleSmall?.copyWith(color: p.goldInk)),
              const Spacer(),
              if (_applying)
                const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2)),
            ],
          ),
          const SizedBox(height: 6),
          Wrap(
            spacing: 6,
            runSpacing: 4,
            children: [
              for (final fx in FxPreset.values)
                ChoiceChip(
                  label: Text(fx.label),
                  selected: _fx == fx,
                  onSelected: (_) => setState(() => _fx = fx),
                ),
            ],
          ),
          Padding(
            padding: const EdgeInsets.only(top: 4),
            child: Text(
              'المؤثر بيتطبق على التسجيل الجديد وقت الحفظ. «صدى المسجد» بيدي رنة واسعة، و«صوت دافي» بينضّف حدة ميكروفون الموبايل.',
              style: theme.textTheme.labelSmall?.copyWith(height: 1.6),
            ),
          ),
          Center(
            child: Column(
              children: [
                FilledButton.icon(
                  onPressed: _toggleRecord,
                  icon: Icon(_recording ? Icons.stop_rounded : Icons.mic_rounded),
                  label: Text(_recording ? 'إيقاف وحفظ (${_clock(_seconds)})' : 'ابدأ التسجيل'),
                  style: FilledButton.styleFrom(minimumSize: const Size(220, 48)),
                ),
                if (_message != null) ...[
                  const SizedBox(height: 8),
                  Text(_message!, textAlign: TextAlign.center, style: theme.textTheme.labelSmall),
                ],
              ],
            ),
          ),
          const SizedBox(height: 18),
          Row(
            children: [
              Text('سرعة التشغيل', style: theme.textTheme.titleSmall?.copyWith(color: p.goldInk)),
              const Spacer(),
              for (final s in const [0.8, 1.0, 1.2])
                Padding(
                  padding: const EdgeInsets.only(left: 6),
                  child: ChoiceChip(
                    label: Text(s.toString()),
                    selected: _speed == s,
                    onSelected: (_) async {
                      setState(() => _speed = s);
                      await _player.setSpeed(s);
                    },
                  ),
                ),
            ],
          ),
          const SizedBox(height: 10),
          if (_files.isEmpty)
            Text('لا تسجيلات بعد.', style: theme.textTheme.labelSmall)
          else
            ..._files.map((f) {
              final name = f.path.split('/').last;
              final mb = (f.statSync().size / (1024 * 1024)).toStringAsFixed(1);
              return Material(
                color: p.surface,
                borderRadius: BorderRadius.circular(14),
                child: ListTile(
                  leading: Icon(
                    _playingPath == f.path && _player.playing ? Icons.pause_circle_filled_rounded : Icons.play_circle_outline_rounded,
                    color: p.goldInk,
                  ),
                  title: Text('تسجيل $name', style: theme.textTheme.bodyMedium),
                  subtitle: Text('$mb م.ب', style: theme.textTheme.labelSmall),
                  onTap: () => _play(f),
                  trailing: IconButton(
                    icon: const Icon(Icons.delete_outline_rounded),
                    onPressed: () async {
                      try {
                        if (_playingPath == f.path) await _player.stop();
                        await f.delete();
                      } catch (_) {}
                      await _reload();
                    },
                  ),
                ),
              );
            }),
        ],
      ),
    );
  }
}

