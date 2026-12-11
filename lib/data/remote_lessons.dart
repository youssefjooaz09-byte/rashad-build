import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:path_provider/path_provider.dart';

import 'extra_repo.dart';

/// جذر ملفات البيانات على موقع رشاد. دروس الحويني وحسان تُحمَّل من هنا وقت
/// التشغيل ولا تُضمَّن في التطبيق.
const String kSiteData =
    'https://youssefjooaz09-byte.github.io/amal-liakhirtak/data/';

/// فيديو داخل سلسلة.
class RemoteVideo {
  const RemoteVideo(this.id, this.title);
  final String id;
  final String title;
}

class RemoteSeries {
  const RemoteSeries({
    required this.id,
    required this.title,
    required this.videos,
  });
  final String id;
  final String title;
  final List<RemoteVideo> videos;
}

/// شيخ بسلاسله وعدد ملفات «فيديوهات أخرى» (كل ملف حتى ٥٠٠ فيديو، يُجلب عند الطلب).
class RemoteSheikh {
  RemoteSheikh({
    required this.key,
    required this.name,
    required this.series,
    required this.otherChunks,
    required this.total,
  });
  final String key;
  final String name;
  final List<RemoteSeries> series;
  final int otherChunks;
  final int total;

  Lesson lesson(RemoteVideo v, String group) =>
      Lesson(id: v.id, title: v.title, group: group, author: name);
}

class RemoteLessons {
  RemoteLessons._();
  static final RemoteLessons i = RemoteLessons._();

  List<RemoteSheikh> sheikhs = const [];

  /// للاختبارات فقط: يستبدل الجلب الحقيقي من الموقع.
  @visibleForTesting
  static Future<void> Function()? debugRefreshOverride;
  final Map<String, List<RemoteVideo>> _chunks = {};

  /// يقتطع JSON من نص `window.NAME=...;` (كائن أو مصفوفة).
  static Object? _json(String body) {
    final eq = body.indexOf('=');
    if (eq < 0) return null;
    var t = body.substring(eq + 1).trim();
    if (t.endsWith(';')) t = t.substring(0, t.length - 1);
    return jsonDecode(t);
  }

  static List<RemoteVideo> parseVideos(Object? raw) {
    if (raw is! List) return const [];
    return [
      for (final e in raw)
        if (e is Map &&
            e['v'] is String &&
            (e['v'] as String).isNotEmpty &&
            e['t'] is String &&
            (e['t'] as String).isNotEmpty)
          RemoteVideo(e['v'] as String, e['t'] as String),
    ];
  }

  /// يقرأ ملف الشيخ الرئيسي `{name,u,series:[{id,t,v:[{v,t}]}]}`.
  static (String, List<RemoteSeries>)? parseSheikh(String body) {
    final d = _json(body);
    if (d is! Map || d['series'] is! List) return null;
    final out = <RemoteSeries>[];
    for (final s in d['series'] as List) {
      if (s is! Map || s['t'] is! String) continue;
      final v = parseVideos(s['v']);
      if (v.isEmpty) continue;
      out.add(
        RemoteSeries(
          id: '${s['id'] ?? ''}',
          title: s['t'] as String,
          videos: v,
        ),
      );
    }
    return ((d['name'] as String?) ?? '', out);
  }

  Future<File> _cache(String name) async =>
      File('${(await getApplicationDocumentsDirectory()).path}/remote_$name');

  /// الشبكة أولًا ثم النسخة المحفوظة (للعمل بلا إنترنت).
  Future<String?> _fetch(String name) async {
    String? body;
    try {
      final res = await http
          .get(Uri.parse('$kSiteData$name'))
          .timeout(const Duration(seconds: 15));
      if (res.statusCode == 200) {
        body = utf8.decode(res.bodyBytes);
        await (await _cache(name)).writeAsString(body);
      }
    } catch (_) {}
    if (body != null) return body;
    try {
      final f = await _cache(name);
      if (await f.exists()) return await f.readAsString();
    } catch (_) {}
    return null;
  }

  /// يحمّل الفهرس الصغير ثم ملف كل شيخ. ما فشل يُترك دون أن يعطّل غيره.
  Future<void> refresh() async {
    final override = debugRefreshOverride;
    if (override != null) {
      await override();
      return;
    }
    final idx = await _fetch('sheikhs-x-index.js');
    if (idx == null) return;
    final out = <RemoteSheikh>[];
    try {
      final d = _json(idx);
      if (d is Map) {
        final entries = [
          for (final e in d.entries)
            if (e.value is Map && (e.value as Map)['k'] is String) e,
        ];
        // ملفات الشيوخ تُجلب معًا حتى تظهر الدروس بسرعة من أول فتح.
        final bodies = await Future.wait([
          for (final e in entries)
            _fetch('sheikhs-${(e.value as Map)['k']}.js'),
        ]);
        for (var i = 0; i < entries.length; i++) {
          final e = entries[i];
          final m = e.value as Map;
          final body = bodies[i];
          if (body == null) continue;
          final p = parseSheikh(body);
          if (p == null || p.$2.isEmpty) continue;
          out.add(
            RemoteSheikh(
              key: m['k'] as String,
              name: p.$1.isEmpty ? e.key as String : p.$1,
              series: p.$2,
              otherChunks: (m['chunks'] as num?)?.toInt() ?? 0,
              total: (m['c'] as num?)?.toInt() ?? 0,
            ),
          );
        }
      }
    } catch (_) {}
    if (out.isNotEmpty) sheikhs = out;
  }

  /// ملف «فيديوهات أخرى» رقم [n] (من ١) للشيخ [key].
  Future<List<RemoteVideo>> other(String key, int n) async {
    final k = '$key-$n';
    final c = _chunks[k];
    if (c != null) return c;
    final body = await _fetch('sheikhs-$key-other-$n.js');
    if (body == null) return const [];
    try {
      final v = parseVideos(_json(body));
      if (v.isNotEmpty) _chunks[k] = v;
      return v;
    } catch (_) {
      return const [];
    }
  }
}
