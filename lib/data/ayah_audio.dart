import 'dart:async';
import 'dart:io';

import 'package:http/http.dart' as http;
import 'package:path_provider/path_provider.dart';

/// صوت الآية الواحدة من everyayah.com، لتشغيل آية-بآية بتزامن مضمون.
///
/// المقصود هنا الشيوخ اللي عندهم ملف لكل آية على everyayah (٩ من شيوخنا).
/// الباقي إما توقيتات mp3quran (في ayah_timing.dart) أو بلا تزامن.
class AyahAudio {
  AyahAudio._();

  /// مجلد everyayah لكل شيخ عنده ملفات آية-بآية.
  static const folders = <String, String>{
    // الأربعة اللي بيشغّل بيهم موقع رشاد آية بآية (js/p7.js: VR)،
    // وكل رابط منهم اتفحص فعليًا ورجّع 200.
    'yasser-dosari': 'Yasser_Ad-Dussary_128kbps',
    'mahmoud-husary': 'Husary_128kbps',
    'abdulbasit-abdulsamad': 'Abdul_Basit_Murattal_192kbps',
    'mishary-alafasy': 'Alafasy_128kbps',
    'maher-muaiqly': 'MaherAlMuaiqly128kbps',
    'mahmoud-banna': 'Mahmoud_Ali_Al_Banna_32kbps',
    'mustafa-ismail': 'Mustafa_Ismail_48kbps',
    'muhammad-tablawi-mujawwad': 'Mohammad_al_Tablaway_128kbps',
    'muhammad-minshawi-mujawwad': 'Minshawy_Mujawwad_192kbps',
    'm-muhammad-jibreel-r1': 'Muhammad_Jibreel_128kbps',
    'm-muhammad-ayyub-r2': 'Muhammad_Ayyoub_128kbps',
    'm-ibrahim-dosari-r1': 'warsh/warsh_ibrahim_aldosary_128kbps',
    'm-abdulbasit-abdulsamad-r2': 'warsh/warsh_Abdul_Basit_128kbps',
  };

  static bool hasAyahAudio(String reciterKey) => folders.containsKey(reciterKey);

  /// سور ناقصة على everyayah عند بعض الشيوخ. متأكدين منها بطلب فعلي رجّع 404
  /// (مش تخمين)، عشان ما نفتحش سورة كلها 404 ونقفل على المستخدم.
  static const _gaps = <String, Set<int>>{
    'mustafa-ismail': {3, 4, 6, 9, 12, 18, 36},
  };

  /// هل السورة دي مش موجودة آية-بآية عند الشيخ ده؟
  static bool missingSurah(String reciterKey, int surah) =>
      _gaps[reciterKey]?.contains(surah) ?? false;

  static const _base = 'https://everyayah.com/data';

  /// اسم ملف everyayah: ٣ أرقام للسورة + ٣ أرقام للآية (SSSAAA)،
  /// مثال: البقرة ٢٥٥ ← 002255.mp3. مش رقم متسلسل في المصحف كله.
  static String fileName({required int surah, required int ayah}) {
    if (surah < 1 || surah > 114) throw ArgumentError('surah out of range: $surah');
    if (ayah < 1 || ayah > 286) throw ArgumentError('ayah out of range: $ayah');
    final s = surah.toString().padLeft(3, '0');
    final a = ayah.toString().padLeft(3, '0');
    return '$s$a.mp3';
  }

  /// رابط ملف الآية، أو null لو الشيخ مالوش ملفات آية-بآية.
  static String? url({required String reciterKey, required int surah, required int ayah}) {
    final folder = folders[reciterKey];
    if (folder == null) return null;
    return '$_base/$folder/${fileName(surah: surah, ayah: ayah)}';
  }
}

/// تنزيل تدريجي لملفات الآيات مع تخزين على الجهاز وسقف حجم.
///
/// التحميل ملف-ملف (٢ في نفس الوقت كحد أقصى) عشان ما نغرقش الشبكة ولا الجهاز.
class AyahAudioCache {
  AyahAudioCache._();
  static final AyahAudioCache i = AyahAudioCache._();

  static const maxBytes = 350 * 1024 * 1024; // سقف التخزين
  static const _parallel = 2;

  Directory? _dir;
  bool _cancelled = false;

  bool get cancelled => _cancelled;
  void cancel() => _cancelled = true;
  void reset() => _cancelled = false;

  Future<Directory> dir() async {
    final d = _dir;
    if (d != null) return d;
    final docs = await getApplicationDocumentsDirectory();
    final out = Directory('${docs.path}/ayah_audio');
    if (!await out.exists()) await out.create(recursive: true);
    _dir = out;
    return out;
  }

  Future<File> _file(String reciterKey, int surah, int ayah) async {
    final d = await dir();
    return File('${d.path}/${reciterKey}_${AyahAudio.fileName(surah: surah, ayah: ayah)}');
  }

  /// ملف الآية إن كان محفوظًا، وإلا null.
  Future<File?> cached({required String reciterKey, required int surah, required int ayah}) async {
    final f = await _file(reciterKey, surah, ayah);
    return await f.exists() && await f.length() > 0 ? f : null;
  }

  /// ينزّل آية واحدة ويحفظها. يعيد الملف أو null لو فشل/اتلغى.
  Future<File?> fetch({required String reciterKey, required int surah, required int ayah}) async {
    final existing = await cached(reciterKey: reciterKey, surah: surah, ayah: ayah);
    if (existing != null) return existing;
    final u = AyahAudio.url(reciterKey: reciterKey, surah: surah, ayah: ayah);
    if (u == null) return null;
    try {
      final res = await http.get(Uri.parse(u)).timeout(const Duration(seconds: 20));
      if (res.statusCode != 200 || res.bodyBytes.isEmpty) return null;
      final f = await _file(reciterKey, surah, ayah);
      await f.writeAsBytes(res.bodyBytes, flush: true);
      return f;
    } catch (_) {
      return null;
    }
  }

  /// تنزيل سورة كاملة تدريجيًا. [onProgress] بيتنادى بعد كل آية.
  /// يعيد عدد الملفات الجاهزة.
  Future<int> downloadSurah({
    required String reciterKey,
    required int surah,
    required int ayahCount,
    void Function(int done, int total)? onProgress,
  }) async {
    reset();
    if (!AyahAudio.hasAyahAudio(reciterKey)) return 0;
    var done = 0;
    final total = ayahCount;
    var index = 0;
    Future<void> worker() async {
      while (!_cancelled && index < total) {
        final a = index++ + 1;
        final f = await fetch(reciterKey: reciterKey, surah: surah, ayah: a);
        if (f != null) done++;
        onProgress?.call(done, total);
      }
    }

    await Future.wait(List.generate(_parallel, (_) => worker()));
    return done;
  }

  /// يحذف الأقدم لحد ما الحجم يرجع تحت السقف.
  Future<void> trim({int limitBytes = maxBytes}) async {
    final d = await dir();
    final files = await d.list().where((e) => e is File && e.path.endsWith('.mp3')).cast<File>().toList();
    var total = 0;
    final withTime = <({File f, DateTime t, int size})>[];
    for (final f in files) {
      final st = await f.stat();
      total += st.size;
      withTime.add((f: f, t: st.modified, size: st.size));
    }
    if (total <= limitBytes) return;
    withTime.sort((a, b) => a.t.compareTo(b.t));
    for (final e in withTime) {
      if (total <= limitBytes) break;
      try {
        await e.f.delete();
        total -= e.size;
      } catch (_) {}
    }
  }
}
