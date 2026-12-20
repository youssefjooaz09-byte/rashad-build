// إثبات تنبيه التحديث من الآخر بدون نشر: بنغذّي Updater بملف version.json
// محلي أعلى من النسخة المثبّتة، وبنشوف التنبيه بيطلع بإيه، وبعدين بنجرّب
// زرار التحميل مرة والرابط بيفشل ومرة بينجح.
import 'dart:convert';

import 'package:basair/core/updater.dart';
import 'package:basair/theme/maab_theme.dart';
import 'package:basair/theme/maab_widgets.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:url_launcher_platform_interface/link.dart';
import 'package:url_launcher_platform_interface/url_launcher_platform_interface.dart';

const _localVersionJson = {
  'versionName': '1.1.0',
  'versionCode': 8,
  'sizeBytes': 41943040,
  'notes': 'إصلاح أوقات الصلاة وإضافة البحث الموحّد.',
};

class _FakeLauncher extends UrlLauncherPlatform {
  _FakeLauncher({required this.works});
  final bool works;
  int calls = 0;
  String? lastUrl;

  @override
  LinkDelegate? get linkDelegate => null;

  @override
  Future<bool> canLaunch(String url) async => works;

  @override
  Future<bool> launchUrl(String url, LaunchOptions options) async {
    calls++;
    lastUrl = url;
    return works;
  }
}

void main() {
  setUp(() async {
    PackageInfo.setMockInitialValues(
      appName: 'رشاد',
      packageName: 'com.basair.basair',
      version: '1.0.0',
      buildNumber: '7',
      buildSignature: '',
      installerStore: null,
    );
  });

  test('version.json محلي أعلى من النسخة بيرجّع تحديث بالحجم والملاحظات', () async {
    final client = MockClient((req) async {
      expect(req.url.toString(), kVersionUrl);
      return http.Response(jsonEncode(_localVersionJson), 200,
          headers: {'content-type': 'application/json; charset=utf-8'});
    });
    final info = await Updater.fetchNewer(client: client);
    expect(info, isNotNull);
    expect(info!.version, '1.1.0');
    expect(info.build, 8);
    expect(info.sizeBytes, 41943040);
    expect(info.notes, contains('البحث الموحّد'));
    expect(info.url, kApkUrl);
  });

  test('نسخة مساوية أو أقدم = مفيش تحديث', () async {
    final client = MockClient((_) async => http.Response(
        jsonEncode({..._localVersionJson, 'versionCode': 7}), 200,
        headers: {'content-type': 'application/json; charset=utf-8'}));
    expect(await Updater.fetchNewer(client: client), isNull);
  });

  testWidgets('التنبيه بيعرض النسخة الحالية والجديدة والحجم والملاحظات',
      (tester) async {
    const info = UpdateInfo(
      version: '1.1.0',
      build: 8,
      url: 'https://example.invalid/app.apk',
      notes: 'إصلاح أوقات الصلاة وإضافة البحث الموحّد.',
      sizeBytes: 41943040,
    );
    await tester.pumpWidget(MaterialApp(
      theme: MaabTheme.light(),
      home: Builder(
        builder: (context) => Scaffold(
          body: Center(
            child: ElevatedButton(
              onPressed: () => showMaabUpdatePrompt(context, info),
              child: const Text('افتح'),
            ),
          ),
        ),
      ),
    ));
    await tester.tap(find.text('افتح'));
    await tester.pumpAndSettle();
    expect(find.textContaining('1.1.0'), findsWidgets);
    expect(find.textContaining('1.0.0'), findsWidgets);
    expect(find.textContaining('٤٠'), findsWidgets);
    expect(find.textContaining('البحث الموحّد'), findsWidgets);
  });

  testWidgets('لما الرابط يفشل بيطلع سنيكبار', (tester) async {
    final launcher = _FakeLauncher(works: false);
    UrlLauncherPlatform.instance = launcher;
    const info = UpdateInfo(
      version: '1.1.0',
      build: 8,
      url: 'https://example.invalid/app.apk',
      notes: 'ملاحظات',
      sizeBytes: 1024,
    );
    await tester.pumpWidget(MaterialApp(
      theme: MaabTheme.light(),
      home: Builder(
        builder: (context) => Scaffold(
          body: Center(
            child: ElevatedButton(
              onPressed: () => showMaabUpdatePrompt(context, info),
              child: const Text('افتح'),
            ),
          ),
        ),
      ),
    ));
    await tester.tap(find.text('افتح'));
    await tester.pumpAndSettle();
    await tester.tap(find.textContaining('تحديث الآن'));
    await tester.pumpAndSettle();
    expect(launcher.calls, 1);
    expect(find.textContaining('مقدرناش نفتح رابط التحميل'), findsOneWidget);
  });

  testWidgets('لما الرابط ينجح مفيش سنيكبار', (tester) async {
    final launcher = _FakeLauncher(works: true);
    UrlLauncherPlatform.instance = launcher;
    const info = UpdateInfo(
      version: '1.1.0',
      build: 8,
      url: 'https://example.invalid/app.apk',
      notes: 'ملاحظات',
      sizeBytes: 1024,
    );
    await tester.pumpWidget(MaterialApp(
      theme: MaabTheme.light(),
      home: Builder(
        builder: (context) => Scaffold(
          body: Center(
            child: ElevatedButton(
              onPressed: () => showMaabUpdatePrompt(context, info),
              child: const Text('افتح'),
            ),
          ),
        ),
      ),
    ));
    await tester.tap(find.text('افتح'));
    await tester.pumpAndSettle();
    await tester.tap(find.textContaining('تحديث الآن'));
    await tester.pumpAndSettle();
    expect(launcher.calls, 1);
    expect(launcher.lastUrl, 'https://example.invalid/app.apk');
    expect(find.textContaining('مقدرناش نفتح رابط التحميل'), findsNothing);
  });
}
