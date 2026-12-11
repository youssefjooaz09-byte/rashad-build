/// Comparing what the user recited with the ayah text.
///
/// The speech recogniser never returns the Uthmani script exactly: it drops the
/// diacritics, writes أ as ا, and adds punctuation. So both sides are normalised
/// to bare letters before the words are matched.
library;

const _diacritics = '\u064B\u064C\u064D\u064E\u064F\u0650\u0651\u0652\u0653\u0654\u0655\u0656\u0657\u0658\u0670\u06D6\u06D7\u06D8\u06D9\u06DA\u06DB\u06DC\u06DD\u06DE\u06DF\u06E0\u06E1\u06E2\u06E3\u06E4\u06E5\u06E6\u06E7\u06E8\u06E9\u06EA\u06EB\u06EC\u06ED';

String normalizeArabic(String input) {
  var s = input;
  for (final ch in _diacritics.split('')) {
    s = s.replaceAll(ch, '');
  }
  s = s
      .replaceAll('\u0640', '') // tatweel
      .replaceAll('\u0622', '\u0627') // آ
      .replaceAll('\u0623', '\u0627') // أ
      .replaceAll('\u0625', '\u0627') // إ
      .replaceAll('\u0649', '\u064A') // ى -> ي
      .replaceAll('\u0629', '\u0647') // ة -> ه
      .replaceAll('\u0624', '\u0648') // ؤ -> و
      .replaceAll('\u0626', '\u064A'); // ئ -> ي
  // punctuation and the ayah marker out of the way
  s = s.replaceAll(RegExp(r'[^\u0621-\u064A\s]'), ' ');
  return s.replaceAll(RegExp(r'\s+'), ' ').trim();
}

List<String> words(String input) {
  final n = normalizeArabic(input);
  if (n.isEmpty) return const [];
  return n.split(' ');
}

class RecitationScore {
  const RecitationScore({
    required this.ratio,
    required this.matched,
    required this.missing,
    required this.extra,
  });

  /// 0..1 share of the ayah's words that were heard, in order.
  final double ratio;
  final int matched;
  final List<String> missing;
  final List<String> extra;

  int get percent => (ratio * 100).round();

  String get verdict {
    if (ratio >= 0.95) return 'ما شاء الله — تسميع كامل تقريبًا';
    if (ratio >= 0.8) return 'كويس جدًا، باقي كلمات قليلة';
    if (ratio >= 0.5) return 'نصّ التسميع صح — راجع الباقي';
    return 'لسه محتاج مراجعة';
  }
}

/// Longest-common-subsequence over words: order matters, extra words are not
/// punished as harshly as missing ones.
RecitationScore scoreRecitation(String expected, String heard) {
  final a = words(expected);
  final b = words(heard);
  if (a.isEmpty) {
    return const RecitationScore(ratio: 0, matched: 0, missing: [], extra: []);
  }
  if (b.isEmpty) {
    return RecitationScore(ratio: 0, matched: 0, missing: a, extra: const []);
  }

  final table = List<List<int>>.generate(a.length + 1, (_) => List<int>.filled(b.length + 1, 0));
  for (var i = a.length - 1; i >= 0; i--) {
    for (var j = b.length - 1; j >= 0; j--) {
      table[i][j] = a[i] == b[j] ? table[i + 1][j + 1] + 1 : (table[i + 1][j] > table[i][j + 1] ? table[i + 1][j] : table[i][j + 1]);
    }
  }

  final matchedWords = <String>{};
  var i = 0;
  var j = 0;
  while (i < a.length && j < b.length) {
    if (a[i] == b[j]) {
      matchedWords.add('$i:${a[i]}');
      i++;
      j++;
    } else if (table[i + 1][j] >= table[i][j + 1]) {
      i++;
    } else {
      j++;
    }
  }

  final matchedIndexes = matchedWords.map((e) => int.parse(e.split(':').first)).toSet();
  final missing = <String>[
    for (var k = 0; k < a.length; k++)
      if (!matchedIndexes.contains(k)) a[k],
  ];
  final extraCount = b.length - matchedIndexes.length;

  return RecitationScore(
    ratio: matchedIndexes.length / a.length,
    matched: matchedIndexes.length,
    missing: missing,
    extra: extraCount > 0 ? List<String>.filled(extraCount, '') : const [],
  );
}
