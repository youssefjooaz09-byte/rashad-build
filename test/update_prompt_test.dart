import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:basair/theme/maab_widgets.dart' show MaabUpdatePrompt;
import 'package:basair/core/updater.dart';

http.Response _version(int code, String name) => http.Response.bytes(
  utf8.encode(
    jsonEncode({
      'versionName': name,
      'versionCode': code,
      'sizeBytes': 1234,
      'downloadUrl':
          'https://youssefjooaz09-byte.github.io/basair/basair-latest.apk',
    }),
  ),
  200,
  headers: {'content-type': 'application/json; charset=utf-8'},
);

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
    PackageInfo.setMockInitialValues(
      appName: 'رشاد',
      packageName: 'com.basair.basair',
      version: '1.16.24',
      buildNumber: '74',
      buildSignature: '',
    );
  });

  test('نسخة أحدث على الموقع → تنبيه بالتحديث', () async {
    final info = await Updater.fetchNewer(
      client: MockClient((_) async => _version(75, '1.16.25')),
    );
    expect(info, isNotNull);
    expect(info!.build, 75);
    expect(info.version, '1.16.25');
  });

  test('نفس النسخة المثبتة → مفيش تنبيه', () async {
    final info = await Updater.fetchNewer(
      client: MockClient((_) async => _version(74, '1.16.24')),
    );
    expect(info, isNull);
  });

  test('نسخة أقدم على الموقع → مفيش تنبيه', () async {
    final info = await Updater.fetchNewer(
      client: MockClient((_) async => _version(73, '1.16.23')),
    );
    expect(info, isNull);
  });

  test('من غير نت → الفحص بيصمت ومفيش خطأ', () async {
    final info = await Updater.checkDaily(
      force: true,
      client: MockClient((_) async => throw const SocketishError()),
    );
    expect(info, isNull);
  });

  test('سيرفر بيرجّع خطأ → مفيش تنبيه ومفيش استثناء', () async {
    final info = await Updater.checkDaily(
      force: true,
      client: MockClient((_) async => http.Response('nope', 503)),
    );
    expect(info, isNull);
  });

  test('فحص فاشل ما بيتسجّلش كفحص ناجح', () async {
    final r = await Updater.checkNow(
      client: MockClient((_) async => http.Response('down', 503)),
    );
    expect(r.result, UpdateCheckResult.failed);
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getInt('update_checked_at'), isNull);
  });

  test('فحص ناجح بيسدّ الفحص التلقائي لمدة ساعة', () async {
    var calls = 0;
    final client = MockClient((_) async {
      calls++;
      return _version(74, '1.16.24'); // نفس المثبّت: مفيش تحديث
    });
    expect(await Updater.checkDaily(client: client), isNull);
    expect(calls, 1);
    // تاني فورًا: ما بيبعتش طلب جديد لأن آخر فحص ناجح لسه قريب.
    expect(await Updater.checkDaily(client: client), isNull);
    expect(calls, 1);
    // لكن الفحص اليدوي بيشتغل دايمًا.
    final r = await Updater.checkNow(client: client);
    expect(r.result, UpdateCheckResult.upToDate);
    expect(calls, 2);
  });

  test('فحص فاشل ما بيسدّش المحاولة الجاية بعد ٥ دقايق', () async {
    var calls = 0;
    final client = MockClient((_) async {
      calls++;
      return http.Response('down', 503);
    });
    expect(await Updater.checkDaily(client: client), isNull);
    expect(calls, 1);
    // فورًا بعد الفشل: مفيش محاولة جديدة (توفير للشبكة).
    expect(await Updater.checkDaily(client: client), isNull);
    expect(calls, 1);
    // لو النت رجع بعد ٥ دقايق، الفحص بيحاول تاني بدل ما يستنى يوم.
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt(
      'update_attempt_at',
      DateTime.now()
          .subtract(const Duration(minutes: 6))
          .millisecondsSinceEpoch,
    );
    await Updater.checkDaily(client: client);
    expect(calls, 2);
  });

  test('التنبيه بيظهر مرة واحدة لكل رقم نسخة', () async {
    expect(await Updater.promptedBefore(75), isFalse);
    await Updater.markPrompted(75);
    expect(await Updater.promptedBefore(75), isTrue);
    // نسخة أحدث من اللي اتسأل عنها → تنبيه تاني مسموح.
    expect(await Updater.promptedBefore(76), isFalse);
  });

  testWidgets('التنبيه فيه زرارين: تنزيل أو لاحقًا', (tester) async {
    var downloaded = 0;
    var later = 0;
    const info = UpdateInfo(version: '1.16.25', build: 75, url: kApkUrl);
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: MaabUpdatePrompt(
            info: info,
            onDownload: () => downloaded++,
            onLater: () => later++,
          ),
        ),
      ),
    );
    expect(find.text('نسخة جديدة من رشاد'), findsOneWidget);
    expect(find.textContaining('1.16.25'), findsOneWidget);
    await tester.tap(find.text('نزّل التحديث'));
    await tester.pump();
    expect(downloaded, 1);
    expect(later, 0);
    await tester.tap(find.text('لاحقًا'));
    await tester.pump();
    expect(later, 1);
  });
}

/// خطأ شبكة بسيط: الفحص لازم يبتلعه.
class SocketishError implements Exception {
  const SocketishError();
}
