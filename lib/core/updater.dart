import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:package_info_plus/package_info_plus.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// رقم الإصدار الوحيد يُقرأ من pubspec.yaml (version: الاسم+الرقم).
/// مرجع آخر إصدار منشور هو ملف version.json على الرابط الثابت.
const String kVersionUrl =
    'https://youssefjooaz09-byte.github.io/basair/version.json';

/// رابط التحديث الثابت: نفس المسار دايمًا، وأحدث نسخة هي اللي عليه.
const String kApkUrl =
    'https://youssefjooaz09-byte.github.io/basair/basair-latest.apk';

/// آخر رقم نسخة اتسأل عنه المستخدم، عشان التنبيه يظهر مرة واحدة لكل نسخة.
const String kPromptedCodeKey = 'update_prompted_code';

/// أقل مدة بين فحصين ناجحين. الفحص بقى بيحصل عند الفتح وعند الرجوع للتطبيق،
/// والقفل ده هو اللي بيمنعه يبقى كل ثانية.
const int kUpdateMinMinutes = 60;

/// أقل مدة بين محاولتين لما المحاولة تفشل (نت مقطوع مثلًا)، عشان ما نضربش
/// السيرفر كل ما المستخدم يرجّع التطبيق وهو أونلاين.
const int kUpdateRetryMinutes = 5;

/// نتيجة الفحص لما المستخدم بيطلبه بنفسه من الإعدادات.
enum UpdateCheckResult { newer, upToDate, failed }

class UpdateInfo {
  const UpdateInfo({
    required this.version,
    required this.build,
    required this.url,
    this.notes = '',
    this.sizeBytes = 0,
  });
  final String version;
  final int build;
  final String url;
  final String notes;

  /// حجم ملف الـAPK بالبايت من version.json (٠ لو الملف مش نازّل الحجم).
  final int sizeBytes;
}

class Updater {
  /// «لاحقاً» بتقفل التنبيه للجلسة دي بس: التطبيق بيسأل تاني في كل فتحة
  /// طول ما فيه نسخة أحدث متاحة. مش متخزّنة على الجهاز عن قصد.
  static bool dismissedThisRun = false;

  Updater._();

  static Future<({String name, int code})> installed() async {
    try {
      final p = await PackageInfo.fromPlatform();
      return (name: p.version, code: int.tryParse(p.buildNumber) ?? 0);
    } catch (_) {
      return (name: '', code: 0);
    }
  }

  /// يقرأ version.json ويعيد الإصدار الأحدث إن وُجد. يرمي استثناء عند انقطاع النت أو خطأ الملف.
  static Future<UpdateInfo?> fetchNewer({http.Client? client}) async {
    final res = await (client ?? http.Client())
        .get(Uri.parse(kVersionUrl))
        .timeout(const Duration(seconds: 10));
    // أي رد غير ٢٠٠ = فحص فاشل، مش «مفيش تحديث»: ما يتسجّلش كنجاح.
    if (res.statusCode != 200) {
      throw UpdateCheckError('HTTP ${res.statusCode}');
    }
    final m = jsonDecode(utf8.decode(res.bodyBytes)) as Map<String, dynamic>;
    final build = (m['versionCode'] as num).toInt();
    final cur = await installed();
    if (build <= cur.code) return null;
    final url = (m['downloadUrl'] as String?) ?? kApkUrl;
    // رابط مش https = ملف تحديث مرفوض، مش «مفيش تحديث»: لازم يتسجّل فشل
    // عشان المستخدم يعرف إن الفحص ما اتمّش، وما ينزلش APK من رابط مفتوح.
    if (!url.startsWith('https://')) {
      throw UpdateCheckError('رابط التحديث مش https: $url');
    }
    return UpdateInfo(
      version: m['versionName'] as String,
      build: build,
      url: url,
      notes: (m['notes'] as String?) ?? '',
      sizeBytes: (m['sizeBytes'] as num?)?.toInt() ?? 0,
    );
  }

  /// تحديث اكتشفه الفحص الخلفي ولم يُثبَّت بعد (يُمسح لما يُثبَّت).
  static Future<UpdateInfo?> pending() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.reload();
      final code = prefs.getInt('update_pending_code');
      final url = prefs.getString('update_pending_url');
      final name = prefs.getString('update_pending_name');
      final notes = prefs.getString('update_pending_notes') ?? '';
      if (code == null || url == null || name == null) return null;
      final cur = await installed();
      if (cur.code >= code) {
        // النسخة دي اتثبّتت: نمسح كل حاجة عن التحديث المعلّق، مش الكود بس،
        // وإلا الرابط والاسم والملاحظات يفضلوا معلّقين لنسخة جاية.
        await prefs.remove('update_pending_code');
        await prefs.remove('update_pending_url');
        await prefs.remove('update_pending_name');
        await prefs.remove('update_pending_notes');
        await prefs.remove('update_pending_size');
        return null;
      }
      return UpdateInfo(
        version: name,
        build: code,
        url: url,
        notes: notes,
        sizeBytes: prefs.getInt('update_pending_size') ?? 0,
      );
    } catch (_) {
      return null;
    }
  }

  /// فحص تلقائي: عند فتح التطبيق وعند الرجوع ليه، بحد أقصى مرة كل
  /// [kUpdateMinMinutes]. بيصمت تمامًا عند أي خطأ أو انقطاع نت، والفشل ما
  /// بيتسجّلش كفحص ناجح، فالمحاولة الجاية بتحصل بعد [kUpdateRetryMinutes].
  static Future<UpdateInfo?> checkDaily({
    bool force = false,
    http.Client? client,
  }) async {
    final prefs = await SharedPreferences.getInstance();
    final now = DateTime.now().millisecondsSinceEpoch;
    if (!force) {
      final lastOk = prefs.getInt('update_checked_at') ?? 0;
      if (now - lastOk <
          const Duration(minutes: kUpdateMinMinutes).inMilliseconds) {
        return null;
      }
      final lastTry = prefs.getInt('update_attempt_at') ?? 0;
      if (now - lastTry <
          const Duration(minutes: kUpdateRetryMinutes).inMilliseconds) {
        return null;
      }
    }
    final r = await checkNow(client: client);
    return r.info;
  }

  /// فحص واحد فعلي، وبيرجّع نتيجة واضحة: فيه نسخة أحدث، أنت على أحدث نسخة،
  /// أو الفحص فشل. مستخدم في زر «افحص التحديثات» وفي [checkDaily].
  static Future<({UpdateCheckResult result, UpdateInfo? info})> checkNow({
    http.Client? client,
  }) async {
    final prefs = await SharedPreferences.getInstance();
    final now = DateTime.now().millisecondsSinceEpoch;
    await prefs.setInt('update_attempt_at', now);
    try {
      final info = await fetchNewer(client: client);
      // نجح فعلًا: ده اللي بيقفل الفحص لمدة [kUpdateMinMinutes].
      await prefs.setInt('update_checked_at', now);
      return (
        result: info == null
            ? UpdateCheckResult.upToDate
            : UpdateCheckResult.newer,
        info: info,
      );
    } catch (_) {
      return (result: UpdateCheckResult.failed, info: null);
    }
  }

  /// هل اتسأل المستخدم عن النسخة دي قبل كده؟ (مرة واحدة لكل رقم نسخة)
  static Future<bool> promptedBefore(int code) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.reload();
      return (prefs.getInt(kPromptedCodeKey) ?? 0) >= code;
    } catch (_) {
      return false;
    }
  }

  static Future<void> markPrompted(int code) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setInt(kPromptedCodeKey, code);
    } catch (_) {
      // لو التخزين فشل، أسوأ حاجة إن التنبيه يظهر تاني، ومفيش ضرر.
    }
  }
}

/// فحص فاشل (رد غير ٢٠٠ أو ملف غير مفهوم). منفصل عن «مفيش نسخة أحدث».
class UpdateCheckError implements Exception {
  const UpdateCheckError(this.reason);
  final String reason;

  @override
  String toString() => 'UpdateCheckError($reason)';
}
