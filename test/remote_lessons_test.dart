import 'package:basair/data/remote_lessons.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('parses a sheikh file (name, series, videos) and skips broken rows', () {
    final p = RemoteLessons.parseSheikh(
        'window.SH_X={"name":"الشيخ","u":"https://y","series":[{"id":"P1","t":"سلسلة","v":[{"v":"abc","t":"درس"},{"v":"","t":"x"},{"t":"no id"}]},{"id":"P2","t":"فارغة","v":[]}]};');
    expect(p, isNotNull);
    expect(p!.$1, 'الشيخ');
    expect(p.$2.length, 1);
    expect(p.$2.first.videos.single.id, 'abc');
    expect(RemoteLessons.parseSheikh('window.X=[1]'), isNull);
  });

  test('parses an "other videos" chunk array', () {
    final v = RemoteLessons.parseVideos([
      {'v': 'a', 't': 'ت'},
      {'v': 'b'},
      5,
    ]);
    expect(v.map((e) => e.id), ['a']);
  });
}
