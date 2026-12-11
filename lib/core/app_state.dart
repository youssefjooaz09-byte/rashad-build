import 'dart:convert';

import 'package:flutter/material.dart';

import '../data/prayer_times.dart';
import '../theme/maab_theme.dart';

import 'package:shared_preferences/shared_preferences.dart';

class AppState extends ChangeNotifier {
  AppState._(this._prefs);

  final SharedPreferences _prefs;

  static Future<AppState> load() async {
    final prefs = await SharedPreferences.getInstance();
    final st = AppState._(prefs);
    await st._seedPrayerDefaults();
    st._applyPrayerSettings();
    // خط النص وتباعد الأسطر بيسروا على الثيم قبل أول رسم.
    MaabTextPrefs.family = st.siteFontFamily;
    MaabTextPrefs.bodyFamily = st.siteBodyFamily;
    MaabTextPrefs.lineScale = st.lineSpacingLabel == 'افتراضي'
        ? 1.0
        : (lineSpacings[st.lineSpacingLabel] ?? 1.0);
    return st;
  }

  /// أول تشغيل: تنبيهات الصلاة الخمسة شغالة، وقبل كل صلاة [kDefaultPreMinutes]
  /// دقايق. بيحصل مرة واحدة بس (علم [kPrayerSeededKey])، فما بيدوسش على
  /// اختيارات أي مستخدم قديم.
  static const String kPrayerSeededKey = 'pray_seeded';
  static const int kDefaultPreMinutes = 10;

  Future<void> _seedPrayerDefaults() async {
    if (_prefs.getBool(kPrayerSeededKey) ?? false) return;
    for (final key in const ['fajr', 'dhuhr', 'asr', 'maghrib', 'isha']) {
      // بنكتب بس اللي مفيش له قيمة متخزّنة، فأي اختيار قديم بيفضل زي ما هو.
      if (!_prefs.containsKey('pray_$key')) {
        await _prefs.setBool('pray_$key', true);
      }
      if (!_prefs.containsKey('pre_$key')) {
        await _prefs.setInt('pre_$key', kDefaultPreMinutes);
      }
    }
    await _prefs.setBool(kPrayerSeededKey, true);
  }

  // ---- theme ----
  ThemeMode get themeMode {
    switch (_prefs.getString('theme') ?? 'system') {
      case 'light':
        return ThemeMode.light;
      case 'dark':
        return ThemeMode.dark;
      default:
        return ThemeMode.system;
    }
  }

  String get themeKey => _prefs.getString('theme') ?? 'system';

  Future<void> setTheme(String key) async {
    await _prefs.setString('theme', key);
    notifyListeners();
  }

  // ---- quran ----
  /// قراءة double آمنة: لو القيمة المتخزّنة int (نسخة احتياطية قديمة أو ملف
  /// مستورد) `getDouble` بيرمي cast error ويفتح التطبيق على استثناء.
  double _readDouble(String key, double fallback) {
    final v = _prefs.get(key);
    if (v is num) return v.toDouble();
    return fallback;
  }

  // ---- نص الموقع: الخط وتباعد الأسطر ----
  /// خيارات خط النص زي الموقع: الافتراضي، أميري، شهرزاد الجديد، نسخ.
  /// القيمة '' = الافتراضي (نص الموقع Tajawal، والقرآن أميري).
  static const siteFonts = <String, String>{
    'الافتراضي': '',
    'أميري': 'Amiri',
    'شهرزاد الجديد': 'ScheherazadeNew',
    'نسخ': 'NotoNaskhArabic',
  };

  String get siteFontLabel {
    final v = _prefs.getString('siteFont') ?? '';
    for (final e in siteFonts.entries) {
      if (e.value == v) return e.key;
    }
    return siteFonts.keys.first;
  }

  /// الخط المختار للنص القرآني (أو أميري لو الاختيار افتراضي).
  String get siteFontFamily {
    final v = siteFonts[siteFontLabel] ?? '';
    return v.isEmpty ? MaabFonts.scripture : v;
  }

  /// الخط المختار لبقية نص الموقع (null = الافتراضي).
  String? get siteBodyFamily {
    final v = siteFonts[siteFontLabel] ?? '';
    return v.isEmpty ? null : v;
  }

  Future<void> setSiteFont(String label) async {
    final v = siteFonts[label] ?? '';
    await _prefs.setString('siteFont', v);
    MaabTextPrefs.family = v.isEmpty ? MaabFonts.scripture : v;
    MaabTextPrefs.bodyFamily = v.isEmpty ? null : v;
    notifyListeners();
  }

  static const lineSpacings = <String, double>{
    'افتراضي': 1.0,
    'ضيّق': 0.85,
    'متوسط': 1.15,
    'واسع': 1.35,
  };

  String get lineSpacingLabel {
    final v = _readDouble('lineScale', 1.0);
    for (final e in lineSpacings.entries) {
      if ((e.value - v).abs() < 0.01) return e.key;
    }
    return 'افتراضي';
  }

  Future<void> setLineSpacing(String label) async {
    final v = lineSpacings[label] ?? 1.0;
    await _prefs.setDouble('lineScale', v);
    MaabTextPrefs.lineScale = v;
    notifyListeners();
  }

  // ---- إبقاء الشاشة مضاءة ----
  bool get keepAwake => _prefs.getBool('keepAwake') ?? false;

  Future<void> setKeepAwake(bool v) async {
    await _prefs.setBool('keepAwake', v);
    notifyListeners();
  }

  // ---- إعدادات التلاوة ----
  bool get autoNext => _prefs.getBool('autoNext') ?? true;

  Future<void> setAutoNext(bool v) async {
    await _prefs.setBool('autoNext', v);
    notifyListeners();
  }

  static const playModes = <String, String>{
    'متتابع': 'sequential',
    'تكرار السورة': 'repeatOne',
    'تكرار الكل': 'repeatAll',
  };

  String get playModeLabel {
    final v = _prefs.getString('playMode') ?? 'sequential';
    for (final e in playModes.entries) {
      if (e.value == v) return e.key;
    }
    return playModes.keys.first;
  }

  Future<void> setPlayMode(String label) async {
    await _prefs.setString('playMode', playModes[label] ?? 'sequential');
    notifyListeners();
  }

  static const playSpeeds = <double>[0.75, 1.0, 1.25, 1.5, 2.0];

  double get playSpeed {
    final v = _readDouble('playSpeed', 1.0);
    return playSpeeds.contains(v) ? v : 1.0;
  }

  Future<void> setPlaySpeed(double v) async {
    await _prefs.setDouble('playSpeed', v);
    notifyListeners();
  }

  /// ينسى موضع القراءة والتلاوة.
  Future<void> forgetReadingPosition() async {
    for (final k in [
      'lastSurah',
      'lastAyah',
      'lastSurahName',
      'lastPage',
      'siteLastSurah',
      'quranLastPage',
    ]) {
      await _prefs.remove(k);
    }
    notifyListeners();
  }

  double get quranScale => _readDouble('quranScale', 1.0).clamp(0.8, 1.6).toDouble();

  /// حجم خطّ القرآن: محصور بين ٠.٨ و١.٦ عشان قيمة تالفة ما تفجّرش الواجهة.
  Future<void> setQuranScale(double v) async {
    final clamped = v.clamp(0.8, 1.6).toDouble();
    await _prefs.setDouble('quranScale', clamped);
    notifyListeners();
  }

  String get reciterKey => _prefs.getString('reciter') ?? 'yasser-dosari';

  Future<void> setReciter(String key) async {
    await _prefs.setString('reciter', key);
    notifyListeners();
  }

  /// قارئ التلاوة آية بآية في شاشة المصحف.
  String get siteAyahReciter =>
      _prefs.getString('siteAyahReciter') ?? 'yasser-dosari';

  Future<void> setSiteAyahReciter(String key) async {
    await _prefs.setString('siteAyahReciter', key);
    notifyListeners();
  }

  int? get lastSurah => _prefs.getInt('lastSurah')?.clamp(0, 114);
  int? get lastAyah => _prefs.getInt('lastAyah')?.clamp(0, 286);

  /// كتابة واحدة للاستئناف: صفحة + سورة + آية في نفس الدالة، بالترتيب،
  /// فمفيش حالة «صفحة جديدة باسم سورة قديمة» لما الحفظ يتقطع في النص.
  Future<void> saveResume({
    required int page,
    required int surah,
    required int ayah,
    String? surahName,
  }) async {
    await _prefs.setInt('mushafPage', page);
    await _prefs.setInt('lastSurah', surah);
    await _prefs.setInt('lastAyah', ayah);
    if (surahName != null) await _prefs.setString('lastSurahName', surahName);
    final days = readDays.toSet()..add(_dayKey(DateTime.now()));
    await _prefs.setStringList('readDays', days.toList());
    notifyListeners();
  }

  /// آخر صفحة مصحف وصلها القارئ (١ لو مفيش).
  int get lastMushafPage => (_prefs.getInt('mushafPage') ?? 1).clamp(1, 604);

  // ---- علامة القراءة ----
  /// آخر موضع قراءة اتسجّل تلقائيًا (صفحة + سورة + آية).
  bool get hasLastRead => (lastSurah ?? 0) > 0;
  String get lastReadName => _prefs.getString('lastSurahName') ?? '';

  /// علامة يدوية: المستخدم بيثبّتها بنفسه، منفصلة عن آخر موضع تلقائي.
  int get bookmarkPage => (_prefs.getInt('bmPage') ?? 0).clamp(0, 604);
  int get bookmarkSurah => (_prefs.getInt('bmSurah') ?? 0).clamp(0, 114);
  int get bookmarkAyah => (_prefs.getInt('bmAyah') ?? 0).clamp(0, 286);
  String get bookmarkName => _prefs.getString('bmName') ?? '';
  // العلامة بلا سورة/آية («الآية ٠») مش علامة صالحة، فمش بنعرضها.
  bool get hasBookmark => bookmarkPage > 0 && bookmarkSurah > 0;

  Future<void> setBookmark(int page, int surah, int ayah,
      {String? surahName}) async {
    await _prefs.setInt('bmPage', page);
    await _prefs.setInt('bmSurah', surah);
    await _prefs.setInt('bmAyah', ayah);
    if (surahName != null) await _prefs.setString('bmName', surahName);
    notifyListeners();
  }

  Future<void> clearBookmark() async {
    await _prefs.remove('bmPage');
    await _prefs.remove('bmSurah');
    await _prefs.remove('bmAyah');
    await _prefs.remove('bmName');
    notifyListeners();
  }

  List<int> get favoriteSurahs =>
      (_prefs.getStringList('favSurahs') ?? const <String>[])
          .map(int.tryParse)
          .whereType<int>()
          .toList();

  bool isFavorite(int surah) => favoriteSurahs.contains(surah);

  Future<void> toggleFavorite(int surah) async {
    final list = favoriteSurahs;
    if (list.contains(surah)) {
      list.remove(surah);
    } else {
      list.add(surah);
    }
    list.sort();
    await _prefs.setStringList(
      'favSurahs',
      list.map((e) => e.toString()).toList(),
    );
    notifyListeners();
  }

  // ---- tasbih ----
  int get tasbihCount => _prefs.getInt('tasbih') ?? 0;
  int get tasbihTarget => _prefs.getInt('tasbihTarget') ?? 33;

  /// هدف اليوم (تسبيحة) — بيتغيّر من الشاشة، والافتراضي ٥٠٠.
  int get tasbihGoal => _prefs.getInt('tasbihGoal') ?? 500;

  /// سجل التسبيح: مفتاح اليوم (yyyy-mm-dd) وعدد تسبيحاته.
  Map<String, int> get tasbihLog {
    final raw = _prefs.getString('tasbihLog');
    if (raw == null || raw.isEmpty) return <String, int>{};
    try {
      final m = jsonDecode(raw);
      if (m is! Map) return <String, int>{};
      return m.map((k, v) => MapEntry('$k', (v as num).toInt()));
    } catch (_) {
      return <String, int>{};
    }
  }

  int countOn(DateTime d) => tasbihLog[dayKey(d)] ?? 0;

  /// عدد الأيام المتتالية اللي فيها تسبيح (بما فيهم النهارده لو بدأت).
  int get tasbihStreak {
    final log = tasbihLog;
    var d = DateTime.now();
    if ((log[dayKey(d)] ?? 0) == 0) {
      d = DateTime(d.year, d.month, d.day - 1);
    }
    var streak = 0;
    while ((log[dayKey(d)] ?? 0) > 0) {
      streak++;
      d = DateTime(d.year, d.month, d.day - 1);
    }
    return streak;
  }

  Future<void> _logTasbih(int delta) async {
    final log = tasbihLog;
    final k = dayKey(DateTime.now());
    log[k] = ((log[k] ?? 0) + delta).clamp(0, 1 << 30);
    await _prefs.setString('tasbihLog', jsonEncode(log));
  }

  Future<void> bumpTasbih() async {
    await _prefs.setInt('tasbih', tasbihCount + 1);
    await _logTasbih(1);
    notifyListeners();
  }

  /// تراجع عن تسبيحة واحدة (زرار «تراجع» في السبحة).
  Future<void> undoTasbih() async {
    final v = tasbihCount;
    if (v <= 0) return;
    await _prefs.setInt('tasbih', v - 1);
    await _logTasbih(-1);
    notifyListeners();
  }

  Future<void> resetTasbih() async {
    await _prefs.setInt('tasbih', 0);
    final log = tasbihLog;
    log[dayKey(DateTime.now())] = 0;
    await _prefs.setString('tasbihLog', jsonEncode(log));
    notifyListeners();
  }

  Future<void> setTasbihGoal(int v) async {
    await _prefs.setInt('tasbihGoal', v);
    notifyListeners();
  }

  Future<void> setTasbihTarget(int v) async {
    await _prefs.setInt('tasbihTarget', v);
    notifyListeners();
  }

  // ---- reminders ----
  bool reminderOn(String key) => _prefs.getBool('rem_$key') ?? false;

  Future<void> setReminderOn(String key, bool on) async {
    await _prefs.setBool('rem_$key', on);
    notifyListeners();
  }

  String reminderTime(String key, String fallback) =>
      _prefs.getString('remTime_$key') ?? fallback;

  Future<void> setReminderTime(String key, String value) async {
    await _prefs.setString('remTime_$key', value);
    notifyListeners();
  }

  String? get lastSurahName => _prefs.getString('lastSurahName');

  // ---- tasmee (memorisation test) ----
  Map<String, int> get tasmeeScores {
    final raw = _prefs.getString('tasmeeScores');
    if (raw == null || raw.isEmpty) return <String, int>{};
    try {
      return (jsonDecode(raw) as Map<String, dynamic>).map(
        (k, v) => MapEntry(k, (v as num).toInt()),
      );
    } catch (_) {
      return <String, int>{};
    }
  }

  int? tasmeeScore(String key) => tasmeeScores[key];

  Future<void> recordTasmee(String key, int percent) async {
    final map = tasmeeScores;
    if (percent > (map[key] ?? -1)) map[key] = percent;
    await _prefs.setString('tasmeeScores', jsonEncode(map));
    notifyListeners();
  }

  // ---- backup / restore ----
  /// Every stored key as plain JSON, so a backup carries favourites, reading
  /// position, the khatm plan, dhikr counts and the settings together.
  Map<String, dynamic> exportData() {
    final out = <String, dynamic>{
      '__app': 'basair',
      '__version': 1,
      '__exportedAt': DateTime.now().toIso8601String(),
    };
    for (final key in _prefs.getKeys()) {
      final value = _prefs.get(key);
      if (value is bool || value is int || value is double || value is String) {
        out[key] = value;
      } else if (value is List) {
        out[key] = value.map((e) => e.toString()).toList();
      }
    }
    return out;
  }

  /// Applies a backup. Returns how many keys were written.
  Future<int> importData(Map<String, dynamic> data) async {
    // علامة التطبيق لازم تكون موجودة وصح، وإلا ده ملف حد تاني وبنرفضه بدل
    // ما نكتب فوق إعدادات المستخدم.
    if (data['__app'] != 'basair') {
      throw const FormatException('الملف مش نسخة احتياطية من رشاد');
    }
    // نسخة الملف: التطبيق بيفهم النسخة ١. ملف أحدث بيترفض بدل ما يتكتب نصّه
    // ويضيّع إعدادات المستخدم.
    final ver = data['__version'];
    if (ver != null && (ver is! num || ver.toInt() > 1)) {
      throw const FormatException('نسخة الملف أحدث من اللي التطبيق بيعرفها');
    }
    // مدى كل مفتاح رقمي: فحص __app بيمنع ملف تطبيق تاني، لكنه مش بيمنع
    // ملف رشاد نفسه فيه قيمة تالفة (quranScale: 999). بنحصرها هنا كمان،
    // مش بس في الـgetters، عشان القيمة الغلط ما تفضلش متخزّنة.
    const doubleKeys = {'quranScale', 'adhkarScale', 'qisasSpeed'};
    // مش const لأن cityIndex بيحسب آخر مدينة من kCities.length.
    final ranges = <String, (num, num)>{
      'quranScale': (0.8, 1.6),
      // نفس سقف setAdhkarScale والسلايدر بالظبط: ١.٦.
      'adhkarScale': (0.8, 1.6),
      'qisasSpeed': (0.75, 2.0),
      'lastSurah': (0, 114),
      'lastAyah': (0, 286),
      'wakeMin': (5, 180),
      'startTab': (0, 4),
      'mushafPage': (1, 604),
      'bmPage': (0, 604),
      'bmSurah': (0, 114),
      'bmAyah': (0, 286),
      // عدد المدن مش ٩٩٩: أي رقم برّه القايمة بيترجع للقاهرة في الـgetter،
      // فبنحصر على آخر مدينة حقيقية.
      'cityIndex': (0, kCities.length - 1),
      // pre_<prayer> بتتكتب في الحلقة تحت بمفتاح متغيّر، فبتتحصر هناك.
    };
    var written = 0;
    for (final entry in data.entries) {
      if (entry.key.startsWith('__')) continue;
      var v = entry.value;
      final range = ranges[entry.key] ??
          (entry.key.startsWith('pre_') ? (0, 120) : null);
      if (range != null && v is num) {
        final clamped = v.clamp(range.$1, range.$2);
        // المفاتيح العشرية تتخزّن double دايمًا، والباقي int: كتابة int في
        // مفتاح double بتخلّي getDouble يرمي استثناء بعدين.
        v = doubleKeys.contains(entry.key)
            ? clamped.toDouble()
            : clamped.round();
      }
      if (v is bool) {
        await _prefs.setBool(entry.key, v);
        written++;
      } else if (v is int) {
        await _prefs.setInt(entry.key, v);
        written++;
      } else if (v is double) {
        await _prefs.setDouble(entry.key, v);
        written++;
      } else if (v is String) {
        await _prefs.setString(entry.key, v);
        written++;
      } else if (v is List) {
        await _prefs.setStringList(
          entry.key,
          v.map((e) => e.toString()).toList(),
        );
        written++;
      }
    }
    // إعدادات الصلاة بتتقرا مرة عند الإقلاع؛ بعد الاستيراد لازم تتطبّق من
    // جديد وإلا المواقيت تفضل على القديم لحد ما التطبيق يتقفل ويتفتح.
    _applyPrayerSettings();
    notifyListeners();
    return written;
  }

  // ---- adhkar font size ----
  double get adhkarScale =>
      _readDouble('adhkarScale', 1.0).clamp(0.8, 1.6).toDouble();

  Future<void> setAdhkarScale(double v) async {
    await _prefs.setDouble('adhkarScale', v.clamp(0.8, 1.6));
    notifyListeners();
  }

  // ---- قصص الأنبياء ----
  /// سرعة تشغيل القصص (٠.٧٥× – ٢×).
  double get qisasSpeed =>
      _readDouble('qisasSpeed', 1.0).clamp(0.75, 2.0).toDouble();

  Future<void> setQisasSpeed(double v) async {
    await _prefs.setDouble('qisasSpeed', v.clamp(0.75, 2.0));
    notifyListeners();
  }

  /// آخر موضع في القصص: القصة + الجزء (يبدأ من ٠) + الثانية.
  ({String story, int part, int second})? get qisasPos {
    final raw = _prefs.getString('qisasPos');
    if (raw == null || raw.isEmpty) return null;
    try {
      final m = jsonDecode(raw) as Map<String, dynamic>;
      final story = m['story'];
      if (story is! String || story.isEmpty) return null;
      final part = m['part'];
      final second = m['second'];
      return (
        story: story,
        part: (part is int ? part : 0).clamp(0, 500),
        second: (second is int ? second : 0).clamp(0, 360000),
      );
    } catch (_) {
      return null;
    }
  }

  Future<void> saveQisasPos({
    required String story,
    required int part,
    required int second,
  }) async {
    await _prefs.setString(
      'qisasPos',
      jsonEncode({'story': story, 'part': part.clamp(0, 500), 'second': second.clamp(0, 360000)}),
    );
    notifyListeners();
  }

  // ---- quiet hours ----
  bool get quietOn => _prefs.getBool('quietOn') ?? false;

  Future<void> setQuietOn(bool on) async {
    await _prefs.setBool('quietOn', on);
    notifyListeners();
  }

  String get quietFrom => _prefs.getString('quietFrom') ?? '22:30';

  String get quietTo => _prefs.getString('quietTo') ?? '05:30';

  Future<void> setQuietFrom(String v) async {
    await _prefs.setString('quietFrom', v);
    notifyListeners();
  }

  Future<void> setQuietTo(String v) async {
    await _prefs.setString('quietTo', v);
    notifyListeners();
  }

  /// Prayer alerts can be exempted from quiet hours: they are short and the
  /// user asked for them by name.
  bool get quietPrayer => _prefs.getBool('quietPrayer') ?? true;

  Future<void> setQuietPrayer(bool v) async {
    await _prefs.setBool('quietPrayer', v);
    notifyListeners();
  }

  // ---- which section opens with the app ----
  int get startTab => (_prefs.getInt('startTab') ?? 0).clamp(0, 4);

  Future<void> setStartTab(int v) async {
    await _prefs.setInt('startTab', v);
    notifyListeners();
  }

  // ---- prayer alerts ----
  bool prayerOn(String key) => _prefs.getBool('pray_$key') ?? false;

  Future<void> setPrayerOn(String key, bool on) async {
    await _prefs.setBool('pray_$key', on);
    notifyListeners();
  }

  Set<String> get enabledPrayers => {
    for (final key in const ['fajr', 'dhuhr', 'asr', 'maghrib', 'isha'])
      if (prayerOn(key)) key,
  };

  // ---- salawat reminder ----
  bool get salawatOn => _prefs.getBool('salawatOn') ?? false;

  Future<void> setSalawatOn(bool on) async {
    await _prefs.setBool('salawatOn', on);
    notifyListeners();
  }

  int get salawatMinutes => _prefs.getInt('salawatMinutes') ?? 60;

  Future<void> setSalawatMinutes(int minutes) async {
    await _prefs.setInt('salawatMinutes', minutes);
    notifyListeners();
  }

  // ---- favourites (content) ----
  Set<String> favourites(String kind) =>
      (_prefs.getStringList('fav_$kind') ?? const <String>[]).toSet();

  bool isFavourite(String kind, String id) => favourites(kind).contains(id);

  Future<void> toggleFavourite(String kind, String id) async {
    final set = favourites(kind);
    if (!set.remove(id)) set.add(id);
    await _prefs.setStringList('fav_$kind', set.toList());
    notifyListeners();
  }

  // ---- reading streak ----
  List<String> get readDays =>
      _prefs.getStringList('readDays') ?? const <String>[];

  int get streak {
    final days = readDays.toSet();
    var count = 0;
    var day = DateTime.now();
    while (days.contains(_dayKey(day))) {
      count++;
      day = day.subtract(const Duration(days: 1));
    }
    return count;
  }

  static String _dayKey(DateTime d) =>
      '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

  static String dayKey(DateTime d) => _dayKey(d);

  // ---- quiz ----
  int get quizBest => _prefs.getInt('quizBest') ?? 0;
  int get quizPlayed => _prefs.getInt('quizPlayed') ?? 0;

  Future<void> recordQuiz(int score, int total) async {
    await _prefs.setInt('quizPlayed', quizPlayed + 1);
    if (score > quizBest) await _prefs.setInt('quizBest', score);
    notifyListeners();
  }

  /// آخر جولة: الباب اللي اتلعب والنتيجة، وأفضل نتيجة لكل باب.
  String? get quizLastCat => _prefs.getString('quizLastCat');
  int get quizLastScore => _prefs.getInt('quizLastScore') ?? 0;
  int get quizLastTotal => _prefs.getInt('quizLastTotal') ?? 0;
  int quizBestFor(String cat) => _prefs.getInt('quizBest:$cat') ?? 0;
  int quizBestTotalFor(String cat) => _prefs.getInt('quizBestTotal:$cat') ?? 0;

  Future<void> recordQuizRound(String? cat, int score, int total) async {
    await recordQuiz(score, total);
    await _prefs.setInt('quizLastScore', score);
    await _prefs.setInt('quizLastTotal', total);
    if (cat == null) {
      await _prefs.remove('quizLastCat');
    } else {
      await _prefs.setString('quizLastCat', cat);
      if (score > quizBestFor(cat)) {
        await _prefs.setInt('quizBest:$cat', score);
        await _prefs.setInt('quizBestTotal:$cat', total);
      }
    }
    notifyListeners();
  }

  // ---- worship: place, calculation settings ----
  static const City _defaultCity = City(
    'القاهرة',
    'مصر',
    30.0444,
    31.2357,
    tz: 'Africa/Cairo',
    admin: 'محافظة القاهرة',
  );

  /// المكان المختار: من قاعدة المدن أو من GPS. يرجع القاهرة إن لم يُختر شيء.
  City get city {
    final raw = _prefs.getString('place');
    if (raw != null && raw.isNotEmpty) {
      try {
        return City.fromJson(jsonDecode(raw) as Map<String, dynamic>);
      } catch (_) {}
    }
    final i = _prefs.getInt('cityIndex');
    // ٠ مدينة صالحة: kCities[0] هي القاهرة بنفس إحداثيات الافتراضي.
    if (i != null && i >= 0 && i < kCities.length) return kCities[i];
    return _defaultCity;
  }

  /// هل المستخدم اختار مدينته بنفسه؟ لو لأ، التطبيق بيجرّب موقع الجهاز
  /// زي ما الموقع بيجيب مدينة الزائر.
  bool get cityChosenByUser => _prefs.getBool('cityPicked') ?? false;

  Future<void> setCity(City c, {bool byUser = true}) async {
    await _prefs.setString('place', jsonEncode(c.toJson()));
    if (byUser) await _prefs.setBool('cityPicked', true);
    notifyListeners();
  }

  CalcMethod get calcMethod => CalcMethod.values.firstWhere(
    (m) => m.name == _prefs.getString('calcMethod'),
    orElse: () => CalcMethod.egyptian,
  );
  Madhab get madhab => Madhab.values.firstWhere(
    (m) => m.name == _prefs.getString('madhab'),
    orElse: () => Madhab.shafii,
  );
  Map<String, int> get prayerOffsets {
    final raw = _prefs.getString('prayerOffsets');
    if (raw == null || raw.isEmpty) return {};
    // قيمة تالفة في التخزين ما تمنعش التطبيق من الإقلاع: بنقرا بحذر وبنرجّع
    // الفاضي لو القيمة مش JSON سليم.
    try {
      final decoded = jsonDecode(raw);
      if (decoded is! Map) return {};
      final out = <String, int>{};
      decoded.forEach((k, v) {
        if (v is num) out['$k'] = v.toInt();
      });
      return out;
    } catch (_) {
      return {};
    }
  }

  void _applyPrayerSettings() {
    PrayerSettings.method = calcMethod;
    PrayerSettings.madhab = madhab;
    PrayerSettings.offsets = prayerOffsets;
  }

  Future<void> setCalcMethod(CalcMethod m) async {
    await _prefs.setString('calcMethod', m.name);
    _applyPrayerSettings();
    notifyListeners();
  }

  Future<void> setMadhab(Madhab m) async {
    await _prefs.setString('madhab', m.name);
    _applyPrayerSettings();
    notifyListeners();
  }

  Future<void> setPrayerOffset(String key, int minutes) async {
    final map = {...prayerOffsets, key: minutes.clamp(-30, 30)};
    await _prefs.setString('prayerOffsets', jsonEncode(map));
    _applyPrayerSettings();
    notifyListeners();
  }

  /// صوت الأذان المختار ('' = الصوت الافتراضي القديم)، وصوت خاص للفجر ('' = نفسه).
  String get adhanId => _prefs.getString('adhanId') ?? '';
  String get fajrAdhanId => _prefs.getString('fajrAdhanId') ?? '';

  Future<void> setAdhan(String id) async {
    await _prefs.setString('adhanId', id);
    notifyListeners();
  }

  /// أذان كل صلاة على حدة. الترتيب: اختيار الصلاة نفسها، ثم صوت الفجر الخاص
  /// (للفجر فقط)، ثم الصوت العام.
  String prayerAdhanId(String key) {
    final own = _prefs.getString('adhan_$key');
    if (own != null && own.isNotEmpty) return own;
    if (key == 'fajr' && fajrAdhanId.isNotEmpty) return fajrAdhanId;
    return adhanId;
  }

  bool hasOwnAdhan(String key) =>
      (_prefs.getString('adhan_$key') ?? '').isNotEmpty;

  Future<void> setPrayerAdhan(String key, String id) async {
    await _prefs.setString('adhan_$key', id);
    notifyListeners();
  }

  /// نمط التنبيه لكل صلاة: full أذان كامل، alert تنبيه صوتي مختصر،
  /// silent إشعار بلا صوت (يبقى الإشعار فقط).
  String prayerMode(String key) {
    final m = _prefs.getString('mode_$key');
    return (m == 'alert' || m == 'silent') ? m! : 'full';
  }

  Future<void> setPrayerMode(String key, String mode) async {
    await _prefs.setString('mode_$key', mode);
    notifyListeners();
  }

  /// إشعار قبل الصلاة بالدقائق (٠ = متوقف). للفجر هو «تنبيه قبل الفجر».
  int preMinutes(String key) => (_prefs.getInt('pre_$key') ?? 0).clamp(0, 120);

  Future<void> setPreMinutes(String key, int m) async {
    await _prefs.setInt('pre_$key', m.clamp(0, 120));
    notifyListeners();
  }

  /// تنبيه الاستيقاظ للفجر: منبّه مستقل قبل الفجر بعدد دقائق، لا علاقة له بالأذان.
  bool get wakeOn => _prefs.getBool('wakeOn') ?? false;
  int get wakeMinutes => (_prefs.getInt('wakeMin') ?? 30).clamp(5, 180);

  Future<void> setWake({bool? on, int? minutes}) async {
    if (on != null) await _prefs.setBool('wakeOn', on);
    if (minutes != null) await _prefs.setInt('wakeMin', minutes.clamp(5, 180));
    notifyListeners();
  }

  /// مؤذنون مفضلون (معرّفات).
  List<String> get favMuezzins =>
      _prefs.getStringList('favMuezzins') ?? const [];

  Future<void> toggleFavMuezzin(String id) async {
    final l = [...favMuezzins];
    l.contains(id) ? l.remove(id) : l.add(id);
    await _prefs.setStringList('favMuezzins', l);
    notifyListeners();
  }

  Future<void> setFajrAdhan(String id) async {
    await _prefs.setString('fajrAdhanId', id);
    notifyListeners();
  }

  // ---- worship: city, adhkar progress ----
  int get cityIndex => _prefs.getInt('cityIndex') ?? 0;

  Future<void> setCityIndex(int i) async {
    await _prefs.setInt('cityIndex', i);
    // [city] بتفضّل 'place' على 'cityIndex'، فلو ما كتبناهوش هنا الاختيار
    // الجديد ما كانش هيظهر خالص.
    if (i >= 0 && i < kCities.length) {
      await _prefs.setString('place', jsonEncode(kCities[i].toJson()));
    } else {
      await _prefs.remove('place');
    }
    notifyListeners();
  }

  Map<String, int> get dhikrProgress {
    final raw = _prefs.getString('dhikrProgress');
    if (raw == null || raw.isEmpty) return {};
    try {
      final decoded = jsonDecode(raw);
      if (decoded is! Map) return {};
      final out = <String, int>{};
      decoded.forEach((k, v) {
        if (v is num) out['$k'] = v.toInt();
      });
      return out;
    } catch (_) {
      return {};
    }
  }

  int dhikrCount(int catId, int index) => dhikrProgress['$catId:$index'] ?? 0;

  Future<void> bumpDhikr(int catId, int index, int target) async {
    final map = dhikrProgress;
    final key = '$catId:$index';
    final next = (map[key] ?? 0) + 1;
    map[key] = next > target ? target : next;
    await _prefs.setString('dhikrProgress', jsonEncode(map));
    notifyListeners();
  }

  Future<void> resetDhikrCategory(int catId) async {
    final map = dhikrProgress..removeWhere((k, v) => k.startsWith('$catId:'));
    await _prefs.setString('dhikrProgress', jsonEncode(map));
    notifyListeners();
  }

  // ---- khatm (reading the whole Quran on a plan) ----
  String? get khatmStart => _prefs.getString('khatmStart');
  int get khatmDays => _prefs.getInt('khatmDays') ?? 0;
  bool get khatmActive => khatmStart != null && khatmDays > 0;

  List<int> get khatmDone =>
      (_prefs.getStringList('khatmDone') ?? const <String>[])
          .map(int.tryParse)
          .whereType<int>()
          .toList();

  int get khatmDayIndex {
    final start = DateTime.tryParse(khatmStart ?? '');
    if (start == null) return 0;
    final today = DateTime.now();
    return DateTime(
      today.year,
      today.month,
      today.day,
    ).difference(DateTime(start.year, start.month, start.day)).inDays;
  }

  // ---- khatm: تعلّم الأجزاء (٣٠) ويُحسب منها تقدّم السور ----
  Set<int> get khatmJuzDone =>
      (_prefs.getStringList('khatmJuz') ?? const <String>[])
          .map(int.tryParse)
          .whereType<int>()
          .toSet();

  Future<void> toggleKhatmJuz(int juz) async {
    final done = khatmJuzDone;
    if (!done.remove(juz)) done.add(juz);
    await _prefs.setStringList(
      'khatmJuz',
      done.map((e) => e.toString()).toList(),
    );
    notifyListeners();
  }

  Future<void> clearKhatmJuz() async {
    await _prefs.setStringList('khatmJuz', const <String>[]);
    notifyListeners();
  }

  Future<void> startKhatm(int days) async {
    final now = DateTime.now();
    await _prefs.setString(
      'khatmStart',
      DateTime(now.year, now.month, now.day).toIso8601String(),
    );
    await _prefs.setInt('khatmDays', days);
    await _prefs.setStringList('khatmDone', const <String>[]);
    await _prefs.setStringList('khatmJuz', const <String>[]);
    notifyListeners();
  }

  Future<void> clearKhatm() async {
    await _prefs.remove('khatmStart');
    await _prefs.remove('khatmDays');
    await _prefs.remove('khatmDone');
    await _prefs.remove('khatmJuz');
    notifyListeners();
  }

  // ---- khatm reminder ----
  bool get khatmRemind => _prefs.getBool('khatmRemind') ?? true;

  Future<void> setKhatmRemind(bool on) async {
    await _prefs.setBool('khatmRemind', on);
    notifyListeners();
  }

  String get khatmTime => _prefs.getString('khatmTime') ?? '20:00';

  Future<void> setKhatmTime(String value) async {
    await _prefs.setString('khatmTime', value);
    notifyListeners();
  }

  String? get khatmNaggedFor => _prefs.getString('khatmNaggedFor');

  Future<void> markKhatmNagged(String dayKey) async {
    await _prefs.setString('khatmNaggedFor', dayKey);
  }

  /// Days of the plan that are already behind us and were never ticked off.
  int get khatmMissed {
    if (!khatmActive) return 0;
    final done = khatmDone.toSet();
    final upto = khatmDayIndex.clamp(0, khatmDays);
    var missed = 0;
    for (var i = 0; i < upto; i++) {
      if (!done.contains(i)) missed++;
    }
    return missed;
  }

  Future<void> toggleKhatmDay(int index) async {
    final done = khatmDone.toSet();
    if (!done.remove(index)) done.add(index);
    await _prefs.setStringList(
      'khatmDone',
      done.map((e) => e.toString()).toList(),
    );
    notifyListeners();
  }

  // ---- daily wird ----
  Map<String, dynamic> get wirdCfg {
    final raw = _prefs.getString('wirdCfg');
    if (raw == null || raw.isEmpty)
      return {'pages': 1, 'am': true, 'ae': true, 'book': false};
    try {
      return jsonDecode(raw) as Map<String, dynamic>;
    } catch (_) {
      return {'pages': 1, 'am': true, 'ae': true, 'book': false};
    }
  }

  Future<void> setWirdCfg(Map<String, dynamic> cfg) async {
    await _prefs.setString('wirdCfg', jsonEncode(cfg));
    notifyListeners();
  }

  Set<String> wirdDone(String day) =>
      (_prefs.getStringList('wird_$day') ?? const <String>[]).toSet();

  Future<void> toggleWird(String day, String key) async {
    final set = wirdDone(day);
    if (!set.remove(key)) set.add(key);
    await _prefs.setStringList('wird_$day', set.toList());
    notifyListeners();
  }

  // ---- journal (my notebook) ----
  List<Map<String, dynamic>> get journalEntries {
    final raw = _prefs.getString('journal');
    if (raw == null || raw.isEmpty) return [];
    try {
      return (jsonDecode(raw) as List).cast<Map<String, dynamic>>();
    } catch (_) {
      return [];
    }
  }

  Future<void> addJournal(String type, String source, String text) async {
    final list = journalEntries
      ..insert(0, {
        'type': type,
        'src': source,
        'text': text,
        'at': DateTime.now().toIso8601String(),
      });
    await _prefs.setString('journal', jsonEncode(list));
    notifyListeners();
  }

  Future<void> removeJournal(int index) async {
    final list = journalEntries;
    if (index < 0 || index >= list.length) return;
    list.removeAt(index);
    await _prefs.setString('journal', jsonEncode(list));
    notifyListeners();
  }

  // ---- shelf ----
  Set<String> get shelfIds =>
      (_prefs.getStringList('shelf') ?? const <String>[]).toSet();

  bool onShelf(String id) => shelfIds.contains(id);

  Future<void> toggleShelf(String id) async {
    final set = shelfIds;
    if (!set.remove(id)) set.add(id);
    await _prefs.setStringList('shelf', set.toList());
    notifyListeners();
  }
}

class AppScope extends InheritedNotifier<AppState> {
  const AppScope({super.key, required AppState state, required super.child})
    : super(notifier: state);

  static AppState of(BuildContext context) {
    final state = context.dependOnInheritedWidgetOfExactType<AppScope>()?.notifier;
    if (state == null) {
      throw FlutterError(
        'AppScope.of() اتنادت من ويدجت مش جوه AppScope.',
      );
    }
    return state;
  }

  /// نسخة مش بتراقب: بترجّع null لو مفيش AppScope فوق الشاشة.
  static AppState? maybeOf(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<AppScope>()?.notifier;
}
