import 'package:flutter_test/flutter_test.dart';
import 'package:flutter/services.dart';
import 'package:basair/data/reciters_repo.dart';
import 'package:basair/data/egypt_reciters.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  test('audio sources per surah', () async {
    await RecitersRepo.i.load();
    await EgyptReciters.i.load();
    for (final s in [1, 2, 18, 36, 55, 67, 78, 112, 114]) {
      final main = RecitersRepo.i.list.where((r) => r.streamable && r.hasSurah(s)).length;
      final eg = EgyptReciters.i.list
          .where((e) => e.tracks.any((t) => t.sn == s && !t.partial))
          .length;
      // ignore: avoid_print
      print('surah $s -> $main main + $eg egypt = ${main + eg}');
    }
    // ignore: avoid_print
    print('main reciters: ${RecitersRepo.i.list.length}, egypt: ${EgyptReciters.i.list.length}');
  });
}
