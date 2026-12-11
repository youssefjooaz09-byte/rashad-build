import 'package:flutter_test/flutter_test.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:basair/data/egypt_reciters.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  SharedPreferences.setMockInitialValues({});

  test('egypt counts: bundled then live', () async {
    await EgyptReciters.i.load();
    final bundled = EgyptReciters.i.list;
    // ignore: avoid_print
    print('BUNDLED reciters=${bundled.length} tracks=${bundled.fold<int>(0, (a, r) => a + r.tracks.length)}');
    await EgyptReciters.i.refresh();
    final live = EgyptReciters.i.list;
    // ignore: avoid_print
    print('LIVE reciters=${live.length} tracks=${live.fold<int>(0, (a, r) => a + r.tracks.length)}');
    final rows = [for (final r in live) (r.name, r.tracks.length)]
      ..sort((a, b) => b.$2.compareTo(a.$2));
    for (final r in rows) {
      // ignore: avoid_print
      print('R ${r.$1} = ${r.$2}');
    }
  }, timeout: const Timeout(Duration(minutes: 2)));
}
