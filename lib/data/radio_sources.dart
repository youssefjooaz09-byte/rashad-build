import 'dart:async';

import 'package:http/http.dart' as http;

/// مصدر بث لإذاعة القرآن الكريم من القاهرة.
class RadioSource {
  const RadioSource(this.url, {required this.label, this.hls = false});

  /// الرابط الأساسي (قبل أي تحويل).
  final String url;

  /// وصف قصير يظهر للمستخدم تحت اسم الإذاعة.
  final String label;

  /// بث HLS (m3u8) بدل mp3 مباشر.
  final bool hls;
}

/// الترتيب مقصود: بث الموقع الرسمي للإذاعة أولًا، وبعده بث بديل متحقَّق منه.
/// الاتنين اتجربوا فعليًا وبيرجّعوا صوت شغال (مش مجرد 200).
const List<RadioSource> kRadioSources = <RadioSource>[
  RadioSource(
    'https://service.webvideocore.net/'
    'CL1olYogIrDWvwqiIKK7eCxOS4PStqG9DuEjAr2ZjZQtvS3d4y9r0cvRhvS17SGN/'
    'a_7a4vuubc6mo8.m3u8',
    label: 'الموقع الرسمي للإذاعة',
    hls: true,
  ),
  RadioSource(
    'https://stream.radiojar.com/8s5u5tpdtwzuv',
    label: 'بث بديل',
  ),
];

/// روابط radiojar بترد 302 على سيرفر http، وأندرويد بيمنع http افتراضيًا،
/// فالتشغيل بيفشل قبل ما يبدأ. بنحوّل نفس الرابط لنسخته الـhttps.
String httpsEdgeUrl(String url) {
  final u = Uri.tryParse(url);
  if (u == null || u.scheme != 'http') return url;
  return u.replace(scheme: 'https').toString();
}

/// يحوّل رابط مصدر إلى رابط قابل للتشغيل على أندرويد (https فقط).
/// بيرجع نفس الرابط لو مفيش تحويل أو حصلت مشكلة — التشغيل بيجرّب وقتها.
Future<String> resolvePlayableUrl(String url, {http.Client? client}) async {
  final u = Uri.tryParse(url);
  if (u == null || u.scheme != 'https') return httpsEdgeUrl(url);
  final c = client ?? http.Client();
  try {
    final req = http.Request('GET', u)..followRedirects = false;
    final res = await c.send(req).timeout(const Duration(seconds: 12));
    // بنقفل الاتصال فورًا بعد الهيدرز: لو ده بث مش تحويل، مبنستناش الصوت هنا.
    final sub = res.stream.listen((_) {}, onError: (_) {});
    unawaited(sub.cancel());
    final loc = res.headers['location'];
    if (loc == null || loc.isEmpty) return url;
    return httpsEdgeUrl(u.resolve(loc).toString());
  } catch (_) {
    return url;
  } finally {
    if (client == null) c.close();
  }
}
