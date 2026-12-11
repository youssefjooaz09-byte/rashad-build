import 'package:shared_preferences/shared_preferences.dart';
import 'package:wakelock_plus/wakelock_plus.dart';

/// إبقاء الشاشة مضاءة أثناء القراءة أو التلاوة، لو المستخدم فعّلها.
Future<void> applyKeepAwake() async {
  final prefs = await SharedPreferences.getInstance();
  if (prefs.getBool('keepAwake') ?? false) {
    await WakelockPlus.enable();
  }
}

/// إطفاء الإبقاء لما المستخدم يخرج من شاشة القراءة.
Future<void> releaseKeepAwake() async {
  await WakelockPlus.disable();
}
