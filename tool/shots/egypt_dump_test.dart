import 'dart:convert';
import 'dart:io';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:basair/data/egypt_reciters.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  SharedPreferences.setMockInitialValues({});

  test('dump egypt urls', () async {
    await EgyptReciters.i.load();
    final out = [
      for (final r in EgyptReciters.i.list)
        {
          'name': r.name,
          'note': r.note,
          'tracks': [
            for (final t in r.tracks)
              {'title': t.title, 'url': t.url, 'bytes': t.bytes, 'src': t.source}
          ],
        }
    ];
    File('/tmp/egypt_urls.json').writeAsStringSync(jsonEncode(out));
    // ignore: avoid_print
    print('DUMP reciters=${out.length} files=${out.fold<int>(0, (a, r) => a + (r['tracks'] as List).length)}');
  }, timeout: const Timeout(Duration(minutes: 2)));
}
