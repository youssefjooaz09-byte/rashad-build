class Ayah {
  const Ayah({required this.n, required this.text, required this.juz, required this.page});
  final int n;
  final String text;
  final int juz;
  final int page;

  /// نسخة معدّلة من الآية. أي حقل جديد يتضاف للكلاس بيتنسخ هنا لوحده،
  /// فمافيش خطر إن حقل يضيع لما نحضّر نسخة من النص.
  Ayah copyWith({int? n, String? text, int? juz, int? page}) => Ayah(
        n: n ?? this.n,
        text: text ?? this.text,
        juz: juz ?? this.juz,
        page: page ?? this.page,
      );

  factory Ayah.fromJson(Map<String, dynamic> j) => Ayah(
        n: j['n'] as int,
        text: j['t'] as String,
        juz: (j['j'] ?? 1) as int,
        page: (j['p'] ?? 1) as int,
      );
}

class Surah {
  const Surah({
    required this.n,
    required this.name,
    required this.englishName,
    required this.translation,
    required this.type,
    required this.ayahs,
  });
  final int n;
  final String name;
  final String englishName;
  final String translation;
  final String type;
  final List<Ayah> ayahs;

  int get ayahCount => ayahs.length;
  // «Meccan» و«Medinan» الاتنين بيبدأوا بـ m، فالمقارنة بحرف واحد كانت
  // بتخلّي كل السور «مكية». الفرق الحقيقي في mecc / medin.
  bool get isMeccan => type.toLowerCase().startsWith('mecc');

  /// Name without the leading «سُورَةُ».
  String get shortName {
    final trimmed = name.replaceFirst(RegExp(r'^سُورَةُ\s*'), '');
    return trimmed.isEmpty ? name : trimmed;
  }

  factory Surah.fromJson(Map<String, dynamic> j) => Surah(
        n: j['n'] as int,
        name: j['name'] as String,
        englishName: j['en'] as String? ?? '',
        translation: j['tr'] as String? ?? '',
        type: j['type'] as String? ?? 'Meccan',
        ayahs: (j['ayahs'] as List).map((e) => Ayah.fromJson(e as Map<String, dynamic>)).toList(),
      );
}

class JuzStart {
  const JuzStart({required this.juz, required this.surah, required this.ayah});
  final int juz;
  final int surah;
  final int ayah;

  factory JuzStart.fromJson(Map<String, dynamic> j) =>
      JuzStart(juz: j['j'] as int, surah: j['s'] as int, ayah: j['a'] as int);
}

class Reciter {
  const Reciter({
    required this.key,
    required this.name,
    required this.riwaya,
    required this.server,
    required this.available,
    required this.source,
    this.overrides = const {},
  });
  final String key;
  final String name;
  final String riwaya;
  final String server;
  final List<int> available;
  final String source;

  /// أسماء ملفات استثنائية لسور معيّنة (مثال: الزلزلة عند الأرشيف باسم 99.mp3).
  final Map<int, String> overrides;

  /// كل قارئ عنده سور متاحة بيتشغّل؛ والقائمة اللي بتظهر هي السور الموجودة فعلاً.
  bool get streamable => server.isNotEmpty;

  /// نص القرآن اللي في التطبيق بقراءة حفص عن عاصم. أي شيخ بقراءة تانية
  /// (ورش، قالون، الدوري، يعقوب...) مش بنعرض له النص، عشان مايبقاش صوت
  /// بقراءة ونص بقراءة تانية تحته.
  bool get isHafs => riwaya.contains('حفص');

  bool hasSurah(int n) => available.contains(n);
  /// لو الاستثناء رابط كامل (مصدر تاني لنفس القارئ) بيستخدم زي ما هو.
  String urlFor(int surah) {
    final o = overrides[surah];
    if (o != null && o.startsWith('http')) return o;
    return '$server${o ?? '${surah.toString().padLeft(3, '0')}.mp3'}';
  }

  factory Reciter.fromJson(Map<String, dynamic> j) => Reciter(
        key: j['key'] as String,
        name: j['name'] as String,
        riwaya: j['riwaya'] as String? ?? '',
        server: j['server'] as String? ?? '',
        available: ((j['available'] as List?) ?? const []).map((e) => e as int).toList(),
        source: j['src'] as String? ?? '',
        overrides: ((j['overrides'] as Map?) ?? const {})
            .map((k, v) => MapEntry(int.parse('$k'), '$v')),
      );
}

class SearchHit {
  const SearchHit({required this.surah, required this.ayah});
  final Surah surah;
  final Ayah ayah;
}
