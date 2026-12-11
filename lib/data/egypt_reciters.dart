import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart' show rootBundle;
import 'package:http/http.dart' as http;

/// مقتطفات للقراء المصريين: تسجيلات مجودة لشيوخ مصر تُبثّ من archive.org.
///
/// الكتالوج ملف أصول صغير (assets/data/egypt_reciters.json) فيه عنوان كل مقطع
/// كما نشره المصدر بالحرف، من غير أي صياغة من التطبيق.
///
/// التوسّع: التطبيق يقرا النسخة المضمّنة فورًا (بتشتغل أوفلاين)، وبعدها بيحاول
/// يجيب نسخة أحدث من الموقع ([kEgyptRecitersUrl]). إضافة شيخ جديد = تعديل ملف
/// JSON على الموقع بس، من غير إعادة بناء التطبيق.
const String kEgyptRecitersUrl =
    'https://youssefjooaz09-byte.github.io/amal-liakhirtak/data/egypt_reciters.json';

/// نسخة الموقع بتتدمج مع المضمّنة: الشيوخ اللي على الموقع بياخدوا مكان
/// نظائرهم المضمّنة، والباقي المضمّن بيفضل زي ما هو.
List<EgyptReciter> mergeReciters(List<EgyptReciter> base, List<EgyptReciter> fresh) {
  final byName = <String, EgyptReciter>{for (final r in fresh) r.name: r};
  final out = <EgyptReciter>[];
  final seen = <String>{};
  for (final r in base) {
    out.add(byName[r.name] ?? r);
    seen.add(r.name);
  }
  for (final r in fresh) {
    if (seen.add(r.name)) out.add(r);
  }
  return out;
}

class EgyptTrack {
  EgyptTrack({
    required this.title,
    required this.url,
    required this.bytes,
    this.source = '',
    this.partial = false,
    this.group = '',
    this.sn = 0,
  }) {
    _parse();
  }

  /// الوصف كما نشره المصدر (اسم الملف/العنوان).
  final String title;
  final String url;
  final int bytes;

  /// عنوان المجموعة المنشورة في المصدر.
  final String source;

  /// المصدر نفسه بيقول إن التسجيل ناقص/جزء من السور.
  final bool partial;

  /// الرواية أو الجلسة كما سمّاها المصدر (ورش عن نافع، الإذاعة المصرية...).
  final String group;

  /// رقم السورة الصريح من الكتالوج (١..١١٤)، وصفر لو المصدر ما حددهوش.
  ///
  /// المصدر بيسمّي السورة بأشكال مختلفة (رقم في آخر الاسم، `057L`،
  /// `سورة 057`، رقم مسار الملف...)؛ الرقم هنا اتحدد مرة واحدة وقت بناء
  /// الكتالوج، فالعرض ما بيخمّنش تاني وقت التشغيل.
  final int sn;

  /// العنوان المعروض: «سورة إبراهيم — الآيات ٢٣–٣٩» أو اسم واضح من المصدر.
  late String displayTitle;

  /// سطر التفاصيل الصغير تحت المقطع (تاريخ، وصف، ملاحظة المصدر).
  late String details;

  /// رقم السورة (١..١١٤) لو المصدر سمّاها، وإلا صفر.
  late int surahNo;

  /// أول آية في المقطع لو المصدر ذكرها.
  late int ayahFrom;

  /// الرقم التسلسلي في أول اسم الملف.
  late int serial;

  String get sizeLabel => bytes <= 0 ? '' : '${(bytes / 1048576).toStringAsFixed(1)} م.ب';

  /// الحجم برقمين عشريين، لما رقم واحد مش بيفرّق سطرين متطابقين.
  String get sizeDetailExact {
    if (bytes <= 0) return '';
    final mb = bytes / 1048576;
    if (mb < 1) return sizeDetail;
    final cents = (mb * 100).round();
    final whole = cents ~/ 100;
    final frac = cents % 100;
    final f = frac.toString().padLeft(2, '0');
    return '${arNum(whole)}٫${arNum(int.parse(f))}\u00A0م.ب';
  }

  /// الحجم بأرقام عربية للعرض في سطر التفاصيل.
  String get sizeDetail {
    if (bytes <= 0) return '';
    final mb = bytes / 1048576;
    if (mb < 1) return '${arNum((bytes / 1024).round())}\u00A0ك.ب';
    var whole = mb.floor();
    var frac = ((mb - whole) * 10).round();
    if (frac >= 10) {
      whole += 1;
      frac = 0;
    }
    return frac == 0
        ? '${arNum(whole)}\u00A0م.ب'
        : '${arNum(whole)}٫${arNum(frac)}\u00A0م.ب';
  }

  /// أسماء السور بترتيب المصحف، للعرض وللترتيب.
  static const List<String> surahList = <String>['الفاتحة', 'البقرة', 'آل عمران', 'النساء', 'المائدة', 'الأنعام', 'الأعراف', 'الأنفال', 'التوبة', 'يونس', 'هود', 'يوسف', 'الرعد', 'إبراهيم', 'الحجر', 'النحل', 'الإسراء', 'الكهف', 'مريم', 'طه', 'الأنبياء', 'الحج', 'المؤمنون', 'النور', 'الفرقان', 'الشعراء', 'النمل', 'القصص', 'العنكبوت', 'الروم', 'لقمان', 'السجدة', 'الأحزاب', 'سبإ', 'فاطر', 'يس', 'الصافات', 'ص', 'الزمر', 'غافر', 'فصلت', 'الشورى', 'الزخرف', 'الدخان', 'الجاثية', 'الأحقاف', 'محمد', 'الفتح', 'الحجرات', 'ق', 'الذاريات', 'الطور', 'النجم', 'القمر', 'الرحمن', 'الواقعة', 'الحديد', 'المجادلة', 'الحشر', 'الممتحنة', 'الصف', 'الجمعة', 'المنافقون', 'التغابن', 'الطلاق', 'التحريم', 'الملك', 'القلم', 'الحاقة', 'المعارج', 'نوح', 'الجن', 'المزمل', 'المدثر', 'القيامة', 'الإنسان', 'المرسلات', 'النبإ', 'النازعات', 'عبس', 'التكوير', 'الانفطار', 'المطففين', 'الانشقاق', 'البروج', 'الطارق', 'الأعلى', 'الغاشية', 'الفجر', 'البلد', 'الشمس', 'الليل', 'الضحى', 'الشرح', 'التين', 'العلق', 'القدر', 'البينة', 'الزلزلة', 'العاديات', 'القارعة', 'التكاثر', 'العصر', 'الهمزة', 'الفيل', 'قريش', 'الماعون', 'الكوثر', 'الكافرون', 'النصر', 'المسد', 'الإخلاص', 'الفلق', 'الناس'];

  static const _months = <String>[
    'يناير', 'فبراير', 'مارس', 'أبريل', 'مايو', 'يونيو',
    'يوليو', 'أغسطس', 'سبتمبر', 'أكتوبر', 'نوفمبر', 'ديسمبر',
  ];

  static String arNum(int n) {
    const western = '0123456789';
    const eastern = '٠١٢٣٤٥٦٧٨٩';
    final b = StringBuffer();
    for (final ch in n.toString().split('')) {
      final i = western.indexOf(ch);
      b.write(i < 0 ? ch : eastern[i]);
    }
    return b.toString();
  }

  static final List<String> _surahKeys = [for (final n in surahList) _norm(n)];

  static String _norm(String t) {
    var s = t.replaceAll(RegExp(r'[\u0610-\u061A\u064B-\u065F\u0670\u0671\u06D6-\u06ED\u0640]'), '');
    s = s
        .replaceAll('أ', 'ا')
        .replaceAll('إ', 'ا')
        .replaceAll('آ', 'ا')
        .replaceAll('ٱ', 'ا')
        .replaceAll('ى', 'ي')
        .replaceAll('ة', 'ه');
    return s;
  }

  /// القسم ده تلاوات قرآن بس: أي أذان أو إقامة أو دعاء أو ذكر أو خطبة يخرج.
  static const _bannedWords = <String>[
    'أذان', 'اذان', 'إقامة', 'اقامة', 'دعاء', 'أدعية', 'ادعية', 'خطبة',
    'تكبير', 'تلبية', 'ابتهال', 'أذكار', 'اذكار',
  ];

  static const _bannedTokens = <String>{'ذكر', 'الذكر', 'خطب'};

  /// هل ده مقطع تلاوة (مش أذان/دعاء/ذكر/خطبة)؟
  bool get isRecitation => isAllowedTitle(title);

  /// هل العنوان مسموح (مش أذان/دعاء/ذكر/خطبة)؟
  static bool isAllowedTitle(String raw) {
    for (final w in _bannedWords) {
      if (raw.contains(w)) return false;
    }
    for (final tok in raw.split(_reWordSplit)) {
      if (_bannedTokens.contains(tok)) return false;
    }
    return true;
  }

  static final _reWordSplit = RegExp(r'[^\u0621-\u064A0-9A-Za-z]+');

  // كل التعبيرات النمطية ثابتة: بنائها لكل مقطع (١٦ ألف مرة) كان بيخلي
  // فك الكتالوج ياخد ٣ ثواني.
  static final _reUrl = RegExp(r'https?://\S+|www\.\S+');
  static final _reExt = RegExp(r'\.(mp3|ogg|m4a|wav|flac)\b', caseSensitive: false);
  static final _reUnknown = RegExp(r'\bunknown\b', caseSensitive: false);
  static final _reHash = RegExp(r'\b[0-9A-F]{8,}\b');
  static final _reSep = RegExp(r'[_|]+');
  static final _reSpaces = RegExp(r'\s{2,}');
  static final _reSerial = RegExp(r'^\s*(\d{1,4})\s*[-–—.:]?\s+');
  static final _reSerial2 = RegExp(r'^\s*(\d{1,4})\s*[-–—.:]\s*');
  static final _reSerialEnd = RegExp(r'\s*[-–—]\s*(\d{1,4})\s*$');
  static final _reDate = RegExp(r'بتاريخ\s*(\d{1,2})\s+(\d{1,2})\s+(\d{4})');
  static final _reDateTail = RegExp(r'^\s*[مه]\s*(هـ)?');
  /// رقم لوحده بين مسافتين/علامات. الحروف العربية والأجنبية مش جزء من الرقم،
  /// و«mp3» مش رقم آية.
  static final _reNums =
      RegExp(r'(?<![0-9A-Za-z\u0621-\u064A])\d{1,3}(?![0-9A-Za-z\u0621-\u064A])');
  static final _reMp3 = RegExp(r'\bmp3\b', caseSensitive: false);
  static final _reFlac = RegExp(r'flac|فلاك', caseSensitive: false);
  static final _reRaqam = RegExp(r'رقم\s*(\d{3,6})');
  static final _reRaqamRest = RegExp(r'رقم\s*\d{3,6}');
  static final _reNumAny = RegExp(r'(?<![\d.])\d{1,6}(?![\d.])');
  static final _reLLetter = RegExp(r'\b(\d{1,3})\s*L\b', caseSensitive: false);
  static final _reSurahWord = RegExp(r'سورة');
  static final _reBitrate = RegExp(r'(\d+\s*)?ك\s*ب(?=$|\s)');
  /// «١١٤ سورة» = عدد سور المصحف، مش رقم آية.
  static final _reSurahCount = RegExp(r'\d{1,3}\s*سورة');
  /// كلمات السطر الصغير المسموح بها: الروايات، النوع، الأماكن، أسماء السور.
  /// أسماء السور ككلمات. «محمد» مستثنى: هو اسم سورة ٤٧ بس هو كمان اسم الشيخ،
  /// فوجوده في العنوان مش دليل إن التلاوة سورة محمد.
  static final Set<String> _surahWords = <String>{
    for (final n in surahList) ...n.split(' ').map(_normWord),
  }..remove('محمد');

  static final Set<String> _detailKeep = <String>{
    ..._surahWords,
    // روايات وقراء
    'حفص', 'شعبه', 'ورش', 'قالون', 'نافع', 'عاصم', 'الدوري', 'البزي', 'قنبل',
    'حمزه', 'الكسايي', 'خلف', 'ذكوان', 'ابو', 'عمرو', 'يعقوب', 'الحسن',
    // نوع التلاوة
    'مجود', 'مرتل', 'معلم', 'ترديد', 'اطفال', 'اذاعه',
    // أماكن
    'اقصي', 'ليبيا', 'الاموي', 'الحرم', 'مكه', 'المدينه', 'الازهر', 'دمشق',
    'سوريا', 'مصر', 'بغداد', 'العراق', 'الكويت', 'قطر', 'الامارات', 'المغرب',
    'تونس', 'الجزائر', 'السودان', 'الشام', 'فلسطين', 'القدس', 'غزه', 'الرياض',
    'جده', 'لبنان', 'بيروت', 'الاردن', 'عمان', 'صنعاء', 'عدن',
    // علامات النسخة اللي بتفرّق تلاوتين لنفس السورة
    'نسخه', 'صدي', 'بدون', 'مع', 'فلاك', 'ترجمه', 'اورديه', 'ارديه', 'اوردو',
    'اردو', 'مسجد', 'بنيه', 'لالا', 'مصطفي',
    // بيقول إن التسجيل فيه أكتر من سورة
    'اول', 'اخر',
  };

  /// شكل العرض للكلمات المسموح بها (المفتاح بعد التوحيد).
  static const Map<String, String> _detailForms = <String, String>{
    'مرتل': 'مرتل',
    'مجود': 'مجود',
    'معلم': 'معلم',
    'ترديد': 'ترديد',
    'اطفال': 'الأطفال',
    'اذاعه': 'إذاعة',
    'حفص': 'حفص',
    'شعبه': 'شعبة',
    'عاصم': 'عاصم',
    'ورش': 'ورش',
    'قالون': 'قالون',
    'نافع': 'نافع',
    'الدوري': 'الدوري',
    'البزي': 'البزي',
    'قنبل': 'قنبل',
    'نسخه': 'نسخة',
    'صدي': 'صدى',
    'بدون': 'بدون',
    'مع': 'مع',
    'فلاك': 'فلاك',
    'ترجمه': 'ترجمة',
    'اورديه': 'أوردية',
    'ارديه': 'أوردية',
    'اوردو': 'أوردية',
    'اردو': 'أوردية',
    'مسجد': 'مسجد',
    'بنيه': 'البنية',
    'لالا': 'لالا',
    'مصطفي': 'مصطفى',
  };

  /// نمط اسم السورة اللي بيقبل اختلاف الهمزة والتاء المربوطة والياء،
  /// لأن العنوان ممكن يكتب «الاسراء» بدل «الإسراء».
  static final List<RegExp> _surahTol = [
    for (final n in surahList) _tolerant(n),
  ];

  static RegExp _surahTolerant(int no) => _surahTol[no - 1];

  static RegExp _tolerant(String name) {
    final b = StringBuffer('(سورة\\s*)?');
    for (final ch in name.split('')) {
      switch (ch) {
        case 'أ':
        case 'إ':
        case 'آ':
        case 'ٱ':
        case 'ا':
          b.write('[اأإآٱ]');
        case 'ة':
          b.write('[ةه]');
        case 'ى':
          b.write('[ىي]');
        case ' ':
          b.write(r'\s+');
        default:
          b.write(RegExp.escape(ch));
      }
    }
    return RegExp(b.toString());
  }

  /// توحيد الكلمة للمقارنة: من غير تشكيل، ومن غير «ال» وواو العطف.
  static String _normWord(String w) {
    var s = w.replaceAll(_reDiacritics, '');
    s = s.replaceAll(RegExp(r'^[وف]'), '');
    s = s.replaceAll(RegExp(r'^ال'), '');
    s = s
        .replaceAll('أ', 'ا')
        .replaceAll('إ', 'ا')
        .replaceAll('آ', 'ا')
        .replaceAll('ٱ', 'ا')
        .replaceAll('ى', 'ي')
        .replaceAll('ة', 'ه');
    return s;
  }

  static final _reDiacritics =
      RegExp(r'[\u0610-\u061A\u064B-\u065F\u0670\u0671\u06D6-\u06ED\u0640]');

  static final _reAyahNoise = RegExp(
    r'(قسم\s+لآيات|لآيات|الآيات|الايات|الآيه|الآية|الايه|الاية|آية|ايه|آيه|اية)',
  );

  /// عدد آيات كل سورة: بيتحقق بيه نطاق الآيات اللي في العنوان.
  static const List<int> _ayahCount = <int>[
    7, 286, 200, 176, 120, 165, 206, 75, 129, 109, 123, 111, 43, 52, 99, 128,
    111, 110, 98, 135, 112, 78, 118, 64, 77, 227, 93, 88, 69, 60, 34, 30, 73,
    54, 45, 83, 182, 88, 75, 85, 54, 53, 89, 59, 37, 35, 38, 29, 18, 45, 60,
    49, 62, 55, 78, 96, 29, 22, 24, 13, 14, 11, 11, 18, 12, 12, 30, 52, 52,
    44, 28, 28, 20, 56, 40, 31, 50, 40, 46, 42, 29, 19, 36, 25, 22, 17, 19,
    26, 30, 20, 15, 21, 11, 8, 8, 19, 5, 8, 8, 11, 11, 8, 3, 9, 5, 4, 7, 3,
    6, 3, 5, 4, 5, 6,
  ];
  static final _reAfterUnit = RegExp(r'^\s*(دقيق|ساع|عام|سنه|سنة)');
  static final _reBeforeUnit = RegExp(r'(دقيق|ساع|عام)\S*\s*$');
  static final _reArabic = RegExp(r'[\u0621-\u064A]');
  static final _reTrimL = RegExp(r'^[\s\-–—.,:]+');
  static final _reTrimR = RegExp(r'[\s\-–—.,:]+$');
  /// تعبير واحد فيه كل أسماء السور (الأطول الأول) بدل ١١٤ بحث لكل مقطع.
  static final RegExp _reSurahAny = RegExp(
    '(?:${([...surahList]..sort((a, b) => b.length.compareTo(a.length))).map((n) => _norm(n).split(' ').map(RegExp.escape).join(r'\s+')).join('|')})',
  );

  static final List<RegExp> _surahRes = [
    for (final n in surahList)
      RegExp('(سورة\\s*)?${n.split(' ').map(RegExp.escape).join(r'\s+')}'),
  ];

  void _parse() {
    var s = title;
    if (s.contains('/')) s = s.split('/').last;
    s = s.replaceAll(_reUrl, ' ');
    s = s.replaceAll(_reExt, ' ');
    s = s.replaceAll(_reUnknown, ' ');
    s = s.replaceAll(_reHash, ' ');
    s = s.replaceAll(_reSep, ' ');
    s = s.replaceAll(_reSpaces, ' ').trim();

    // ١) الرقم التسلسلي: من أول الاسم أو من آخره، وبيتشال من العنوان.
    serial = 0;
    final sm = _reSerial.firstMatch(s) ?? _reSerial2.firstMatch(s);
    if (sm != null) {
      serial = int.parse(sm.group(1)!);
      s = s.substring(sm.end).trim();
    } else {
      final st = _reSerialEnd.firstMatch(s);
      if (st != null) {
        serial = int.parse(st.group(1)!);
        s = s.substring(0, st.start).trim();
      }
    }

    final det = <String>[];

    // ٢) التاريخ: «بتاريخ 19 9 1988م» -> «بتاريخ ١٩ سبتمبر ١٩٨٨».
    final dm = _reDate.firstMatch(s);
    if (dm != null) {
      final day = int.parse(dm.group(1)!);
      final mon = int.parse(dm.group(2)!);
      final year = int.parse(dm.group(3)!);
      if (mon >= 1 && mon <= 12) {
        det.add('بتاريخ ${arNum(day)} ${_months[mon - 1]} ${arNum(year)}');
      }
      s = s.replaceRange(dm.start, dm.end, ' ');
      s = s.replaceFirst(_reDateTail, ' ').trim();
    }

    // ٣) السورة: الرقم الصريح من الكتالوج لو موجود، وإلا أطول اسم سورة.
    surahNo = 0;
    var ayahHint = 0;
    if (sn >= 1 && sn <= 114) {
      surahNo = sn;
      // «رقم 020001» = سورة ٠٠٢ + الآية ٠٠١ (المصحف المعلم مقسّم لآيات).
      final rq = _reRaqam.firstMatch(s);
      if (rq != null) {
        final v = rq.group(1)!;
        if (v.length == 6 && int.parse(v.substring(0, 3)) == sn) {
          final a = int.parse(v.substring(3));
          if (a >= 1 && a <= _ayahCount[surahNo - 1]) ayahHint = a;
        }
        s = s.replaceFirst(_reRaqamRest, ' ').trim();
      }
      s = _stripSurahMarks(s, surahNo);
    } else {
      final norm = _norm(s);
      final hit = _reSurahAny.firstMatch(norm);
      if (hit != null) {
        // أطول اسم سورة موجود (المطابقة الأولى ممكن تكون الأقصر).
        var bestLen = 0;
        for (var i = 0; i < _surahKeys.length; i++) {
          final key = _surahKeys[i];
          if (key.length >= 3 && key.length > bestLen && norm.contains(key)) {
            bestLen = key.length;
            surahNo = i + 1;
          }
        }
      }
      if (surahNo > 0) {
        s = s.replaceFirst(_surahRes[surahNo - 1], ' ').trim();
      }
    }

    // ٤) نطاق الآيات: أول رقمين بعد اسم السورة، بحدود عدد آيات السورة.
    s = s.replaceAll(_reSurahCount, ' ').replaceAll(_reBitrate, ' ');
    ayahFrom = 0;
    var ayahTo = 0;
    final maxAyah = surahNo > 0 ? _ayahCount[surahNo - 1] : 286;
    if (ayahHint > 0) {
      ayahFrom = ayahHint;
    } else {
      final nums = _reNums
          .allMatches(s)
          .where((m) {
            if (_reAfterUnit.hasMatch(s.substring(m.end))) return false;
            if (_reBeforeUnit.hasMatch(s.substring(0, m.start))) return false;
            return true;
          })
          .toList();
      if (nums.length >= 2) {
        final a = int.parse(nums[0].group(0)!);
        final b = int.parse(nums[1].group(0)!);
        if (a >= 1 && a <= maxAyah && b >= 1 && b <= maxAyah) {
          ayahFrom = a < b ? a : b;
          ayahTo = (a == b) ? 0 : (a < b ? b : a);
          s = s.replaceRange(nums[1].start, nums[1].end, ' ');
          s = s.replaceRange(nums[0].start, nums[0].end, ' ');
        }
      } else if (nums.length == 1) {
        final a = int.parse(nums[0].group(0)!);
        if (a >= 1 && a <= maxAyah) {
          ayahFrom = a;
          s = s.replaceRange(nums[0].start, nums[0].end, ' ');
        }
      }
    }

    // ٥) السطر الصغير.
    var text = s;
    text = text.replaceAll(_reMp3, ' ');
    if (sn > 0) {
      text = text.replaceAll(_reBitrate, ' ').replaceAll(_reNumAny, ' ');
    }
    final keep = <String>[];
    if (sn == 0) {
      // لسه مفيش رقم سورة صريح: بنسيب نص المصدر زي ما هو، لأنه هو اللي
      // بيفرّق المقاطع لما الاسم نفسه مبهم.
      final t = text
          .replaceAll(_reSpaces, ' ')
          .replaceAll(_reTrimL, '')
          .replaceAll(_reTrimR, '')
          .trim();
      if (t.isNotEmpty) keep.add(t);
    } else {
      // سطر نضيف: بس اللي بيفرّق التلاوة — الرواية، النوع، المكان، علامة
      // النسخة، وأي سورة تانية في نفس التسجيل. أسماء المنتديات والمواقع
      // وكلام التسويق واسم الشيخ بيتشالوا.
      final words = text.split(_reWordSplit).where((w) => w.isNotEmpty).toList();
      final ownName = _normWord(surahList[surahNo - 1]);
      final groupWords = <String>{
        for (final w in group.split(_reWordSplit)) _normWord(w),
      };
      final seen = <String>{};
      for (var i = 0; i < words.length; i++) {
        final w = words[i];
        final c = _normWord(w);
        if (c.isEmpty) continue;
        final next = i + 1 < words.length ? _normWord(words[i + 1]) : '';
        final okNext = next.isNotEmpty &&
            _detailKeep.contains(next) &&
            !groupWords.contains(next);
        final connector = c == 'من' ||
            c == 'عن' ||
            c == 'بدون' ||
            c == 'مع' ||
            c == 'نسخه' ||
            c == 'ترجمه' ||
            c == 'مسجد';
        if (connector) {
          // الكلمة دي بتتحفظ بس لو اللي بعدها كلمة مفيدة
          // («نسخة الإذاعة»، «بدون صدى»، «مسجد البنية»...).
          if (okNext) keep.add(_detailForms[c] ?? w);
          continue;
        }
        if (groupWords.contains(c) || !_detailKeep.contains(c)) continue;
        // «صدى» لوحدها مش معلومة: بتتحفظ بس في «بدون صدى» أو «مع صدى».
        if (c == 'صدي') {
          final prevKept = keep.isEmpty ? '' : _normWord(keep.last);
          if (prevKept != 'بدون' && prevKept != 'مع') continue;
        }
        // اسم السورة نفسها مش محتاج يتكرر في السطر.
        if (c == ownName) continue;
        if (_surahWords.contains(c)) {
          // اسم سورة تانية بيتحفظ بس لو في سياق قايمة: «والقمر والرحمن»،
          // «وأول البقرة». غير كده غالبًا كلمة عادية («الشرح» في وصف).
          final prev = keep.isEmpty ? '' : _normWord(keep.last);
          final list = w.startsWith('و') ||
              w.startsWith('ف') ||
              prev == 'اول' ||
              prev == 'اخر' ||
              prev == 'سوره' ||
              _surahWords.contains(prev) ||
              _surahWords.contains(next);
          if (!list) continue;
        }
        final form = _detailForms[c] ?? w;
        if (!seen.add(form)) continue;
        keep.add(form);
      }
      // «فلاك» غالبًا مكتوبة في اسم المجموعة في المصدر مش في اسم الملف.
      if (_reFlac.hasMatch(source) && !keep.contains('فلاك')) {
        keep.insert(0, 'فلاك');
      }
      // كلمة وصل فاضلة من غير كلمة وراها.
      const dangling = <String>{
        'من', 'عن', 'مع', 'بدون', 'نسخة', 'ترجمة', 'مسجد',
      };
      while (keep.isNotEmpty && dangling.contains(keep.last)) {
        keep.removeLast();
      }
      if (keep.length == 1 && dangling.contains(keep.first)) keep.clear();
    }
    var detText = <String>[
      if (keep.isNotEmpty) keep.join(' '),
      ...det,
      if (group.isNotEmpty) group,
    ]
        .map((d) => d.replaceAll(_reSpaces, ' ').trim())
        .where((d) => d.isNotEmpty)
        .where((d) => _reArabic.hasMatch(d))
        .join(' · ');
    if (detText.length > 70) {
      final cut = detText.substring(0, 70);
      final sp = cut.lastIndexOf(' ');
      detText = (sp > 40 ? cut.substring(0, sp) : cut).trim();
    }
    details = detText;

    // ٦) العنوان النهائي.
    // «من الآية ١» مش معلومة مفيدة: معناها السورة من أولها.
    if (ayahFrom == 1 && ayahTo == 0) ayahFrom = 0;
    if (surahNo > 0) {
      final name = surahList[surahNo - 1];
      if (ayahFrom > 0 && ayahTo > 0) {
        displayTitle = 'سورة $name —\u00A0الآيات\u00A0${arNum(ayahFrom)}\u2011${arNum(ayahTo)}';
      } else if (ayahFrom > 0) {
        displayTitle = 'سورة $name —\u00A0من الآية\u00A0${arNum(ayahFrom)}';
      } else {
        displayTitle = 'سورة $name';
      }
    } else if (serial > 0) {
      displayTitle = 'تسجيل ${arNum(serial)} — السورة مش مذكورة في المصدر';
    } else {
      displayTitle = 'تسجيل — السورة مش مذكورة في المصدر';
    }
  }

  /// بيشيل من العنوان أثر السورة اللي اتحددت من الكتالوج: اسم السورة،
  /// وكلمة «سورة»، والرقم اللي بيساوي رقمها، وصيغة `057L`.
  ///
  /// الرقم بيتشال بس لو مش بداية نطاق آيات: «002 البقرة 2 5» بيسيب «2 5».
  static String _stripSurahMarks(String s, int no) {
    // «١١٤ سورة» قبل ما كلمة «سورة» تتشال، وإلا الرقم بيفضل لوحده.
    var out = s.replaceAll(_reSurahCount, ' ');
    final tol = _surahTolerant(no);
    out = out.replaceFirst(tol, ' ');
    out = out.replaceAll(tol, ' ');
    out = out.replaceAll(_reSurahWord, ' ');
    out = out.replaceAllMapped(
      _reLLetter,
      (m) => int.parse(m.group(1)!) == no ? ' ' : m.group(0)!,
    );
    final maxAyah = _ayahCount[no - 1];
    final nums = _reNumAny.allMatches(out).toList();
    for (var i = 0; i < nums.length; i++) {
      final m = nums[i];
      final raw = m.group(0)!;
      if (int.parse(raw) != no) continue;
      final zeroed = raw.length > 1 && raw.startsWith('0');
      final nextIsAyah = i + 1 < nums.length &&
          (int.tryParse(nums[i + 1].group(0)!) ?? 999) <= maxAyah;
      if (zeroed || !nextIsAyah) {
        out = out.replaceRange(m.start, m.end, ' ');
      }
      break;
    }
    out = out.replaceAll(_reAyahNoise, ' ');
    return out.replaceAll(_reSpaces, ' ').trim();
  }
}

class EgyptReciter {
  const EgyptReciter({required this.name, required this.tracks, this.note = ''});

  final String name;
  final List<EgyptTrack> tracks;

  /// ملاحظة على كل تسجيلات الشيخ (مصدر/ترخيص).
  final String note;
}

class EgyptReciters extends ChangeNotifier {
  EgyptReciters._();
  static final EgyptReciters i = EgyptReciters._();

  List<EgyptReciter> list = const [];
  bool loaded = false;
  bool failed = false;

  int get totalTracks => list.fold(0, (a, r) => a + r.tracks.length);

  /// كل مقطع له رابط بيتحمّل. مفيش فلتر على العنوان: كل اللي كان في النسخة
  /// القديمة بيتنقل زي ما هو (بطلب صريح)، والفحص الفعلي للروابط هو اللي
  /// بيقول إيه اللي بيشتغل.
  static bool _keep(Map<String, dynamic> t) {
    final url = (t['url'] as String?) ?? '';
    final title = (t['title'] as String?) ?? '';
    // القسم «تلاوات قرآن بس»: الأذان والدعاء والابتهال والذكر مش تلاوات،
    // فبتتشال من الكتالوج بدل ما تتعرض كأنها سورة.
    return url.isNotEmpty && EgyptTrack.isAllowedTitle(title);
  }

  static List<EgyptReciter> parse(String body) {
    final d = jsonDecode(body) as Map<String, dynamic>;
    return [
      for (final r in (d['reciters'] as List))
        EgyptReciter(
          name: r['name'] as String,
          note: (r['note'] as String?) ?? '',
          tracks: [
            for (final t in (r['tracks'] as List))
              if (_keep(t))
                EgyptTrack(
                  title: t['title'] as String,
                  url: t['url'] as String,
                  bytes: (t['bytes'] as num?)?.toInt() ?? 0,
                  source: (t['src'] as String?) ?? '',
                  partial: (t['partial'] as num?)?.toInt() == 1,
                  group: (t['g'] as String?) ?? '',
                  sn: (t['sn'] as num?)?.toInt() ?? 0,
                ),
          ],
        ),
    ].where((r) => r.tracks.isNotEmpty).map((r) {
      // الحجم في السطر بس لما السطر مطابق لمقطع تاني في نفس السورة،
      // عشان يبقى فيه حاجة تفرّق الصفوف المتشابهة.
      final base = {for (final t in r.tracks) t: t.details};
      final same = <String, int>{};
      for (final t in r.tracks) {
        final k = '${t.surahNo}|${base[t]}';
        same[k] = (same[k] ?? 0) + 1;
      }
      for (final t in r.tracks) {
        if ((same['${t.surahNo}|${base[t]}'] ?? 0) < 2) continue;
        if (t.sizeDetail.isEmpty) continue;
        final b = base[t]!;
        t.details = b.isEmpty ? t.sizeDetail : '$b · ${t.sizeDetail}';
      }
      // لو الحجم لأقرب عشر لسه سايب سطرين متطابقين، زوّد رقم عشري تاني.
      final again = <String, int>{};
      for (final t in r.tracks) {
        final k = '${t.surahNo}|${t.details}';
        again[k] = (again[k] ?? 0) + 1;
      }
      for (final t in r.tracks) {
        if ((again['${t.surahNo}|${t.details}'] ?? 0) < 2) continue;
        if (t.sizeDetailExact.isEmpty) continue;
        final b = base[t]!;
        t.details = b.isEmpty ? t.sizeDetailExact : '$b · ${t.sizeDetailExact}';
      }
      // الترتيب: بالسورة الأول (كل نسخ السورة جنب بعض)، وبعدين بالسطر
      // التاني، وبعدين رقم الآية والرقم التسلسلي.
      final sorted = [...r.tracks]..sort((a, b) {
          final sa = a.surahNo == 0 ? 999 : a.surahNo;
          final sb = b.surahNo == 0 ? 999 : b.surahNo;
          if (sa != sb) return sa.compareTo(sb);
          final d = a.details.compareTo(b.details);
          if (d != 0) return d;
          final fa = a.ayahFrom == 0 ? 999 : a.ayahFrom;
          final fb = b.ayahFrom == 0 ? 999 : b.ayahFrom;
          if (fa != fb) return fa.compareTo(fb);
          return a.serial.compareTo(b.serial);
        });
      return EgyptReciter(name: r.name, note: r.note, tracks: sorted);
    }).toList();
  }

  /// النسخة المضمّنة أولًا (سريعة وبتشتغل أوفلاين)، وبعدها تحديث من الموقع.
  /// التحميل بيحصل مرة واحدة، وفك الـJSON بيتعمل في isolate منفصل عشان
  /// الواجهة ما تتقفلش (الكتالوج ٨ ميجا، وفكه على الخيط الرئيسي بيجمّد الشاشة).
  bool loading = false;
  Future<void>? _pending;

  Future<void> load() {
    if (loaded) return Future<void>.value();
    return _pending ??= _loadOnce();
  }

  Future<void> _loadOnce() async {
    loading = true;
    notifyListeners();
    try {
      final raw = await rootBundle.loadString('assets/data/egypt_reciters.json');
      list = await compute(parse, raw);
      // ملف الإضافات: شيوخ اتضافوا بعد ما الكتالوج الأساسي اتقفل حجمه،
      // بيتقرا لو موجود وبيتدمج مع الأساسي.
      try {
        final extra = await rootBundle.loadString('assets/data/egypt_reciters_extra.json');
        final more = await compute(parse, extra);
        if (more.isNotEmpty) list = mergeReciters(list, more);
      } catch (_) {
        // مفيش ملف إضافات: الأساسي شغال زي ما هو.
      }
      failed = false;
    } catch (_) {
      list = const [];
      failed = true;
    }
    loading = false;
    loaded = true;
    notifyListeners();
    unawaited(refresh());
  }

  /// يحاول يجيب نسخة أحدث من الموقع؛ لو فشلت يفضل على المضمّنة.
  Future<void> refresh() async {
    try {
      final res = await http.get(Uri.parse(kEgyptRecitersUrl)).timeout(const Duration(seconds: 12));
      if (res.statusCode != 200) return;
      // الفك برضه في isolate: التحديث بيحصل في الخلفية من غير أي تقطيع للواجهة.
      final fresh = await compute(parse, utf8.decode(res.bodyBytes));
      if (fresh.isEmpty) return;
      // الدمج مش الاستبدال: أي شيخ في النسخة المضمّنة ومش موجود على الموقع
      // بيفضل مكانه، وأي شيخ على الموقع بياخد مكان نظيره المضمّن.
      list = mergeReciters(list, fresh);
      failed = false;
      notifyListeners();
    } catch (_) {
      // فشل التحديث مالوش أي أثر: النسخة المضمّنة شغالة زي ما هي.
    }
  }
}
