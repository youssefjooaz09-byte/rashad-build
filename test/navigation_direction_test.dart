// حارس اتجاه الأسهم: في RTL الـchevron بيتعكس تلقائيًا (matchTextDirection)،
// فـ chevron_right بيترسم شِمال = قدّام، و chevron_left بيترسم يمين = رجوع.
// أي «التالي» بسهم رجوع بيبان للمستخدم كإنه بيرجّعه لورا.
//
// الاختبار بيقرا الكود نفسه عشان يمسك الحالة في أي شاشة جديدة كمان، مش بس
// الشاشات اللي اتظبطت النهارده.
//
// القاعدة: السهم بيتقاس باللي حواليه. لو جنبه ليفل «رجوع/السابق» أو عدّاد
// بينقص (_offset--)، لازم يكون سهم رجوع. غير كده هو «قدّام» (فتح/التالي).
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

/// استثناءات مسموحة بالملف: ملف فيه سهم رجوع مش بيتقاس باللي حواليه.
/// فاضية عن قصد دلوقتي. لو احتجت، ضيف الملف واكتب السبب — متشيلش الاختبار.
const _arrowCheckSkipped = <String>{};

/// علامات إن السهم جنبه حاجة «رجوع».
const _backMarkers = <String>[
  "'السابق'",
  "'سابق'",
  "'رجوع'",
  '_offset--',
  '_index - 1',
  'maybePop',
  '.pop()',
];

/// علامات إن السهم جنبه حاجة «قدّام».
const _forwardMarkers = <String>[
  "'التالي'",
  "'التالية'",
  "'قدّم'",
  "'المزيد'",
];

/// كل أيقونة سهم بتيجي بأشكال: chevron_left، chevron_left_rounded،
/// arrow_back_ios، arrow_forward_ios_rounded… فبنقطّع الاسم من الشكل.
const _backNames = <String>[
  'chevron_left',
  'arrow_back',
  'navigate_before',
  'keyboard_arrow_left',
];

const _forwardNames = <String>[
  'chevron_right',
  'arrow_forward',
  'navigate_next',
  'keyboard_arrow_right',
];

final _iconRe = RegExp(r'(?:Icons|Symbols)\.((?:' +
    [..._backNames, ..._forwardNames].join('|') +
    r')(?:_ios)?(?:_rounded)?)\b');

/// اسم الأيقونة من غير لاحقة الشكل.
String _base(String name) {
  for (final n in [..._backNames, ..._forwardNames]) {
    if (name.startsWith(n)) return n;
  }
  return name;
}

List<String> _libFiles() => Directory('lib')
    .listSync(recursive: true)
    .whereType<File>()
    .map((f) => f.path)
    .where((p) => p.endsWith('.dart'))
    .toList();

/// السهم ده المفروض يبقى «رجوع» ولا «قدّام»؟
///
/// بنقيس المسافة لأقرب علامة رجوع وأقرب علامة قدّام، واللي أقرب هو الحكم.
/// كده مفيش «تعارض» بيرجع null ويتخطى السهم في صمت — وده اللي كان بيخلّي
/// إصلاحات الهجري والقصص (فيها الزوجين في نفس النافذة) مش محروسة.
bool _expectedBack(String src, int start, int end) {
  final from = (start - 200).clamp(0, src.length);
  final to = (end + 200).clamp(0, src.length);
  final window = src.substring(from, to);
  final pivot = start - from;

  int nearest(List<String> marks) {
    var best = -1;
    for (final mark in marks) {
      var i = window.indexOf(mark);
      while (i >= 0) {
        final d = (i - pivot).abs();
        if (best < 0 || d < best) best = d;
        i = window.indexOf(mark, i + 1);
      }
    }
    return best;
  }

  final back = nearest(_backMarkers);
  final forward = nearest(_forwardMarkers);
  if (back < 0 && forward < 0) return false; // مفيش دليل → الافتراضي قدّام
  if (back < 0) return false;
  if (forward < 0) return true;
  return back <= forward;
}

void main() {
  test('الأيقونات الاتجاهية بتتعكس في RTL', () {
    for (final ic in <IconData>[
      Icons.chevron_left_rounded,
      Icons.chevron_right_rounded,
      Icons.arrow_back,
      Icons.arrow_forward,
    ]) {
      expect(ic.matchTextDirection, isTrue,
          reason: 'الأيقونة مش معكوسة في RTL، فاتجاهها هيبقى غلط في العربي');
    }
  });

  test('كل سهم في lib في اتجاهه الصح حسب اللي جنبه', () {
    final wrong = <String>[];
    var checked = 0;
    for (final path in _libFiles()) {
      if (_arrowCheckSkipped.contains(path)) continue;
      final src = File(path).readAsStringSync();
      for (final m in _iconRe.allMatches(src)) {
        final name = m.group(1)!;
        final isBackIcon = _backNames.contains(_base(name));
        final wantBack = _expectedBack(src, m.start, m.end);
        checked++;
        if (wantBack != isBackIcon) {
          final line = src.substring(0, m.start).split('\n').length;
          wrong.add('$path:$line → $name '
              '(${wantBack ? 'المفروض رجوع' : 'المفروض قدّام'})');
        }
      }
    }
    // lib فيه ٣٣ سهم وقت كتابة الاختبار. العدد ده بيتقاس على كل سهم في
    // الملفات، فلو سهم اختفى (أو الـregex باظ) الرقم بينزل والفشل بيبان.
    const expectedArrows = 33;
    expect(checked, greaterThanOrEqualTo(expectedArrows),
        reason: 'الفحص لقى $checked سهم من $expectedArrows — فيه سهم اتشال '
            'أو الـregex مش قاريه');
    expect(wrong, isEmpty,
        reason: 'أسهم في اتجاه غلط (في RTL الـleft بيترسم يمين):\n'
            '${wrong.join('\n')}');
  });

  test('شاشات التقدّم مفيهاش سهم رجوع', () {
    for (final path in const [
      'lib/features/quran/quran_screen.dart',
      'lib/features/home/home_screen.dart',
      'lib/features/worship/adhkar_screen.dart',
      'lib/features/quran/mushaf_page.dart',
      'lib/features/home/sections_overview_screen.dart',
    ]) {
      final src = File(path).readAsStringSync();
      expect(src.contains('chevron_left'), isFalse,
          reason: '$path فيه chevron_left — في RTL دي رجوع مش قدّام');
    }
  });

  test('سهم السورة التالية قدّام مش راجع', () {
    final src = File('lib/features/quran/mushaf_page.dart').readAsStringSync();
    expect(src.contains('Icons.arrow_forward'), isTrue,
        reason: 'سهم «السورة التالية» لازم يفضل arrow_forward');
    expect(src.contains('Icons.arrow_back'), isFalse,
        reason: 'mushaf_page فيه arrow_back — في RTL دي رجوع');
  });
}
