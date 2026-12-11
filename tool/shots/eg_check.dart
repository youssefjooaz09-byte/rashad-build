import 'dart:io';
import 'package:basair/data/egypt_reciters.dart';

void main() {
  final raw = File('assets/data/egypt_reciters.json').readAsStringSync();
  final list = EgyptReciters.parse(raw);
  for (final r in list) {
    for (final t in r.tracks) {
      if (!t.isRecitation) {
        // ignore: avoid_print
        print('${r.name} | ${t.displayTitle} | RAW: ${t.title}');
      }
    }
  }
}
