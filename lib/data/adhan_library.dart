/// مكتبة الأذان: أصوات صاحب التطبيق، مضمّنة في التطبيق فتعمل بدون إنترنت.
///
/// **مكان الملفات:** `android/app/src/main/res/raw/adhan_<n>.mp3` — إشعار أندرويد
/// لا يشغّل صوتًا من أصول Flutter، فلازم الملف يكون موردًا في res/raw، ومنه كذلك
/// بتشتغل المعاينة. (نسخة مكرّرة في assets/adhan كانت هتضاعف حجم التطبيق
/// ‏~٣١ ميجا بلا فايدة.)
/// **إضافة صوت جديد:** الملف في res/raw باسم `adhan_<n>.mp3` + اسمه في
/// `res/raw/keep.xml` (وإلا الحزمة تشيله) + سطر في [kAdhans] بالاسم والترخيص.
class Adhan {
  /// اسم الحزمة بيتقرأ من الجهاز وقت الإقلاع، فلو applicationId اتغيّر
  /// ما ينكسرش تشغيل الأذان.
  static String androidPackage = 'com.basair.basair';

  const Adhan({
    required this.id,
    required this.name,
    required this.file,
    required this.license,
    this.credit = '',
    this.page = '',
    this.mosque = '',
    this.country = '',
  });

  final String id;
  final String name;

  /// اسم الملف بدون المسار؛ وهو اسم المورد في res/raw (بدون الامتداد).
  final String file;

  /// الترخيص كما يُعرض في المكتبة وشاشة المصادر.
  final String license;

  /// صاحب التسجيل أو المصدر (فاضي للأصوات المقدَّمة من مالك التطبيق).
  final String credit;

  /// رابط https لصفحة الترخيص أو المصدر إن وُجد.
  final String page;

  /// اسم المسجد إن عُرف (بيظهر في المكتبة).
  final String mosque;

  /// البلد إن عُرف؛ فاضي يعني «غير محدد» في المكتبة.
  final String country;

  String get raw => file.substring(0, file.lastIndexOf('.'));

  /// الملف يُشغَّل للمعاينة مباشرة من موارد أندرويد (res/raw).
  String get previewUri => 'android.resource://${Adhan.androidPackage}/raw/$raw';
}

/// أصوات الأذان المضمّنة. الأسماء مؤقتة («أذان ١» … «أذان ٧») لحد ما تتحدد
/// أسماء المؤذنين والمساجد.
const List<Adhan> kAdhans = [
  Adhan(
    id: 'adhan_1',
    name: 'أذان ١',
    file: 'adhan_1.mp3',
    license: 'مقدَّم من مالك التطبيق',
  ),
  Adhan(
    id: 'adhan_2',
    name: 'أذان ٢',
    file: 'adhan_2.mp3',
    license: 'مقدَّم من مالك التطبيق',
  ),
  Adhan(
    id: 'adhan_3',
    name: 'أذان ٣',
    file: 'adhan_3.mp3',
    license: 'مقدَّم من مالك التطبيق',
  ),
  Adhan(
    id: 'adhan_4',
    name: 'أذان ٤',
    file: 'adhan_4.mp3',
    license: 'مقدَّم من مالك التطبيق',
  ),
  Adhan(
    id: 'adhan_5',
    name: 'أذان ٥',
    file: 'adhan_5.mp3',
    license: 'مقدَّم من مالك التطبيق',
  ),
  Adhan(
    id: 'adhan_6',
    name: 'أذان ٦',
    file: 'adhan_6.mp3',
    license: 'مقدَّم من مالك التطبيق',
  ),
  Adhan(
    id: 'adhan_7',
    name: 'أذان ٧',
    file: 'adhan_7.mp3',
    license: 'مقدَّم من مالك التطبيق',
  ),
];

Adhan? adhanById(String id) {
  for (final a in kAdhans) {
    if (a.id == id) return a;
  }
  return null;
}
