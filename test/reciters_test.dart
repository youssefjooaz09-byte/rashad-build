import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

import 'package:basair/data/reciters_repo.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('قرّاء الأرشيف بيتشغّلوا واسم ملف الزلزلة بيتظبط', () async {
    await RecitersRepo.i.load();
    final kaseb = RecitersRepo.i.byKey('ahmed-kaseb');
    expect(kaseb.streamable, isTrue);
    expect(kaseb.urlFor(1), 'https://archive.org/download/Ahmad-Kaseb/001.mp3');
    expect(kaseb.urlFor(99), 'https://archive.org/download/Ahmad-Kaseb/99.mp3');
    expect(kaseb.hasSurah(114), isTrue);
  });

  test('القوائم فيها السور الموجودة بس', () async {
    await RecitersRepo.i.load();
    final husan = RecitersRepo.i.byKey('muhammad-abdul-aziz-hassan');
    expect(husan.hasSurah(70), isFalse);
    expect(husan.available.length, 113);
  });

  test('مفيش أي مصدر بيروح لسيرفر islamweb', () async {
    await RecitersRepo.i.load();
    for (final r in RecitersRepo.i.list) {
      expect(r.server.contains('islamweb'), isFalse, reason: r.key);
      expect(r.server.contains('azurefd'), isFalse, reason: r.key);
      expect(r.key.endsWith('-mujawwad') && r.server.contains('quran-'), isFalse, reason: r.key);
    }
    expect(RecitersRepo.i.byKeyOrNull('muhammad-abdul-aziz-hassan-mujawwad'), isNull);
    expect(RecitersRepo.i.byKeyOrNull('shahat-anwar-mujawwad'), isNull);
    expect(RecitersRepo.i.byKeyOrNull('mohamed-el-halbaoui-mujawwad'), isNull);
    // القرّاء التلاتة فضلوا في التطبيق بالمرتل بس.
    expect(RecitersRepo.i.byKey('shahat-anwar').available.length, 114);
    expect(RecitersRepo.i.byKey('mohamed-el-halbaoui').available.length, 114);
    expect(RecitersRepo.i.byKey('muhammad-abdul-aziz-hassan').available.length, 113);
  });

  test('القرّاء الجدد من الأرشيف: سور موجودة بس', () async {
    await RecitersRepo.i.load();
    final harak = RecitersRepo.i.byKey('abdel-nasser-harak');
    expect(harak.available, [2, 10, 11, 12, 21, 82]);
    expect(harak.urlFor(11), startsWith('https://archive.org/download/20191116_20191116_1307/'));

    final hazin = RecitersRepo.i.byKey('ali-hazeen');
    expect(hazin.available, [3, 17, 18, 28, 31, 32, 52, 89, 90, 91, 92, 93, 94, 95]);
    expect(hazin.urlFor(52), 'https://archive.org/download/yoly314_565656833yahoo_117/052.mp3');
    expect(hazin.urlFor(3), 'https://archive.org/download/yoly314_565656833yahoo_117/117.mp3');

    // البهتيمي: ملفات أرشيفه انضافت جنب مصدره القديم، والرابط الكامل بيتاخد زي ما هو.
    final bahtimi = RecitersRepo.i.byKey('bahtimi');
    expect(bahtimi.hasSurah(18), isTrue);
    expect(bahtimi.hasSurah(86), isTrue);
    expect(bahtimi.urlFor(18), startsWith('https://archive.org/download/20240303_20240303_2247/'));
    expect(bahtimi.urlFor(86), startsWith('https://media.way2quran.com/'));
  });

  test('قسم الابتهالات مفيهوش قرّاء قرآن اتشالوا', () async {
    final raw = await File('assets/data/ibtihalat.json').readAsString();
    for (final gone in ['bahtimi', 'harak', 'tarouti', 'hazin', 'yunis']) {
      expect(raw.contains('"id": "$gone"'), isFalse, reason: gone);
    }
  });

  test('متولي بقى قابل للتشغيل', () async {
    await RecitersRepo.i.load();
    final m = RecitersRepo.i.byKey('alsayed-metwally');
    expect(m.streamable, isTrue);
    expect(m.urlFor(1), 'https://archive.org/download/Sayyid-Mutauli/001.mp3');
  });
}
