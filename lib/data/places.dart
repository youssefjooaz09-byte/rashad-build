import 'dart:convert';
import 'dart:math' as math;

import 'package:flutter/services.dart';
import '../core/xz.dart';

import 'prayer_times.dart';

class PlaceCountry {
  PlaceCountry(this.code, this.name, this.admins, this.cities);
  final String code;
  final String name;
  final List<String> admins;
  final List<Place> cities;
}

class Place {
  Place(this.name, this.lat, this.lon, this.tz, this.admin, this.pop, this.country);
  final String name;
  final double lat;
  final double lon;
  final String tz;
  final int admin;
  final int pop;
  final PlaceCountry country;

  String get adminName => country.admins[admin];

  City toCity() => City(name, country.name, lat, lon, tz: tz, admin: adminName);
}

/// قاعدة المدن: GeoNames (cities15000، CC BY 4.0) وأسماء الدول من CLDR،
/// مجمّعة في أصل واحد مضغوط داخل التطبيق، وتعمل بدون إنترنت.
class PlacesRepo {
  PlacesRepo._();
  static final PlacesRepo i = PlacesRepo._();

  List<PlaceCountry> countries = const [];
  bool get loaded => countries.isNotEmpty;

  Future<void> load() async {
    if (loaded) return;
    final bytes = (await rootBundle.load('assets/data/places.json.xz')).buffer.asUint8List();
    countries = parse(bytes);
  }

  static List<PlaceCountry> parse(List<int> gz) {
    final raw = jsonDecode(utf8.decode(unxz(gz))) as List;
    final out = <PlaceCountry>[];
    for (final c in raw) {
      final admins = [for (final a in (c[2] as List)) a as String];
      final country = PlaceCountry(c[0] as String, c[1] as String, admins, []);
      for (final p in (c[3] as List)) {
        country.cities.add(Place(p[0] as String, (p[1] as num).toDouble(), (p[2] as num).toDouble(), p[3] as String,
            p[4] as int, p[5] as int, country));
      }
      out.add(country);
    }
    return out;
  }

  static String _norm(String s) => s
      .replaceAll(RegExp('[\u064B-\u0652\u0640]'), '')
      .replaceAll(RegExp('[أإآ]'), 'ا')
      .replaceAll('ة', 'ه')
      .replaceAll('ى', 'ي')
      .toLowerCase();

  /// بحث بالاسم (عربي أو لاتيني) في كل الدول، الأكبر سكانًا أولًا.
  List<Place> search(String q, {int limit = 60}) {
    final n = _norm(q.trim());
    if (n.length < 2) return const [];
    final hits = <Place>[];
    for (final c in countries) {
      for (final p in c.cities) {
        if (_norm(p.name).contains(n)) hits.add(p);
      }
    }
    hits.sort((a, b) => b.pop.compareTo(a.pop));
    return hits.take(limit).toList();
  }

  /// أقرب مدينة في القاعدة لإحداثيات معينة (للمنطقة الزمنية والاسم).
  Place? nearest(double lat, double lon) {
    Place? best;
    var bestD = double.infinity;
    for (final c in countries) {
      for (final p in c.cities) {
        final d = _dist(lat, lon, p.lat, p.lon);
        if (d < bestD) {
          bestD = d;
          best = p;
        }
      }
    }
    return best;
  }

  static double _dist(double la1, double lo1, double la2, double lo2) {
    final r = math.pi / 180;
    final dLa = (la2 - la1) * r;
    final dLo = (lo2 - lo1) * r;
    final a = math.pow(math.sin(dLa / 2), 2) + math.cos(la1 * r) * math.cos(la2 * r) * math.pow(math.sin(dLo / 2), 2);
    return 2 * 6371 * math.asin(math.sqrt(a.toDouble()));
  }
}
