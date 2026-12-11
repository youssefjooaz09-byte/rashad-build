import 'package:flutter/services.dart';

/// معلومات الجهاز اللي محتاجينها قبل أي تنزيل كبير: المساحة الفاضية ونوع الشبكة.
/// كل حاجة هنا best-effort: لو القناة مش متاحة بنرجع null وبنتعامل معاها في الواجهة.
class DeviceInfo {
  static const _ch = MethodChannel('maab/sound');

  /// المساحة الفاضية بالبايت في مساحة بيانات التطبيق.
  static Future<int?> freeBytes() async {
    try {
      return await _ch.invokeMethod<int>('freeBytes');
    } catch (_) {
      return null;
    }
  }

  /// wifi / mobile / none / other / unknown
  static Future<String> networkType() async {
    try {
      return await _ch.invokeMethod<String>('networkType') ?? 'unknown';
    } catch (_) {
      return 'unknown';
    }
  }
}
