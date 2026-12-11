import 'package:flutter/material.dart';
import 'dart:async';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

import '../../data/library_store.dart';
import 'package:just_audio/just_audio.dart';
import 'package:just_audio_background/just_audio_background.dart';
import 'package:path_provider/path_provider.dart';

import '../../core/app_state.dart';
import '../../data/models.dart';

/// عنصر في قائمة التشغيل العامة.
class AudioItem {
  const AudioItem({
    required this.id,
    required this.title,
    required this.subtitle,
    required this.url,
    this.live = false,
  });

  /// معرّف ثابت (الرابط غالبًا) يُستخدم لتمييز العنصر الجاري وللملف المنزَّل.
  final String id;
  final String title;
  final String subtitle;
  final String url;

  /// بث مباشر: لا مدة ولا سحب ولا تنزيل.
  final bool live;
}

enum PlayMode { sequential, repeatOne, repeatAll, shuffle }

/// مشغّل واحد لكل التطبيق: التلاوات والدروس والابتهالات والإذاعة كلها تمر منه،
/// والشريط السفلي والإشعار يتحكمان فيه.
/// بيتفعّل طول ما شيت المشغل مفتوح، فالشريط الصغير يختفي وميبقاش فيه لاعبين.
final ValueNotifier<bool> playerSheetOpen = ValueNotifier<bool>(false);

/// الآية اللي المشغّل واقف عليها دلوقتي: (سورة، آية). القارئ بيستخدمها عشان
/// يلوّن الآية في الصفحة وهي شغالة.
final ValueNotifier<(int, int)?> nowPlayingAyah = ValueNotifier<(int, int)?>(null);

class AudioController extends ChangeNotifier {
  AudioController._() {
    player.currentIndexStream.listen((i) {
      if (i != null && i != index && i < queue.length) {
        index = i;
        notifyListeners();
      }
    });
    player.playerStateStream.listen((s) {
      // «الانتقال التلقائي» مقفول: نقف في آخر السورة بدل ما نكمّل للي بعدها.
      if (s.processingState == ProcessingState.completed &&
          !autoNext &&
          player.loopMode == LoopMode.off) {
        unawaited(player.pause());
        unawaited(player.seek(Duration.zero));
      }
      notifyListeners();
    });
  }
  static final AudioController i = AudioController._();

  final AudioPlayer player = AudioPlayer(
    audioLoadConfiguration: const AudioLoadConfiguration(
      androidLoadControl: AndroidLoadControl(
        minBufferDuration: Duration(seconds: 15),
        maxBufferDuration: Duration(seconds: 50),
        bufferForPlaybackDuration: Duration(milliseconds: 800),
        bufferForPlaybackAfterRebufferDuration: Duration(seconds: 2),
      ),
    ),
  );

  List<AudioItem> queue = const [];
  int index = 0;
  PlayMode mode = PlayMode.sequential;
  double speed = 1.0;
  /// الانتقال للي بعدها لما التلاوة تخلص (بيتغيّر من الإعدادات).
  bool autoNext = true;
  bool loading = false;
  String? error;

  /// تقدم التنزيل لكل معرّف (0..1)، والمنزَّل بالفعل في [downloaded].
  final Map<String, double> downloading = {};
  final Set<String> downloaded = {};

  bool get active => queue.isNotEmpty;
  AudioItem? get current => active && index < queue.length ? queue[index] : null;

  // ---------------------------------------------------------------- playback

  String _localName(String id) => id.hashCode.toUnsigned(32).toRadixString(16);

  Future<Directory> _dir() async {
    final docs = await getApplicationDocumentsDirectory();
    final d = Directory('${docs.path}/audio_downloads');
    if (!await d.exists()) await d.create(recursive: true);
    return d;
  }

  Future<File> _file(String id) async => File('${(await _dir()).path}/${_localName(id)}.mp3');

  MediaItem _tag(AudioItem it) => MediaItem(
        id: it.id,
        title: it.title,
        artist: it.subtitle,
        album: 'رشاد',
      );

  Future<AudioSource> _source(AudioItem it) async {
    if (!it.live) {
      final f = await _file(it.id);
      if (f.existsSync() && f.lengthSync() > 10000) {
        downloaded.add(it.id);
        return AudioSource.file(f.path, tag: _tag(it));
      }
    }
    if (it.url.startsWith('asset:///')) return AudioSource.asset(it.url.substring(9), tag: _tag(it));
    return AudioSource.uri(
      Uri.parse(await _resolveUrl(it.url)),
      tag: _tag(it),
    );
  }

  /// روابط archive.org/download بتحول (302) لسيرفر تاني، وأول بايت عبر التحويل
  /// بياخد من ٣ لـ٩ ثواني والسيرفر المباشر أسرع ٣-٦ مرات، فبنحل التحويل الأول.
  final Map<String, String> _resolvedUrls = {};

  Future<String> _resolveUrl(String url) async {
    final cached = _resolvedUrls[url];
    if (cached != null) return cached;
    if (!url.contains('archive.org/download/')) return url;
    try {
      final client = http.Client();
      try {
        final req = http.Request('GET', Uri.parse(url))
          ..followRedirects = false
          ..headers['Range'] = 'bytes=0-0';
        final res = await client.send(req).timeout(const Duration(seconds: 12));
        final loc = res.headers['location'] ?? '';
        await res.stream.drain<void>().timeout(const Duration(seconds: 3));
        if (loc.startsWith('https://') && loc.contains('archive.org/')) {
          _resolvedUrls[url] = loc;
          return loc;
        }
      } finally {
        client.close();
      }
    } catch (_) {}
    return url;
  }

  /// يشغّل قائمة كاملة من [start]؛ التالي والسابق والإشعار يمشون عليها.
  Future<void> playQueue(List<AudioItem> items, int start) async {
    if (items.isEmpty) return;
    loading = true;
    error = null;
    queue = items;
    index = start.clamp(0, items.length - 1);
    notifyListeners();
    try {
      await _startPlayback(items);
    } catch (_) {
      // محاولة تانية واحدة: نمسح الروابط المحلولة ونحلها من جديد قبل ما نستسلم.
      _resolvedUrls.clear();
      try {
        await _startPlayback(items);
      } catch (_) {
        loading = false;
        error = 'تعذر التشغيل من archive.org. جرّب «نزّل المقطع» وشغله من غير إنترنت.';
        notifyListeners();
      }
    }
  }

  Future<void> _startPlayback(List<AudioItem> items) async {
    await player.stop();
    final sources = [for (final it in items) await _source(it)];
    await player.setAudioSources(sources, initialIndex: index, initialPosition: Duration.zero);
    await _applyMode();
    await player.setSpeed(speed);
    loading = false;
    notifyListeners();
    unawaited(player.play());
  }

  Future<void> playOne(AudioItem item) => playQueue([item], 0);

  /// تلاوة سورة: القائمة هي سور القارئ المتاحة، فيتابع للسورة التالية.
  Future<void> playSurah(Reciter reciter, Surah surah, {List<Surah>? all}) async {
    final surahs = (all ?? const <Surah>[]).where((s) => reciter.streamable && reciter.hasSurah(s.n)).toList();
    final list = surahs.isEmpty ? [surah] : surahs;
    final items = [
      for (final s in list)
        AudioItem(
          id: reciter.urlFor(s.n),
          title: 'سورة ${s.shortName}',
          subtitle: reciter.name,
          url: reciter.urlFor(s.n),
        ),
    ];
    var start = list.indexWhere((s) => s.n == surah.n);
    if (start < 0) start = 0;
    await playQueue(items, start);
  }

  Future<void> toggle() async {
    if (player.playing) {
      await player.pause();
    } else {
      await player.play();
    }
    notifyListeners();
  }

  Future<void> next() async {
    if (player.hasNext) await player.seekToNext();
  }

  Future<void> previous() async {
    if (player.position > const Duration(seconds: 4) || !player.hasPrevious) {
      await player.seek(Duration.zero);
    } else {
      await player.seekToPrevious();
    }
  }

  Future<void> jumpTo(int i) async {
    if (i < 0 || i >= queue.length) return;
    index = i;
    await player.seek(Duration.zero, index: i);
    if (!player.playing) unawaited(player.play());
    notifyListeners();
  }

  Future<void> _applyMode() async {
    switch (mode) {
      case PlayMode.sequential:
        await player.setShuffleModeEnabled(false);
        await player.setLoopMode(LoopMode.off);
      case PlayMode.repeatOne:
        await player.setShuffleModeEnabled(false);
        await player.setLoopMode(LoopMode.one);
      case PlayMode.repeatAll:
        await player.setShuffleModeEnabled(false);
        await player.setLoopMode(LoopMode.all);
      case PlayMode.shuffle:
        await player.setShuffleModeEnabled(true);
        await player.setLoopMode(LoopMode.all);
    }
  }

  Future<void> setMode(PlayMode m, {AppState? state}) async {
    mode = m;
    await _applyMode();
    if (state != null) {
      await state.setPlayMode(switch (m) {
        PlayMode.sequential => 'متتابع',
        PlayMode.repeatOne => 'تكرار السورة',
        PlayMode.repeatAll || PlayMode.shuffle => 'تكرار الكل',
      });
    }
    notifyListeners();
  }

  /// بيطبّق إعدادات التلاوة المحفوظة (النمط والسرعة) على المشغّل.
  Future<void> applySaved(AppState state) async {
    mode = switch (state.playModeLabel) {
      'تكرار السورة' => PlayMode.repeatOne,
      'تكرار الكل' => PlayMode.repeatAll,
      _ => PlayMode.sequential,
    };
    speed = state.playSpeed;
    autoNext = state.autoNext;
    await _applyMode();
    await player.setSpeed(speed);
    notifyListeners();
  }

  Future<void> cycleMode() => setMode(PlayMode.values[(mode.index + 1) % PlayMode.values.length]);

  Future<void> setSpeed(double v, {AppState? state}) async {
    speed = v;
    await player.setSpeed(v);
    if (state != null) await state.setPlaySpeed(v);
    notifyListeners();
  }

  Future<void> stop() async {
    await player.stop();
    queue = const [];
    index = 0;
    error = null;
    notifyListeners();
  }

  // ------------------------------------------------------------ sleep timer

  Timer? _sleepTimer;
  DateTime? sleepAt;

  /// مؤقت النوم: يوقف التشغيل بعد المدة. null يلغيه.
  void setSleep(Duration? d) {
    _sleepTimer?.cancel();
    if (d == null) {
      sleepAt = null;
    } else {
      sleepAt = DateTime.now().add(d);
      _sleepTimer = Timer(d, () async {
        sleepAt = null;
        await player.pause();
        notifyListeners();
      });
    }
    notifyListeners();
  }

  // --------------------------------------------------------------- downloads

  Future<bool> isDownloaded(AudioItem it) async {
    final f = await _file(it.id);
    final ok = f.existsSync() && f.lengthSync() > 10000;
    if (ok) downloaded.add(it.id);
    return ok;
  }

  /// ينزّل المقطع إلى مساحة التطبيق ليُشغَّل بدون إنترنت في المرات القادمة.
  /// تنزيلات اتطلب إلغاؤها؛ الحلقة بتشوفها وتقف وتنضّف الجزء الناقص.
  final Set<String> _cancelRequested = {};

  void cancelDownload(String id) {
    if (downloading.containsKey(id)) _cancelRequested.add(id);
  }

  Future<void> cancelAll() async {
    for (final id in downloading.keys.toList()) {
      _cancelRequested.add(id);
    }
  }

  /// يمسح أي أجزاء ناقصة (.part) فضلت من تنزيلات اتلغت أو انقطعت.
  Future<void> clearPartials() async {
    try {
      final dir = await _dir();
      if (!dir.existsSync()) return;
      for (final f in dir.listSync()) {
        if (f is File && f.path.endsWith('.part')) {
          try {
            await f.delete();
          } catch (_) {}
        }
      }
    } catch (_) {}
    notifyListeners();
  }

  Future<bool> download(AudioItem it) async {
    if (it.live || downloading.containsKey(it.id)) return false;
    if (await isDownloaded(it)) return true;
    _cancelRequested.remove(it.id);
    downloading[it.id] = 0;
    notifyListeners();
    final target = await _file(it.id);
    final part = File('${target.path}.part');
    final client = http.Client();
    try {
      // استكمال: لو فيه جزء محمّل من محاولة سابقة نكمل منه بدل ما نبدأ من الصفر.
      var have = part.existsSync() ? part.lengthSync() : 0;
      final req = http.Request('GET', Uri.parse(await _resolveUrl(it.url)));
      if (have > 0) req.headers['Range'] = 'bytes=$have-';
      final res = await client.send(req);
      if (res.statusCode != 200 && res.statusCode != 206) throw HttpException('status ${res.statusCode}');
      final resumed = res.statusCode == 206 && have > 0;
      if (!resumed) have = 0;
      final total = (res.contentLength ?? 0) + have;
      var got = have;
      final sink = part.openWrite(mode: resumed ? FileMode.append : FileMode.write);
      var cancelled = false;
      try {
        await for (final chunk in res.stream) {
          if (_cancelRequested.contains(it.id)) {
            cancelled = true;
            break;
          }
          sink.add(chunk);
          got += chunk.length;
          if (total > 0) {
            downloading[it.id] = got / total;
            notifyListeners();
          }
        }
      } finally {
        await sink.close();
      }
      if (cancelled) {
        // الإلغاء بينضّف الجزء الناقص: مفيش ملفات مركونة على الجهاز.
        try {
          if (part.existsSync()) await part.delete();
        } catch (_) {}
        return false;
      }
      if (got < 10000) throw const FormatException('file too small');
      await part.rename(target.path);
      downloaded.add(it.id);
      await LibraryStore.i.rememberDownload(it);
      return true;
    } catch (e) {
      // الجزء الناقص يبقى على الجهاز ليُستكمل عند المحاولة التالية.
      error = 'انقطع التنزيل. اضغط تنزيل مرة أخرى ليكمل من حيث توقف.';
      return false;
    } finally {
      client.close();
      downloading.remove(it.id);
      notifyListeners();
    }
  }

  Future<void> removeDownload(AudioItem it) async {
    final f = await _file(it.id);
    if (f.existsSync()) await f.delete();
    downloaded.remove(it.id);
    await LibraryStore.i.forgetDownload(it.id);
    notifyListeners();
  }
}
