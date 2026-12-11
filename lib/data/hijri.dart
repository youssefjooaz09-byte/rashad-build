import '../core/format.dart';

/// Tabular Islamic calendar conversion (Kuwaiti algorithm).
/// Accurate to ±1 day versus local sighting-based calendars.
class HijriDate {
  const HijriDate(this.year, this.month, this.day);
  final int year;
  final int month;
  final int day;

  static const months = [
    'محرم', 'صفر', 'ربيع الأول', 'ربيع الآخر', 'جمادى الأولى', 'جمادى الآخرة',
    'رجب', 'شعبان', 'رمضان', 'شوال', 'ذو القعدة', 'ذو الحجة',
  ];

  String get monthName => months[month - 1];

  static HijriDate fromGregorian(DateTime g) {
    var day = g.day;
    var month = g.month;
    var year = g.year;
    if (month < 3) {
      year -= 1;
      month += 12;
    }
    final a = (year / 100).floor();
    final b = 2 - a + (a / 4).floor();
    var jd = (365.25 * (year + 4716)).floor() +
        (30.6001 * (month + 1)).floor() +
        day +
        b -
        1524;
    // convert Julian day to Islamic
    final l0 = jd - 1948440 + 10632;
    final n = ((l0 - 1) / 10631).floor();
    var l = l0 - 10631 * n + 354;
    final j = ((10985 - l) / 5316).floor() * ((50 * l) / 17719).floor() +
        (l / 5670).floor() * ((43 * l) / 15238).floor();
    l = l -
        ((30 - j) / 15).floor() * ((17719 * j) / 50).floor() -
        (j / 16).floor() * ((15238 * j) / 43).floor() +
        29;
    final m = ((24 * l) / 709).floor();
    final d = l - ((709 * m) / 24).floor();
    final y = 30 * n + j - 30;
    return HijriDate(y, m, d);
  }

  String get formatted => '${ar(day)} $monthName ${ar(year)} هـ';
}
