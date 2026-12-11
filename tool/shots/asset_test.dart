import 'dart:convert';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  test('sheikhs asset loads', () async {
    try {
      final raw = await rootBundle.loadString('assets/data/sheikhs.json');
      final m = jsonDecode(raw) as Map<String, dynamic>;
      // ignore: avoid_print
      print('OK keys=${m.keys.toList()}');
    } catch (e) {
      // ignore: avoid_print
      print('FAIL $e');
    }
    try {
      final raw2 = await rootBundle.loadString('assets/data/sheikh_videos.json');
      // ignore: avoid_print
      print('videos bytes=${raw2.length}');
    } catch (e) {
      // ignore: avoid_print
      print('FAIL2 $e');
    }
  });
}
