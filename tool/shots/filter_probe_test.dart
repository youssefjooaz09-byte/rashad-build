import 'dart:io';
import 'package:flutter_test/flutter_test.dart';
import 'package:basair/data/egypt_reciters.dart';

void main() {
  test('filter probe', () {
    final raw = File('assets/data/egypt_reciters.json').readAsStringSync();
    final all = EgyptReciters.parse(raw);
    final want = ['محمد عمران', 'محمود محمد رمضان', 'حمدي الزامل', 'شعبان الصياد'];
    for (final r in all) {
      if (!want.contains(r.name)) continue;
      // ignore: avoid_print
      print('== ${r.name} (${r.tracks.length})');
      for (final t in r.tracks.take(6)) {
        // ignore: avoid_print
        print('   RAW: ${t.title}');
        // ignore: avoid_print
        print('   OUT: ${t.displayTitle}  ||  ${t.details}');
      }
    }
  });
}
