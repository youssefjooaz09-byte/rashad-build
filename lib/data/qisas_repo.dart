import 'dart:convert';

import 'package:flutter/services.dart';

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

  Future<List<QisasStory>> load() async {
    final cached = _cache;
    if (cached != null) return cached;
    final raw = jsonDecode(await rootBundle.loadString('assets/data/qisas.json')) as Map<String, dynamic>;
    final out = <QisasStory>[];
    for (final s in (raw['stories'] as List)) {
      final m = s as Map<String, dynamic>;
      final parts = <QisasPart>[];
      var total = 0;
      for (final p in (m['parts'] as List)) {
        final pm = p as Map<String, dynamic>;
        final secs = _asInt(pm['duration_sec']);
        total += secs;
        parts.add(QisasPart(
          index: _asInt(pm['index'], parts.length + 1),
          url: '$kQisasAudioBase${pm['file']}',
          seconds: secs,
          text: (pm['text_ar'] as String?) ?? '',
        ));
      }
      out.add(QisasStory(
        id: m['id'] as String,
        title: m['title_ar'] as String,
        parts: parts,
        seconds: total,
      ));
    }
    _cache = out;
    return out;
  }
}
