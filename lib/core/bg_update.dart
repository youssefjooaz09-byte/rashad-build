import 'package:flutter/widgets.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:workmanager/workmanager.dart';

import 'reminders.dart' show inQuietWindow, clockMinutes;
import 'updater.dart';

const String kUpdateTask = 'basair_update_check';
const String kUpdateRetryTask = 'basair_update_retry';
const String kUpdateChannelId = 'basair_updates_v1';
const int kUpdateNotificationId = 3001;

/// نقطة دخول WorkManager في عملية الخلفية.
@pragma('vm:entry-point')
void backgroundDispatcher() {
  Workmanager().executeTask((task, input) async {
    try {
      await BgUpdate.run();
    } catch (_) {
      // لا نكرر المحاولة: لا نت أو ملف غير متاح، والفحص اليومي القادم يعوّض.
    }
    return true;
  });
}

/// فحص التحديث في الخلفية مرة كل يوم، حتى والتطبيق مقفول.
/// يحترم الوقت الصامت (يؤجل الإشعار لنهايته) ولا يفعل شيئًا بدون إنترنت.
class BgUpdate {
  BgUpdate._();

  static Future<void> schedule() async {
    await Workmanager().initialize(backgroundDispatcher);
    await Workmanager().registerPeriodicTask(
      kUpdateTask,
      kUpdateTask,
      frequency: const Duration(hours: 24),
      initialDelay: const Duration(hours: 1),
      constraints: Constraints(networkType: NetworkType.connected),
      existingWorkPolicy: ExistingPeriodicWorkPolicy.keep,
    );
  }

  /// دقائق الانتظار حتى نهاية الوقت الصامت، أو null لو لسنا فيه.
  static int? minutesUntilQuietEnds(DateTime now, bool quietOn, String from, String to) {
    if (!quietOn || !inQuietWindow(now, from, to)) return null;
    final end = clockMinutes(to);
    final cur = now.hour * 60 + now.minute;
    var wait = end - cur;
    if (wait <= 0) wait += 24 * 60;
    return wait + 1;
  }

  static Future<void> run() async {
    WidgetsFlutterBinding.ensureInitialized();
    final prefs = await SharedPreferences.getInstance();
    await prefs.reload();

    final wait = minutesUntilQuietEnds(
      DateTime.now(),
      prefs.getBool('quietOn') ?? false,
      prefs.getString('quietFrom') ?? '22:30',
      prefs.getString('quietTo') ?? '05:30',
    );
    if (wait != null) {
      // وقت صامت: لا إشعار الآن، نعيد الفحص بعد انتهائه.
      await Workmanager().registerOneOffTask(
        kUpdateRetryTask,
        kUpdateTask,
        initialDelay: Duration(minutes: wait),
        constraints: Constraints(networkType: NetworkType.connected),
        existingWorkPolicy: ExistingWorkPolicy.replace,
      );
      return;
    }

    final info = await Updater.fetchNewer(); // يرمي عند انقطاع النت، فنخرج بصمت
    if (info == null) return;
    if ((prefs.getInt('update_notified_code') ?? 0) >= info.build) return;

    await prefs.setInt('update_pending_code', info.build);
    await prefs.setString('update_pending_url', info.url);
    await prefs.setString('update_pending_name', info.version);
    // الملاحظات بتتخزّن معاهم، وإلا التنبيه اللي بيتبني من pending() يطلع فاضي.
    await prefs.setString('update_pending_notes', info.notes);

    final plugin = FlutterLocalNotificationsPlugin();
    await plugin.initialize(
      settings: const InitializationSettings(android: AndroidInitializationSettings('@drawable/ic_stat_rashad')),
    );
    await plugin
        .resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>()
        ?.createNotificationChannel(
          const AndroidNotificationChannel(
            kUpdateChannelId,
            'تحديثات رشاد',
            description: 'إشعار عند صدور نسخة جديدة من التطبيق',
            importance: Importance.defaultImportance,
          ),
        );
    await plugin.show(
      id: kUpdateNotificationId,
      title: 'فيه نسخة جديدة من رشاد',
      body: 'الإصدار ${info.version} جاهز. افتح التطبيق لتحميله.',
      notificationDetails: const NotificationDetails(
        android: AndroidNotificationDetails(
          kUpdateChannelId,
          'تحديثات رشاد',
          channelDescription: 'إشعار عند صدور نسخة جديدة من التطبيق',
          importance: Importance.defaultImportance,
          priority: Priority.defaultPriority,
        ),
      ),
      payload: 'update',
    );
    await prefs.setInt('update_notified_code', info.build);
  }
}
