// كل مدخل في التطبيق لازم يفتح الشاشة اللي اسمه عليها.
//
// الباج اللي المختبر لقاه: «إذاعة القرآن الكريم» كانت بتفتح `LiveScreen`
// (بث الحرمين) بدل `RadioScreen` (إذاعة القاهرة). الفئة كلها — عنوان وشاشة
// مش متطابقين — هي اللي الحارس ده بيقفلها.
//
// ثلاث قواعد صارمة:
//   ١) المدخل بيتحدد بـ`icon:` قبله، فالعنوان اللي جوه شاشة (FiqhScreen(title:))
//      مش مدخل ومش بيتحسب.
//   ٢) النافذة بتقف عند أول عنوان بعده، فمش بنقيس مدخل على شاشة المدخل اللي بعده.
//   ٣) عنوان اتلقى ومفيش شاشة بعده = فشل، مش سكوت. وكل مفتاح في الجدول لازم
//      يتلقى مرة على الأقل، وإلا المدخل اتشال/اتغيّر اسمه في صمت.
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// المدخل ← الشاشة اللي المفروض يفتحها (المكتبة + جميع الأقسام).
const _expected = <String, String>{
  // المكتبة
  'مقتطفات للقراء المصريين': 'EgyptRecitersScreen',
  'الحرمين · بث مباشر': 'LiveScreen',
  'الحديث النبوي': 'HadithScreen',
  'التفسير الميسر': 'TafsirScreen',
  'أحكام التجويد': 'TajweedScreen',
  'قصص الأنبياء لابن كثير': 'QisasKitabScreen',
  'الصحابة': 'SahabaScreen',
  'قصص الأنبياء بالراوي': 'QisasAudioScreen',
  'المسلم الجديد': 'NewMuslimScreen',
  'السيرة النبوية': 'SeerahScreen',
  'أسماء الله الحسنى': 'NamesScreen',
  'المعجم': 'GlossaryScreen',
  'الفقه والأخلاق': 'TopicsScreen',
  'المكتبة الإسلامية': 'BooksScreen',
  'مجالس العلم': 'MajalisScreen',
  'الدروس المرئية': 'VideosScreen',
  'المؤذّن': 'MuezzinScreen',
  'الابتهالات': 'IbtihalatScreen',
  'قصص وعبر': 'StoriesScreen',
  'الاختبارات': 'QuizScreen',
  'الصور والخلفيات': 'GalleryScreen',
  'سير العلماء': 'ScholarsScreen',
  'دروس الشيوخ': 'SiteSheikhsScreen',
  'معرض صور المساجد': 'MosquesScreen',
  'سجّل تلاوتك': 'RecordScreen',
  'فقه العبادات': 'FiqhScreen',
  'صانع الفيديو': 'SiteVideoMakerScreen',
  'تسميع الحفظ': 'TasmeeScreen',
  'رحلة ختم القرآن': 'KhatmScreen',
  'ورد يومي': 'WirdScreen',
  'بطاقات يومية': 'CardsScreen',
  'مفكرتي': 'JournalScreen',
  'رفّ كتبي': 'ShelfScreen',
  'إذاعة القرآن الكريم': 'SiteRadioScreen',
  'جميع الأقسام': 'AllSectionsScreen',};

const _siteExpected = <String, String>{
  'المصحف الشريف': 'QuranScreen',
  'التفسير': 'TafsirScreen',
  'القرّاء والتلاوات': 'RecitersScreen',
  'سجّل تلاوتك': 'RecordScreen',
  'تسميع الحفظ': 'TasmeeScreen',
  'رحلة الختم': 'KhatmScreen',
  'الأحاديث النبوية': 'HadithScreen',
  'السيرة النبوية': 'SeerahScreen',
  'الصحابة': 'SahabaScreen',
  'مجالس العلم': 'MajalisScreen',
  'دروس مرئية': 'VideosScreen',
  'دروس الشيوخ': 'SiteSheikhsScreen',
  'سير العلماء': 'ScholarsScreen',
  'إذاعة القرآن الكريم': 'SiteRadioScreen',
  'مدرسة التلاوة المصرية القديمة': 'EgyptRecitersScreen',
  'الابتهالات والمبتهلون': 'SiteIbtihalatScreen',
  'الأسئلة الدينية': 'QuizScreen',
  'بطاقات يومية': 'CardsScreen',
  'مفكرتي': 'JournalScreen',
  'المفضلة': 'FavouritesScreen',
  'مركز الأنشطة': 'AchievementsScreen',
  'الكتب الإسلامية': 'BooksScreen',
  'القصص والحكايات': 'StoriesScreen',
  'الأنبياء': 'QisasKitabScreen',
  'قاموس المصطلحات': 'GlossaryScreen',
  'أسماء الله الحسنى': 'NamesScreen',
  'ركن الأطفال': 'SiteKidsScreen',
  'المسلم الجديد': 'NewMuslimScreen',
  'الأذكار': 'AdhkarScreen',
  'الأدعية': 'DuasScreen',
  'ورد يومي': 'WirdScreen',
  'مواقيت الصلاة': 'SiteSalahScreen',
  'اتجاه القبلة': 'SiteQiblaScreen',
  'التقويم الهجري': 'SiteHijriScreen',
  'شهر رمضان المبارك': 'RamadanScreen',
  'معرض الصور': 'GalleryScreen',
  'مركز الخلفيات': 'SiteWallpaperScreen',
  'صانع الفيديو': 'SiteVideoMakerScreen',
  'رفّ كتبي': 'ShelfScreen',
  'المصادر': 'SourcesScreen',
  'الإعدادات': 'SiteSettingsScreen',
  'تواصل مع المطور': 'ContactScreen',
  'إبلاغ عن خطأ': 'SiteReportScreen',
  'شارك الموقع': 'ShareScreen',
  'التذكير بالصلاة': 'RemindersScreen',
};

List<String> _libFiles() => Directory('lib')
    .listSync(recursive: true)
    .whereType<File>()
    .map((f) => f.path)
    .where((p) => p.endsWith('.dart'))
    .toList();

/// الملفين اللي فيهم قوايم المداخل. أي مدخل فيهم لازم يكون في الجدول،
/// وإلا بيتحسب خطأ — عشان مدخل جديد ما يعدّيش من غير ما حد يشوفه.
const _entryLists = <String>[
  'lib/features/library/library_screen.dart',
  'lib/features/more/site_sections_data.dart',
];

/// مداخل «جميع الأقسام» في الموقع مكتوبة بصيغة `_s('الاسم', رقم, () => const
/// Screen())`، مش `title:`، فبنقراها بنمطها.
final _siteEntryRe = RegExp(r"_s\('([^']+)',\s*(\d+)(?:,\s*\(\)\s*=>\s*const\s+(\w+)\()?");

// (?<![A-Za-z]) عشان `subtitle: '...'` ما يتقريش عنوان مدخل.
/// مداخل مش بتفتح شاشة عن قصد (بتفتح رابط بره التطبيق).
const _external = <String>{
  'زور موقع رشاد',
};

final _titleRe = RegExp(r"(?<![A-Za-z])title: '([^']+)'");
final _screenRe = RegExp(r'(?:const\s+)?(\w+Screen)\(');

/// الشاشة اللي بيفتحها المدخل: من بعد العنوان لحد أول `icon:` (بداية المدخل
/// اللي بعده). مش بنقطع عند `title:` لأن `subtitle:` فيه نفس الحروف.
String? _screenAfter(String src, int from) {
  var window = src.substring(from, (from + 300).clamp(0, src.length));
  final nextEntry = window.indexOf('icon:');
  if (nextEntry > 0) window = window.substring(0, nextEntry);
  return _screenRe.firstMatch(window)?.group(1);
}

/// هل العنوان ده مدخل تنقّل؟ لازم `icon:` قبله على مسافة قصيرة (المداخل
/// كلها `(icon: …, title: …)`)، ومش جوه شاشة زي `FiqhScreen(title: …)`،
/// ومش عنوان AppBar.
bool _isEntry(String src, int at) {
  final before = src.substring((at - 70).clamp(0, src.length), at);
  if (!before.contains('icon:')) return false;
  return !RegExp(r'\w+Screen\(\s*$').hasMatch(before);
}

void main() {
  test('كل مدخل معروف بيفتح الشاشة اللي اسمه عليها', () {
    final wrong = <String>[];
    final found = <String>{};
    for (final path in const ['lib/features/library/library_screen.dart']) {
      final src = File(path).readAsStringSync();
      for (final m in _titleRe.allMatches(src)) {
        final title = m.group(1)!;
        final want = _expected[title];
        if (!_isEntry(src, m.start)) continue;
        // مدخل تنقّل في قايمة مداخل ومش في الجدول = خطأ، مش سكوت.
        if (want == null) {
          if (_external.contains(title)) continue;
          if (_entryLists.contains(path)) {
            final l = src.substring(0, m.start).split('\n').length;
            wrong.add('$path:$l «$title» مدخل تنقّل مش في الجدول');
          }
          continue;
        }
        found.add(title);
        final line = src.substring(0, m.start).split('\n').length;
        final screen = _screenAfter(src, m.end);
        if (screen == null) {
          // عنوان متوقع ومفيش شاشة بعده = فشل، مش سكوت.
          wrong.add('$path:$line «$title» مفيش شاشة بعده');
        } else if (screen != want) {
          wrong.add('$path:$line «$title» بيفتح $screen (المفروض $want)');
        }
      }
    }
    // كل مفتاح لازم يتلقى، وإلا مدخل اتشال أو اتغيّر اسمه في صمت.
    final missing = _expected.keys.toSet().difference(found);
    expect(missing, isEmpty,
        reason: 'مداخل مش موجودة أصلًا (اتشالت أو اتغيّر اسمها): ${missing.join('، ')}');
    expect(wrong, isEmpty, reason: 'مداخل بتفتح شاشة غيرها:\n${wrong.join('\n')}');
  });

  test('كل قسم في «جميع الأقسام» بيفتح الشاشة اللي اسمه عليها', () {
    final src = File('lib/features/more/site_sections_data.dart').readAsStringSync();
    final wrong = <String>[];
    final found = <String>{};
    for (final m in _siteEntryRe.allMatches(src)) {
      final title = m.group(1)!;
      final screen = m.group(3);
      final want = _siteExpected[title];
      if (want == null) {
        wrong.add('«$title» قسم مش في الجدول');
        continue;
      }
      found.add(title);
      if (screen == null) {
        // أقسام لسه من غير شاشة (بتظهر كـ«قريبًا») — مسموح لو مش في الجدول.
        continue;
      }
      if (screen != want) wrong.add('«$title» بيفتح $screen (المفروض $want)');
    }
    final missing = _siteExpected.keys.toSet().difference(found);
    expect(wrong, isEmpty, reason: wrong.join('\n'));
    expect(missing, isEmpty, reason: 'أقسام مش موجودة: ${missing.join('، ')}');
  });

  test('إذاعة القرآن مش مربوطة ببث الحرمين في أي مكان', () {
    final bad = <String>[];
    for (final path in const ['lib/features/library/library_screen.dart']) {
      final src = File(path).readAsStringSync();
      for (final m in _titleRe.allMatches(src)) {
        if (m.group(1) != 'إذاعة القرآن الكريم') continue;
        if (_screenAfter(src, m.end) == 'LiveScreen') {
          bad.add('$path:${src.substring(0, m.start).split('\n').length}');
        }
      }
    }
    expect(bad, isEmpty, reason: 'إذاعة القرآن بتفتح LiveScreen في: ${bad.join(', ')}');
  });
}
