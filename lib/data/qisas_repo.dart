import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:http/http.dart' as http;
import 'package:path_provider/path_provider.dart';

/// قيم الفهرس جاية من ملف JSON وممكن تكون رقم أو نص ("1"، "93.0")،
/// فبنقراها بتسامح بدل ما نرمي استثناء يوقف الشاشة كلها.
int _asInt(Object? v, [int fallback = 0]) {
  if (v is int) return v;
  if (v is num) return v.round();
  if (v is String) return int.tryParse(v.trim()) ?? double.tryParse(v.trim())?.round() ?? fallback;
  return fallback;
}

/// جذر الموقع؛ مسار الصوت هو نفس مسار الموقع (`audio/qisas/ID/NN.mp3`).
const String kQisasAudioBase = 'https://youssefjooaz09-byte.github.io/amal-liakhirtak/';

/// فهرس القصص على الموقع. بيتنزّل عند التشغيل، فالقصص الجديدة بتوصل من غير
/// نسخة جديدة من التطبيق. الملف المضمّن في الـAPK بيفضل شبكة الأمان أوفلاين.
const String kQisasIndexUrl = 'https://youssefjooaz09-byte.github.io/basair/qisas.json';

const String _kCacheFile = 'qisas_index.json';

/// جزء واحد من حكاية: ملف صوت يُبثّ من الموقع + نص الراوي.
class QisasPart {
  const QisasPart({required this.index, required this.url, required this.seconds, required this.text});

  final int index;
  /// رابط الصوت على موقع رشاد (بث مباشر، بدون تضمين في التطبيق).
  final String url;
  final int seconds;
  final String text;
}

/// حكاية كاملة (آدم، نوح، ...) مقسومة أجزاء صوتية.
class QisasStory {
  const QisasStory({required this.id, required this.title, required this.parts, required this.seconds});

  final String id;
  final String title;
  final List<QisasPart> parts;
  final int seconds;
}

/// قصص الأنبياء بالراوي المصري: النص والفهرس مضمّنان، والصوت يُبثّ من الموقع (يحتاج إنترنت).
class QisasRepo {
  QisasRepo._();
  static final QisasRepo i = QisasRepo._();

  List<QisasStory>? _cache;

  /// الاختبارات بتقفلها عشان ما تحاولش تتصل بالنت.
  static bool allowRemote = true;

  Future<List<QisasStory>> load() async {
    final cached = _cache;
    if (cached != null) return cached;
    // ١) كاش القرص: أسرع، ومش محتاج نت.
    final disk = await _readDisk();
    if (disk != null) {
      try {
        _cache = _parse(disk);
        unawaited(refresh());
        return _cache!;
      } catch (_) {/* كاش تالف: نكمّل للمضمّن */}
    }
    // ٢) مفيش كاش: جرّب الموقع بمهلة قصيرة، وإلا المضمّن.
    final remote = await _fetch(const Duration(seconds: 4));
    if (remote != null) {
      try {
        _cache = _parse(remote);
        unawaited(_writeDisk(remote));
        return _cache!;
      } catch (_) {}
    }
    final raw = jsonDecode(
        await rootBundle.loadString('assets/data/qisas.json')) as Map<String, dynamic>;
    _cache = _parse(raw);
    unawaited(refresh());
    return _cache!;
  }

  /// تنزيل الفهرس من الموقع. بيرجع false بهدوء لو النت قطع أو الملف تالف،
  /// والقايمة اللي على الشاشة ما بتتغيّرش في الحالتين.
  Future<bool> refresh({Duration timeout = const Duration(seconds: 6)}) async {
    final remote = await _fetch(timeout);
    if (remote == null) return false;
    try {
      final parsed = _parse(remote);
      _cache = parsed;
      await _writeDisk(remote);
      return true;
    } catch (_) {
      return false;
    }
  }

  Future<Map<String, dynamic>?> _fetch(Duration timeout) async {
    if (!allowRemote) return null;
    try {
      final res = await http
          .get(Uri.parse(kQisasIndexUrl), headers: const {'cache-control': 'no-cache'})
          .timeout(timeout);
      if (res.statusCode != 200) return null;
      final body = jsonDecode(utf8.decode(res.bodyBytes));
      return body is Map<String, dynamic> ? body : null;
    } catch (_) {
      return null;
    }
  }

  Future<File?> _cacheFile() async {
    try {
      final dir = await getApplicationSupportDirectory();
      return File('${dir.path}/$_kCacheFile');
    } catch (_) {
      return null;
    }
  }

  Future<Map<String, dynamic>?> _readDisk() async {
    try {
      final f = await _cacheFile();
      if (f == null || !await f.exists()) return null;
      final body = jsonDecode(await f.readAsString());
      return body is Map<String, dynamic> ? body : null;
    } catch (_) {
      return null;
    }
  }

  Future<void> _writeDisk(Map<String, dynamic> data) async {
    try {
      final f = await _cacheFile();
      await f?.writeAsString(jsonEncode(data));
    } catch (_) {/* مش مشكلة: المضمّن موجود */}
  }

  /// تحليل الفهرس. بيرمي FormatException لو الملف مش فهرس قصص صالح.
  List<QisasStory> _parse(Map<String, dynamic> raw) {
    final list = raw['stories'];
    if (list is! List) throw const FormatException('مفيش stories');
    final out = <QisasStory>[];
    for (final s in list) {
      if (s is! Map) continue;
      final m = s as Map<String, dynamic>;
      final id = m['id'];
      final title = m['title_ar'];
      final partsRaw = m['parts'];
      if (id is! String || title is! String || partsRaw is! List) continue;
      final parts = <QisasPart>[];
      var total = 0;
      for (final p in partsRaw) {
        if (p is! Map) continue;
        final pm = p as Map<String, dynamic>;
        final file = pm['file'];
        if (file is! String || file.isEmpty) continue;
        final secs = _asInt(pm['duration_sec']);
        total += secs;
        parts.add(QisasPart(
          index: _asInt(pm['index'], parts.length + 1),
          url: '$kQisasAudioBase$file',
          seconds: secs,
          text: (pm['text_ar'] as String?) ?? '',
        ));
      }
      if (parts.isEmpty) continue;
      out.add(QisasStory(id: id, title: title, parts: parts, seconds: total));
    }
    if (out.isEmpty) throw const FormatException('فهرس فاضي');
    return out;
  }
}
