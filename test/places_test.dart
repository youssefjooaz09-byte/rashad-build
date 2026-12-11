import 'dart:io';

import 'package:basair/data/places.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final repo = PlacesRepo.i;
  setUpAll(() => repo.countries = PlacesRepo.parse(File('assets/data/places.json.xz').readAsBytesSync()));

  test('قاعدة المدن تضم الدول والمدن', () {
    expect(repo.countries.length, greaterThan(200));
    final eg = repo.countries.firstWhere((c) => c.code == 'EG');
    expect(eg.name, 'مصر');
    expect(eg.cities.length, greaterThan(100));
    expect(eg.admins.length, greaterThan(20));
  });

  test('البحث يعمل بالعربية مع تطبيع الهمزات والتاء المربوطة', () {
    final r = repo.search('الاسكندريه');
    expect(r.any((p) => p.country.code == 'EG' && p.tz == 'Africa/Cairo'), isTrue);
    expect(repo.search('القاهره').first.country.code, 'EG');
  });

  test('أقرب مدينة لإحداثيات مكة هي مكة بتوقيت الرياض', () {
    final p = repo.nearest(21.4225, 39.8262)!;
    expect(p.country.code, 'SA');
    expect(p.tz, 'Asia/Riyadh');
  });

  test('كل مدينة لها منطقة زمنية', () {
    for (final c in repo.countries) {
      for (final p in c.cities) {
        expect(p.tz.isNotEmpty, isTrue, reason: p.name);
      }
    }
  });
}
