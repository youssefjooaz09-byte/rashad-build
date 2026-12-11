import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:http/http.dart' as http;
import 'package:path_provider/path_provider.dart';

import 'adhan_library.dart';

/// مصدر الكتالوج البعيد: ملف JSON على موقع رشاد. يُضاف مؤذنون جدد بتعديل
/// الملف فقط دون إعادة بناء التطبيق. كل عنصر يلزمه ترخيص ومصدر، وإلا يُتجاهل.
const String kMuezzinCatalogUrl = 'https://youssefjooaz09-byte.github.io/amal-liakhirtak/data/muezzin.json';

class MuezzinEntry {
  const MuezzinEntry({
    required this.id,
    required this.name,
    required this.country,
    required this.mosque,
    required this.license,
    required this.credit,
    required this.page,
    required this.url,
    this.bundled,
    this.bytes,
  });

  final String id;
  final String name;
  final String country;
  final String mosque;
  final String license;
  final String credit;
  final String page;

  /// رابط الاستماع والتنزيل (للمضمّن: مورد أندرويد).
  final String url;

  /// المضمّن في التطبيق: وحده يصلح صوتًا لإشعار الأذان.
  final Adhan? bundled;
  final int? bytes;

  bool get isBundled => bundled != null;
}

class MuezzinCatalog {
  MuezzinCatalog._();
  static final MuezzinCatalog i = MuezzinCatalog._();

  /// التحميل البعيد متوقف دلوقتي: مفيش أي صوت أذان في التطبيق ولا في الكتالوج،
  /// فمفيش داعي نضرب الشبكة ولا نقرا نسخة قديمة محفوظة على الجهاز.
  /// يرجع true أول ما تتحط أصوات أذان في [kAdhans].
  static const bool remoteEnabled = false;

  List<MuezzinEntry> remote = const [];
  bool loaded = false;

  /// فشل تحديث الكتالوج من الشبكة ومافيش نسخة محفوظة نعرضها.
  bool failed = false;

  List<MuezzinEntry> get bundled => [
        for (final a in kAdhans)
          MuezzinEntry(
            id: a.id,
            name: a.name,
            country: a.country.isEmpty ? 'غير محدد' : a.country,
            mosque: a.mosque,
            license: a.license,
            credit: a.credit,
            page: a.page,
            url: a.previewUri,
            bundled: a,
          ),
      ];

  /// المضمّن أولًا، وبعده البعيد من غير تكرار: لو الكتالوج البعيد فيه نفس
  /// المؤذن المضمّن (زي ما هو حاصل دلوقتي) مايتعرضش مرتين.
  List<MuezzinEntry> get all {
    final have = {for (final a in kAdhans) a.id};
    return [
      ...bundled,
      for (final e in remote)
        if (!have.contains(e.id.replaceFirst('r:', ''))) e,
    ];
  }

  List<String> get countries {
    final s = <String>{for (final e in all) e.country};
    return s.toList()..sort();
  }

  /// يقبل عنصرًا واحدًا فقط إن كان له ترخيص ومصدر ورابط https؛ غير ذلك يُرفض.
  static MuezzinEntry? parseEntry(Map<String, dynamic> j) {
    final id = j['id'];
    final name = j['name'];
    final url = j['url'];
    final lic = (j['license'] as String?)?.trim() ?? '';
    final credit = (j['credit'] as String?)?.trim() ?? '';
    final page = (j['page'] as String?)?.trim() ?? '';
    if (id is! String || name is! String || url is! String) return null;
    if (!url.startsWith('https://') || lic.isEmpty || credit.isEmpty || !page.startsWith('https://')) return null;
    return MuezzinEntry(
      id: 'r:$id',
      name: name,
      country: (j['country'] as String?) ?? 'غير محدد',
      mosque: (j['mosque'] as String?) ?? '',
      license: lic,
      credit: credit,
      page: page,
      url: url,
      bytes: (j['bytes'] as num?)?.toInt(),
    );
  }

  static List<MuezzinEntry> parse(String body) {
    final raw = jsonDecode(body);
    final list = raw is Map ? raw['muezzins'] : raw;
    if (list is! List) return const [];
    return [
      for (final e in list)
        if (e is Map<String, dynamic>) ?parseEntry(e),
    ];
  }

  Future<File> _cache() async => File('${(await getApplicationDocumentsDirectory()).path}/muezzin_catalog.json');

  /// يعرض النسخة المحفوظة فورًا ثم يحدّثها من الشبكة؛ بدون إنترنت تبقى المحفوظة.
  Future<void> load() async {
    if (!remoteEnabled) {
      remote = const [];
      loaded = true;
      failed = false;
      return;
    }
    try {
      final f = await _cache();
      if (await f.exists()) remote = parse(await f.readAsString());
    } catch (_) {}
    loaded = true;
    try {
      final res = await http.get(Uri.parse(kMuezzinCatalogUrl)).timeout(const Duration(seconds: 8));
      if (res.statusCode == 200) {
        final body = utf8.decode(res.bodyBytes);
        final list = parse(body);
        remote = list;
        failed = false;
        await (await _cache()).writeAsString(body);
      } else {
        failed = remote.isEmpty;
      }
    } catch (_) {
      failed = remote.isEmpty;
    }
  }
}
