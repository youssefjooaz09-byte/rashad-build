import 'dart:math' as math;

import 'package:timezone/data/latest_all.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;

class City {
  const City(this.name, this.country, this.lat, this.lon, {this.tz, this.admin = ''});
  final String name;
  final String country;
  final double lat;
  final double lon;

  /// معرّف المنطقة الزمنية IANA (مثل Africa/Cairo). null = توقيت الجهاز.
  final String? tz;

  /// المحافظة / الولاية.
  final String admin;

  Map<String, dynamic> toJson() => {'n': name, 'c': country, 'la': lat, 'lo': lon, 'tz': tz, 'a': admin};
  factory City.fromJson(Map<String, dynamic> j) => City(
        j['n'] as String,
        j['c'] as String,
        (j['la'] as num).toDouble(),
        (j['lo'] as num).toDouble(),
        tz: j['tz'] as String?,
        admin: (j['a'] as String?) ?? '',
      );
}

/// طرق الحساب (زوايا الفجر والعشاء). العشاء قد يكون بعدد دقائق ثابت بعد المغرب.
enum CalcMethod {
  egyptian('الهيئة المصرية العامة للمساحة', 19.5, 17.5),
  mwl('رابطة العالم الإسلامي', 18, 17),
  isna('أمريكا الشمالية (ISNA)', 15, 15),
  karachi('جامعة العلوم الإسلامية بكراتشي', 18, 18),
  ummAlQura('أم القرى (مكة المكرمة)', 18.5, 0, ishaMinutes: 90),
  kuwait('الكويت', 18, 17.5),
  qatar('قطر', 18, 0, ishaMinutes: 90),
  singapore('سنغافورة', 20, 18),
  turkey('رئاسة الشؤون الدينية التركية', 18, 17, tune: {'sunrise': -7, 'dhuhr': 5, 'asr': 4, 'maghrib': 7}),
  dubai('دبي', 18.2, 18.2, tune: {'dhuhr': 3, 'maghrib': 3});

  const CalcMethod(this.label, this.fajr, this.isha, {this.ishaMinutes = 0, this.tune = const {}});
  final String label;
  final double fajr;
  final double isha;
  final int ishaMinutes;

  /// تعديلات الجهة الرسمية بالدقائق (كما تعتمدها AlAdhan لهذه الطريقة).
  final Map<String, int> tune;
}

enum Madhab {
  shafii('الجمهور (الشافعي والمالكي والحنبلي): ظل الشيء مثله', 1),
  hanafi('الحنفي: ظل الشيء مثليه', 2);

  const Madhab(this.label, this.factor);
  final String label;
  final int factor;
}

/// الإعدادات الحالية (يحدّثها AppState عند التحميل والتغيير).
class PrayerSettings {
  static CalcMethod method = CalcMethod.egyptian;
  static Madhab madhab = Madhab.shafii;

  /// تعديل بالدقائق لكل صلاة (fajr, sunrise, dhuhr, asr, maghrib, isha).
  static Map<String, int> offsets = const {};
}

const kCities = <City>[
  City('القاهرة', 'مصر', 30.0444, 31.2357),
  City('الإسكندرية', 'مصر', 31.2001, 29.9187),
  City('الجيزة', 'مصر', 30.0131, 31.2089),
  City('المنصورة', 'مصر', 31.0409, 31.3785),
  City('أسيوط', 'مصر', 27.1809, 31.1837),
  City('أسوان', 'مصر', 24.0889, 32.8998),
  City('بني سويف', 'مصر', 29.0661, 31.0994),
  City('المنيا', 'مصر', 28.1099, 30.7503),
  City('طنطا', 'مصر', 30.7885, 31.0019),
  City('بورسعيد', 'مصر', 31.2653, 32.3019),
  City('مكة المكرمة', 'السعودية', 21.4225, 39.8262),
  City('المدينة المنورة', 'السعودية', 24.4686, 39.6142),
  City('الرياض', 'السعودية', 24.7136, 46.6753),
  City('جدة', 'السعودية', 21.4858, 39.1925),
  City('الدمام', 'السعودية', 26.4207, 50.0888),
  City('دبي', 'الإمارات', 25.2048, 55.2708),
  City('أبوظبي', 'الإمارات', 24.4539, 54.3773),
  City('الدوحة', 'قطر', 25.2854, 51.5310),
  City('الكويت', 'الكويت', 29.3759, 47.9774),
  City('المنامة', 'البحرين', 26.2285, 50.5860),
  City('مسقط', 'عمان', 23.5880, 58.3829),
  City('صنعاء', 'اليمن', 15.3694, 44.1910),
  City('عمّان', 'الأردن', 31.9454, 35.9284),
  City('القدس', 'فلسطين', 31.7683, 35.2137),
  City('غزة', 'فلسطين', 31.5017, 34.4668),
  City('بيروت', 'لبنان', 33.8938, 35.5018),
  City('دمشق', 'سوريا', 33.5138, 36.2765),
  City('بغداد', 'العراق', 33.3152, 44.3661),
  City('الخرطوم', 'السودان', 15.5007, 32.5599),
  City('طرابلس', 'ليبيا', 32.8872, 13.1913),
  City('تونس', 'تونس', 36.8065, 10.1815),
  City('الجزائر', 'الجزائر', 36.7538, 3.0588),
  City('الرباط', 'المغرب', 34.0209, -6.8416),
  City('الدار البيضاء', 'المغرب', 33.5731, -7.5898),
  City('نواكشوط', 'موريتانيا', 18.0735, -15.9582),
  City('مقديشو', 'الصومال', 2.0469, 45.3182),
  City('إستانبول', 'تركيا', 41.0082, 28.9784),
  City('لندن', 'بريطانيا', 51.5074, -0.1278),
  City('باريس', 'فرنسا', 48.8566, 2.3522),
  City('برلين', 'ألمانيا', 52.5200, 13.4050),
  City('نيويورك', 'أمريكا', 40.7128, -74.0060),
  City('تورونتو', 'كندا', 43.6532, -79.3832),
];

/// Prayer times computed on the device (no network).
/// Method: Egyptian General Authority of Survey — Fajr 19.5°, Isha 17.5°,
/// Asr with shadow factor 1 (Shafi'i). Same angles the site uses via AlAdhan.
class PrayerTimes {
  PrayerTimes({
    required this.fajr,
    required this.sunrise,
    required this.dhuhr,
    required this.asr,
    required this.maghrib,
    required this.isha,
  });

  final DateTime fajr;
  final DateTime sunrise;
  final DateTime dhuhr;
  final DateTime asr;
  final DateTime maghrib;
  final DateTime isha;

  static const sunriseAngle = 0.833;

  static bool _tzReady = false;

  static tz.Location? _location(String? id) {
    if (id == null) return null;
    if (!_tzReady) {
      try {
        tzdata.initializeTimeZones();
      } catch (_) {}
      _tzReady = true;
    }
    try {
      return tz.getLocation(id);
    } catch (_) {
      return null;
    }
  }

  /// مواقيت يوم [date] (تاريخ التقويم في مدينة [city]) بتوقيت مدينتها،
  /// مع التوقيت الصيفي. بدون [city.tz] تُعرض بتوقيت الجهاز.
  static PrayerTimes forDate(DateTime date, City city, {CalcMethod? method, Madhab? madhab}) {
    final m = method ?? PrayerSettings.method;
    final mh = madhab ?? PrayerSettings.madhab;
    final d = DateTime(date.year, date.month, date.day);
    final jd = _julian(d.year, d.month, d.day);
    final t = jd - 2451545.0;
    final g = _rad(357.529 + 0.98560028 * t);
    final q = (280.459 + 0.98564736 * t) % 360;
    final l = _rad(q + 1.915 * math.sin(g) + 0.020 * math.sin(2 * g));
    final e = _rad(23.439 - 0.00000036 * t);
    final ra = (math.atan2(math.cos(e) * math.sin(l), math.cos(l)) / (2 * math.pi) * 24) % 24;
    final decl = math.asin(math.sin(e) * math.sin(l));
    var eqT = q / 15 - ra;
    if (eqT > 12) eqT -= 24;
    if (eqT < -12) eqT += 24;

    final lat = _rad(city.lat);
    final noon = 12 + (-city.lon / 15) - eqT; // الظهر الشمسي بتوقيت UTC (ساعات)

    double hourAngle(double altitude) {
      final alt = _rad(altitude);
      final cosH = (math.sin(alt) - math.sin(lat) * math.sin(decl)) / (math.cos(lat) * math.cos(decl));
      if (cosH.isNaN || cosH > 1 || cosH < -1) return double.nan;
      return math.acos(cosH) * 180 / math.pi / 15;
    }

    var hSun = hourAngle(-sunriseAngle);
    if (hSun.isNaN) hSun = 6; // نهار/ليل قطبي: تقريب
    final shadow = mh.factor + math.tan((lat - decl).abs());
    final asrAlt = math.atan(1 / shadow) * 180 / math.pi;
    final hAsr = hourAngle(asrAlt);

    // ليل المدينة بالساعات للقاعدة الاحتياطية في العروض العالية.
    final night = 24 - 2 * hSun;
    var hFajr = hourAngle(-m.fajr);
    if (hFajr.isNaN) hFajr = hSun + night * m.fajr / 60;
    double hIsha;
    if (m.ishaMinutes > 0) {
      hIsha = hSun + m.ishaMinutes / 60;
    } else {
      hIsha = hourAngle(-m.isha);
      if (hIsha.isNaN) hIsha = hSun + night * m.isha / 60;
    }

    final loc = _location(city.tz);
    final off = PrayerSettings.offsets;

    DateTime at(String key, double hoursFromNoon, double h) {
      final hours = noon + hoursFromNoon * h + ((off[key] ?? 0) + (m.tune[key] ?? 0)) / 60;
      final utc = DateTime.utc(d.year, d.month, d.day).add(Duration(milliseconds: (hours * 3600 * 1000).round()));
      return loc == null ? utc.toLocal() : tz.TZDateTime.from(utc, loc);
    }

    return PrayerTimes(
      fajr: at('fajr', -1, hFajr),
      sunrise: at('sunrise', -1, hSun),
      dhuhr: at('dhuhr', 0, 0),
      asr: at('asr', 1, hAsr.isNaN ? 3.5 : hAsr),
      maghrib: at('maghrib', 1, hSun),
      isha: at('isha', 1, hIsha),
    );
  }

  static double _rad(double deg) => deg * math.pi / 180;

  static double _julian(int year, int month, int day) {
    if (month <= 2) {
      year -= 1;
      month += 12;
    }
    final a = (year / 100).floor();
    final b = 2 - a + (a / 4).floor();
    return (365.25 * (year + 4716)).floor() +
        (30.6001 * (month + 1)).floor() +
        day +
        b -
        1524.5;
  }

  List<({String name, DateTime time})> get ordered => [
        (name: 'الفجر', time: fajr),
        (name: 'الشروق', time: sunrise),
        (name: 'الظهر', time: dhuhr),
        (name: 'العصر', time: asr),
        (name: 'المغرب', time: maghrib),
        (name: 'العشاء', time: isha),
      ];

  /// الصلاة القادمة بدقة، ومنها فجر الغد محسوبًا فعلًا لا تقريبًا.
  static ({String name, DateTime time}) nextFor(DateTime now, City city) {
    final today = PrayerTimes.forDate(now, city);
    for (final p in today.ordered) {
      if (p.time.isAfter(now)) return p;
    }
    final tomorrow = PrayerTimes.forDate(DateTime(now.year, now.month, now.day + 1), city);
    return (name: 'الفجر', time: tomorrow.fajr);
  }

  ({String name, DateTime time}) next(DateTime now) {
    for (final p in ordered) {
      if (p.time.isAfter(now)) return p;
    }
    return (name: 'الفجر', time: fajr.add(const Duration(days: 1)));
  }

  /// Bearing to the Kaaba in degrees from true north.
  static double qiblaBearing(City city) {
    const kaabaLat = 21.4225;
    const kaabaLon = 39.8262;
    final lat1 = _rad(city.lat);
    final lat2 = _rad(kaabaLat);
    final dLon = _rad(kaabaLon - city.lon);
    final y = math.sin(dLon) * math.cos(lat2);
    final x = math.cos(lat1) * math.sin(lat2) - math.sin(lat1) * math.cos(lat2) * math.cos(dLon);
    var brng = math.atan2(y, x) * 180 / math.pi;
    if (brng < 0) brng += 360;
    return brng;
  }
}
