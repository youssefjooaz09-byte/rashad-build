import 'dart:convert';

import 'package:http/http.dart' as http;

/// كلمة واحدة في العرض «كلمة بكلمة»: النصّ العثماني، معناها بالإنجليزي، ونطقها.
class WordInfo {
  const WordInfo(this.text, this.meaning, this.translit, this.position);

  final String text;
  final String meaning;
  final String translit;
  final int position;
}

/// الترجمة الإنجليزية وكلمة بكلمة — وقت التشغيل فقط.
///
/// مفيش أي محتوى محزوم في التطبيق: الترجمة من api.alquran.cloud (Saheeh
/// International)، والكلمة بكلمة من Quran.com API v4، والاتنين بيتخزّنوا في
/// الذاكرة للجلسة بس (شروط المزوّدين تمنع التخزين الطويل وإعادة التوزيع).
class AyahExtras {
  AyahExtras._();

  static const String creditEnglish =
      'Saheeh International translation (via api.alquran.cloud)';
  static const String creditWords = 'Word by word: Quran.com API v4';

  static final Map<int, List<String>> _english = <int, List<String>>{};
  static final Map<String, List<WordInfo>> _words = <String, List<WordInfo>>{};

  /// ترجمة السورة كاملة (مرة واحدة للجلسة)، أو null لو الشبكة فشلت.
  static Future<List<String>?> englishSurah(int surah) async {
    final cached = _english[surah];
    if (cached != null) return cached;
    try {
      final r = await http
          .get(Uri.parse('https://api.alquran.cloud/v1/surah/$surah/en.sahih'))
          .timeout(const Duration(seconds: 15));
      if (r.statusCode != 200) return null;
      final j = jsonDecode(utf8.decode(r.bodyBytes)) as Map<String, dynamic>;
      final data = j['data'];
      if (data is! Map) return null;
      final ayahs = data['ayahs'];
      if (ayahs is! List) return null;
      final out = <String>[
        for (final a in ayahs)
          if (a is Map && a['text'] is String) (a['text'] as String).trim(),
      ];
      if (out.isEmpty) return null;
      _english[surah] = out;
      return out;
    } catch (_) {
      return null;
    }
  }

  /// كلمات آية واحدة، أو null لو الشبكة فشلت.
  static Future<List<WordInfo>?> words(int surah, int ayah) async {
    final key = '$surah:$ayah';
    final cached = _words[key];
    if (cached != null) return cached;
    try {
      final r = await http.get(Uri.parse(
          'https://api.quran.com/api/v4/verses/by_key/$key?words=true&word_fields=text_uthmani&language=en'))
          .timeout(const Duration(seconds: 15));
      if (r.statusCode != 200) return null;
      final j = jsonDecode(utf8.decode(r.bodyBytes)) as Map<String, dynamic>;
      final verse = j['verse'];
      if (verse is! Map) return null;
      final words = verse['words'];
      if (words is! List) return null;
      final out = <WordInfo>[];
      for (final w in words) {
        if (w is! Map) continue;
        if (w['char_type_name'] != 'word') continue;
        final tr = w['translation'];
        out.add(WordInfo(
          (w['text_uthmani'] as String?) ?? '',
          tr is Map ? ((tr['text'] as String?) ?? '') : '',
          (w['transliteration'] is Map
              ? ((w['transliteration']['text'] as String?) ?? '')
              : ''),
          (w['position'] as num?)?.toInt() ?? out.length + 1,
        ));
      }
      if (out.isEmpty) return null;
      _words[key] = out;
      return out;
    } catch (_) {
      return null;
    }
  }
}
