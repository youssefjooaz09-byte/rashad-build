import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:http/http.dart' as http;
import 'package:path_provider/path_provider.dart';

/// توقيت آية واحدة داخل ملف السورة (بالميلي ثانية).
class AyahTiming {
  const AyahTiming(this.ayah, this.startMs, this.endMs);
  final int ayah;
  final int startMs;
  final int endMs;

  /// يحوّل رد mp3quran إلى قائمة توقيتات، ويستبعد البسملة (ayah = 0).
  static List<AyahTiming> parse(List<dynamic> raw) {
    final out = <AyahTiming>[];
    for (final e in raw) {
      if (e is! Map) continue;
      final n = e['ayah'];
      final s = e['start_time'];
      final t = e['end_time'];
      if (n is! int || s is! int || t is! int) continue;
      if (n <= 0 || t <= s) continue;
      out.add(AyahTiming(n, s, t));
    }
    out.sort((a, b) => a.startMs.compareTo(b.startMs));
    return out;
  }

  /// الآية الجارية عند موضع معيّن، أو null قبل أول توقيت.
  static AyahTiming? at(List<AyahTiming> list, Duration pos) {
    AyahTiming? found;
    for (final t in list) {
      if (t.startMs <= pos.inMilliseconds) {
        found = t;
      } else {
        break;
      }
    }
    return found;
  }
}

/// توقيتات mp3quran لكل سورة: تُجلب مرة وتُحفظ على الجهاز فيعمل التزامن أوفلاين.
class AyahTimingRepo {
  AyahTimingRepo._();
  static final AyahTimingRepo i = AyahTimingRepo._();

  /// معرّف «القراءة» في mp3quran لكل شيخ عنده توقيت (٣٣ من ٥٨).
  static const readIds = <String, int>{
    'yasser-dosari': 92,
    'abdullah-juhani': 62,
    'bandar-baleela': 217,
    'muhammad-minshawi': 112,
    'abdulbasit-abdulsamad': 53,
    'mahmoud-husary': 118,
    'mishary-alafasy': 123,
    'mahmoud-banna-mujawwad': 122,
    'mustafa-ismail-mujawwad': 288,
    'ahmad-naina': 9,
    'hani-rifai': 89,
    'salah-bukhatir': 46,
    'idris-abkar': 12,
    'nasser-qatami': 86,
    'abdulrahman-oosi': 225,
    'khalid-jalil': 20,
    'maher-muaiqly-mujawwad': 133,
    'mahmoud-husary-mujawwad': 119,
    'abdulbasit-abdulsamad-mujawwad': 51,
    'ahmad-humaid': 137,
    'm-muhammad-ayyub-r1': 109,
    'm-muhammad-shareef-r1': 198,
    'm-abdulrahman-sudais-r1': 54,
    'm-saud-shuraim-r1': 31,
    'm-abdulbari-thubaiti-r1': 49,
    'm-ali-hudhaifi-r1': 74,
    'm-abdullah-buaijan-r1': 58,
    'm-saad-ghamdi-r1': 30,
    'm-ahmad-ajmi-r1': 5,
    'm-abdullah-khayyat-r1': 61,
    'issa-sanankoua': 303,
    // مضافين من قائمة mp3quran نفسها: مطابقة تامة بين folder_url بتاع القارئ
    // وبين قراءة منشورة لها توقيت آية بآية (115 قراءة في القائمة).
    'ibrahim-akhdar': 1,
    'akram-alaqmi': 10,
    'muhammad-shah': 110,
    'zain-ahmad': 13,
    'jamaan-osaimi': 181,
    'wadee-yamani-r1': 219,
    'khalid-mohanna-r1': 159,
    'tawfeeq-sayegh-r1': 17,
    'ahmad-tarabulsi-r2': 201,
    'khalid-qahtani-r1': 21,
    'ahmad-amer-r1': 203,
    // ملاحظة: أي شيخ بقراءة غير حفص مش بيتحط هنا، لأن ترقيم الآيات عندهم
    // مختلف والتظليل هيقع على الآية الغلط (اتشال منهم الحصري بورش والقزابري).
    // الدوكالي / ياسين الجزائري / العيون الكوشي عندهم توقيتات منشورة، لكن ترقيم
    // الآيات عندهم مش ترقيم حفص اللي عندنا في النص (المائدة ١٢٢ بدل ١٢٠، والأنعام
    // ١٦٧ بدل ١٦٥...) فالتظليل هيبقى على الآية الغلط — عشان كده مش هنا، وبطاقتهم
    // بتعرض النص من غير تظليل.
  };

  static const _base = 'https://mp3quran.net/api/v3/ayat_timing';

  final _mem = <String, List<AyahTiming>>{};

  bool hasTiming(String reciterKey) => readIds.containsKey(reciterKey);

  String _key(int readId, int surah) => '${readId}_$surah';

  Future<File> _file(int readId, int surah) async {
    final docs = await getApplicationDocumentsDirectory();
    final d = Directory('${docs.path}/ayah_timing');
    if (!await d.exists()) await d.create(recursive: true);
    return File('${d.path}/${_key(readId, surah)}.json');
  }

  /// يعيد التوقيت من الذاكرة أو الملف أو الشبكة؛ null لو الشيخ بلا توقيت.
  Future<List<AyahTiming>?> load({required String reciterKey, required int surah}) async {
    final readId = readIds[reciterKey];
    if (readId == null) return null;
    final k = _key(readId, surah);
    final cached = _mem[k];
    if (cached != null) return cached;
    try {
      final f = await _file(readId, surah);
      if (await f.exists()) {
        final list = AyahTiming.parse(jsonDecode(await f.readAsString()) as List);
        if (list.isNotEmpty) {
          _mem[k] = list;
          return list;
        }
      }
      final res = await http.get(Uri.parse('$_base?surah=$surah&read=$readId')).timeout(const Duration(seconds: 12));
      if (res.statusCode != 200) return null;
      final list = AyahTiming.parse(jsonDecode(utf8.decode(res.bodyBytes)) as List);
      if (list.isEmpty) return null;
      _mem[k] = list;
      await f.writeAsString(jsonEncode([for (final t in list) {'ayah': t.ayah, 'start_time': t.startMs, 'end_time': t.endMs}]));
      return list;
    } catch (_) {
      return null;
    }
  }
}
