import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_timezone/flutter_timezone.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../data/hijri.dart';

import '../data/adhan_library.dart';

import 'package:timezone/data/latest_all.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;

import '../data/prayer_times.dart';
import 'app_state.dart';

class ReminderDef {
  const ReminderDef({
    required this.key,
    required this.id,
    required this.title,
    required this.body,
    required this.icon,
    required this.defaultTime,
  });
  final String key;
  final int id;
  final String title;
  final String body;
  final IconData icon;
  final String defaultTime;
}

/// The five local reminders the app ships with. No backend, no push: they are
/// ordinary Android notifications scheduled by the app itself.
const List<ReminderDef> kReminders = [
  ReminderDef(
    key: 'morning',
    id: 1,
    title: 'أذكار الصباح',
    body: 'ابدأ يومك بذكر الله',
    icon: Icons.wb_sunny_rounded,
    defaultTime: '06:30',
  ),
  ReminderDef(
    key: 'evening',
    id: 2,
    title: 'أذكار المساء',
    body: 'اختم يومك بأذكار المساء',
    icon: Icons.nights_stay_rounded,
    defaultTime: '17:30',
  ),
  ReminderDef(
    key: 'quran',
    id: 3,
    title: 'ورد القرآن',
    body: 'لم تفتح وردك اليوم — تابع من حيث توقفت',
    icon: Icons.menu_book_rounded,
    defaultTime: '20:00',
  ),
  ReminderDef(
    key: 'daily',
    id: 4,
    title: 'تذكير اليوم',
    body: 'آية وحديث اليوم في انتظارك',
    icon: Icons.auto_awesome_rounded,
    defaultTime: '09:00',
  ),
  ReminderDef(
    key: 'ramadan',
    id: 5,
    title: 'رمضان',
    body: 'لا تنسَ وردك في هذا الشهر الكريم',
    icon: Icons.nightlight_round,
    defaultTime: '16:30',
  ),
];

/// The prayer alert sound lives in exactly one place:
/// `android/app/src/main/res/raw/prayer_reminder.ogg`.
///
/// To swap the voice, replace that file with another `.ogg` / `.mp3` / `.wav`
/// of the same name and rebuild. If the new file gets a different name, change
/// [kPrayerSound] here and bump [kPrayerChannelId] (Android never changes the
/// sound of a channel that already exists on the device).
const String kPrayerSound = 'prayer_reminder';
const String kPrayerChannelId = 'basair_prayer_alerts_v1';
const String kSilentChannelId = 'basair_prayer_silent_v1';
const String kPreChannelId = 'basair_pre_prayer_v1';
const String kWakeChannelId = 'basair_wake_fajr_v1';
const String kSalawatChannelId = 'basair_salawat_v2';
const String kSalawatOldChannelId = 'basair_salawat_v1';

/// صوت تذكير الصلاة على النبي ﷺ هو نفسه ملف الموقع (audio/salawat.mp3):
/// `android/app/src/main/res/raw/salawat_reminder.mp3`.
const String kSalawatSound = 'salawat_reminder';
const String kRemindersChannelId = 'basair_reminders';

/// How many days of prayer alerts are scheduled in one go. The app refreshes
/// the window every time it is opened, so a phone that is never opened still
/// gets more than a week of alerts.
const int kPrayerDaysAhead = 10;

/// Prayer alerts are plain one-shot alarms (ids 1000+), because their times
/// move every day with the sun.
const int kPrayerIdBase = 1000;

/// Salawat reminders are one-shot alarms too (ids 2000+), stepped by the
/// interval the user picked, covering [kSalawatMaxSlots] slots ahead.
const int kSalawatIdBase = 2000;

/// إشعارات «قبل الصلاة» (4000+)، وتنبيه استيقاظ الفجر (4700+).
const int kPreIdBase = 4000;
const int kWakeIdBase = 4700;
const int kSalawatMaxSlots = 120;
const int kSalawatMinMinutes = 5;
const int kSalawatMaxMinutes = 720;

const List<String> kSalawatTexts = [
  'اللهم صلِّ وسلِّم على نبينا محمد',
  'اللهم صلِّ على محمد وعلى آل محمد',
  'صلى الله عليه وسلم',
  'اللهم صلِّ على محمد كما صليتَ على إبراهيم',
];

/// One notification per day of a reading plan (ids 3000+). The body names the
/// exact pages due that day, so the reminder says what to read, not just "read".
const int kKhatmIdBase = 3000;
const int kKhatmDaysAhead = 21;
const int kQuranPages = 604;

class KhatmSlot {
  const KhatmSlot({
    required this.id,
    required this.at,
    required this.title,
    required this.body,
  });
  final int id;
  final DateTime at;
  final String title;
  final String body;
}

List<KhatmSlot> khatmSlots({
  required int days,
  required int startDayIndex,
  required Set<int> done,
  required int hour,
  required int minute,
  required DateTime from,
  int ahead = kKhatmDaysAhead,
}) {
  if (days <= 0) return const [];
  final perDay = (kQuranPages / days).ceil();
  final out = <KhatmSlot>[];
  final base = DateTime(from.year, from.month, from.day);
  for (var offset = 0; offset < ahead; offset++) {
    final dayIndex = startDayIndex + offset;
    if (dayIndex >= days) break;
    final at = DateTime(base.year, base.month, base.day + offset, hour, minute);
    if (!at.isAfter(from)) continue;
    final dayNumber = dayIndex + 1;
    final fromPage = (dayIndex * perDay + 1).clamp(1, kQuranPages);
    final toPage = ((dayIndex + 1) * perDay).clamp(1, kQuranPages);
    final behind = [
      for (var i = 0; i < dayIndex; i++)
        if (!done.contains(i)) i,
    ];
    final late = behind.isEmpty
        ? ''
        : 'وفاتك ${behind.length} يوم — كمّلهم مع وردك.';
    out.add(
      KhatmSlot(
        id: kKhatmIdBase + offset,
        at: at,
        title: 'ورد الختم · اليوم $dayNumber من $days',
        body: toPage >= fromPage
            ? 'اقرأ من صفحة $fromPage إلى صفحة $toPage. $late'
            : 'وردك النهاردة صفحة $fromPage. $late',
      ),
    );
  }
  return out;
}

class PrayerDef {
  const PrayerDef(this.key, this.index, this.name);
  final String key;
  final int index;
  final String name;

  DateTime timeOf(PrayerTimes t) {
    switch (key) {
      case 'fajr':
        return t.fajr;
      case 'dhuhr':
        return t.dhuhr;
      case 'asr':
        return t.asr;
      case 'maghrib':
        return t.maghrib;
      default:
        return t.isha;
    }
  }
}

const List<PrayerDef> kPrayers = [
  PrayerDef('fajr', 0, 'الفجر'),
  PrayerDef('dhuhr', 1, 'الظهر'),
  PrayerDef('asr', 2, 'العصر'),
  PrayerDef('maghrib', 3, 'المغرب'),
  PrayerDef('isha', 4, 'العشاء'),
];

/// زر «إيقاف الأذان»: يلغي الإشعار نفسه فيتوقف صوته، والمعالج فارغ عمدًا.
@pragma('vm:entry-point')
void adhanBackgroundTap(NotificationResponse response) {}

class PrayerSlot {
  const PrayerSlot({
    required this.id,
    required this.at,
    required this.key,
    required this.name,
  });
  final int id;
  final DateTime at;
  final String key;
  final String name;

  String get title => 'حان وقت صلاة $name';
  static const body = 'حان الآن وقت الصلاة، تقبّل الله منا ومنكم';
}

/// Minutes past midnight for an `HH:mm` string.
int clockMinutes(String hhmm) {
  final parts = hhmm.split(':');
  final h = int.tryParse(parts.first) ?? 0;
  final m = parts.length > 1 ? int.tryParse(parts[1]) ?? 0 : 0;
  return (h.clamp(0, 23) * 60) + m.clamp(0, 59);
}

/// True when [at]'s time of day sits inside the quiet window. Windows that run
/// past midnight (22:30 to 05:30) wrap around.
bool inQuietWindow(DateTime at, String from, String to) {
  final f = clockMinutes(from);
  final t = clockMinutes(to);
  if (f == t) return false;
  final m = at.hour * 60 + at.minute;
  if (f < t) return m >= f && m < t;
  return m >= f || m < t;
}

/// Every prayer alert that should be pending right now: one alarm per enabled
/// prayer per day, for [days] days, skipping anything already in the past.
List<PrayerSlot> prayerSlots({
  required City city,
  required DateTime from,
  required Set<String> enabled,
  int days = kPrayerDaysAhead,
}) {
  final out = <PrayerSlot>[];
  final base = DateTime(from.year, from.month, from.day);
  for (final def in kPrayers) {
    if (!enabled.contains(def.key)) continue;
    for (var d = 0; d < days; d++) {
      final date = DateTime(base.year, base.month, base.day + d);
      final at = def.timeOf(PrayerTimes.forDate(date, city));
      if (!at.isAfter(from)) continue;
      out.add(
        PrayerSlot(
          id: kPrayerIdBase + def.index * 100 + d,
          at: at,
          key: def.key,
          name: def.name,
        ),
      );
    }
  }
  out.sort((a, b) => a.at.compareTo(b.at));
  return out;
}

/// نفس مواعيد الصلاة لكن مُزاحة [minutes] دقيقة قبل الوقت (إشعار قبل الصلاة
/// أو تنبيه الاستيقاظ)، بمعرّفات تبدأ من [idBase] فلا تتعارض مع الأذان.
List<PrayerSlot> earlySlots({
  required City city,
  required DateTime from,
  required String key,
  required int minutes,
  required int idBase,
  int days = kPrayerDaysAhead,
}) {
  if (minutes <= 0) return const [];
  final def = kPrayers.firstWhere((p) => p.key == key);
  final out = <PrayerSlot>[];
  final base = DateTime(from.year, from.month, from.day);
  for (var d = 0; d < days; d++) {
    final date = DateTime(base.year, base.month, base.day + d);
    final at = def
        .timeOf(PrayerTimes.forDate(date, city))
        .subtract(Duration(minutes: minutes));
    if (!at.isAfter(from)) continue;
    out.add(
      PrayerSlot(
        id: idBase + def.index * 100 + d,
        at: at,
        key: key,
        name: def.name,
      ),
    );
  }
  return out;
}

/// The next [count] salawat reminders, one every [minutes] minutes, starting
/// one step after [from].
List<DateTime> salawatSlots({
  required DateTime from,
  required int minutes,
  int count = kSalawatMaxSlots,
}) {
  final step = minutes.clamp(kSalawatMinMinutes, kSalawatMaxMinutes);
  final start = DateTime(
    from.year,
    from.month,
    from.day,
    from.hour,
    from.minute,
  ).add(Duration(minutes: step));
  return [
    for (var i = 0; i < count; i++) start.add(Duration(minutes: step * i)),
  ];
}

class Reminders {
  Reminders._();
  static final Reminders i = Reminders._();

  final FlutterLocalNotificationsPlugin _plugin =
      FlutterLocalNotificationsPlugin();
  bool _ready = false;

  /// عدد التنبيهات اللي فشل جدولتها في آخر مرة (بيتعرض في الإعدادات).
  int scheduleFailures = 0;
  bool exactAllowed = true;
  DateTime? _lastRefresh;

  /// آخر جدولة اتكتبت في النظام: المعرّف ← (وقته، عنوانه). ده سجل التطبيق
  /// نفسه، لأن واجهة أندرويد بترجّع المعرّفات بس من غير مواعيد.
  final Map<int, ({DateTime at, String title})> scheduled = {};
  DateTime? lastScheduledAt;

  static const String kSchedLogKey = 'sched_log';
  static const String kSchedAtKey = 'sched_at';

  /// أقرب تنبيه متسجّل فعلًا، أو null لو مفيش ولا حاجة.
  ({int id, DateTime at, String title})? get nextScheduled {
    if (scheduled.isEmpty) return null;
    final sorted = scheduled.entries.toList()
      ..sort((a, b) => a.value.at.compareTo(b.value.at));
    final first = sorted.first;
    return (id: first.key, at: first.value.at, title: first.value.title);
  }

  /// للاختبارات واللقطات بس: بديل لقيم حالة النظام من غير قنوات حقيقية.
  /// في نسخة release الوصول مقفول من الاتجاهين: أي كتابة بتتطنّش والقراءة
  /// بترجّع null، فمستحيل حالة تنبيهات وهمية تظهر للمستخدم في إصدار.
  static Future<({bool? notif, bool? exact, bool? battery, int pending})>
          Function()?
      _debugStatusOverride;

  static Future<({bool? notif, bool? exact, bool? battery, int pending})>
      Function()?
  get debugStatusOverride => kReleaseMode ? null : _debugStatusOverride;

  static set debugStatusOverride(
      Future<({bool? notif, bool? exact, bool? battery, int pending})>
              Function()?
          value) {
    if (!kReleaseMode) _debugStatusOverride = value;
  }

  AndroidFlutterLocalNotificationsPlugin? get _android => _plugin
      .resolvePlatformSpecificImplementation<
        AndroidFlutterLocalNotificationsPlugin
      >();

  Future<void> init() async {
    if (_ready) return;
    tzdata.initializeTimeZones();
    try {
      final info = await FlutterTimezone.getLocalTimezone();
      tz.setLocalLocation(tz.getLocation(info.identifier));
    } catch (_) {
      tz.setLocalLocation(tz.getLocation('Africa/Cairo'));
    }
    await _plugin.initialize(
      settings: const InitializationSettings(
        android: AndroidInitializationSettings('@drawable/ic_stat_rashad'),
      ),
      onDidReceiveBackgroundNotificationResponse: adhanBackgroundTap,
    );
    await _restoreLog();
    _ready = true;
  }

  /// بيقرا سجل آخر جدولة من التخزين، عشان شاشة الحالة تقدر تقول آخر مرة
  /// اشتغل فيها الجدول حتى قبل ما التطبيق يعيد الجدولة.
  Future<void> _restoreLog() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final at = prefs.getString(kSchedAtKey);
      if (at != null) lastScheduledAt = DateTime.tryParse(at);
      final raw = prefs.getString(kSchedLogKey);
      if (raw == null) return;
      final map = jsonDecode(raw) as Map<String, dynamic>;
      scheduled.clear();
      map.forEach((k, v) {
        final id = int.tryParse(k);
        final list = (v as List).cast<dynamic>();
        final time = DateTime.tryParse('${list[0]}');
        if (id == null || time == null) return;
        scheduled[id] = (at: time, title: list.length > 1 ? '${list[1]}' : '');
      });
    } catch (_) {}
  }

  Future<void> _saveLog() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(kSchedAtKey, DateTime.now().toIso8601String());
      await prefs.setString(
        kSchedLogKey,
        jsonEncode({
          for (final e in scheduled.entries)
            '${e.key}': [e.value.at.toIso8601String(), e.value.title],
        }),
      );
    } catch (_) {}
  }

  /// Asks for POST_NOTIFICATIONS on Android 13+، وبيسأل عن المنبّهات الدقيقة
  /// فقط لو [askExact] — عشان ما نرميش المستخدم على شاشة إعدادات النظام في كل
  /// فتحة للتطبيق. السؤال عن الدقة بيحصل لما هو بنفسه يشغّل تنبيه.
  Future<bool> requestPermissions({bool askExact = true}) async {
    await init();
    final android = _android;
    if (android == null) return false;
    final granted = await android.requestNotificationsPermission() ?? false;
    exactAllowed = await android.canScheduleExactNotifications() ?? false;
    if (granted && !exactAllowed && askExact) {
      await android.requestExactAlarmsPermission();
      exactAllowed = await android.canScheduleExactNotifications() ?? false;
    }
    return granted;
  }

  Future<bool> canExact() async {
    await init();
    return await _android?.canScheduleExactNotifications() ?? false;
  }

  Future<bool> areEnabled() async {
    await init();
    try {
      return await _android?.areNotificationsEnabled() ?? false;
    } catch (_) {
      return false;
    }
  }

  static (int, int) _parse(String value, String fallback) {
    final source = value.contains(':') ? value : fallback;
    final parts = source.split(':');
    return (
      int.tryParse(parts[0]) ?? 6,
      int.tryParse(parts.length > 1 ? parts[1] : '0') ?? 0,
    );
  }

  NotificationDetails get _details => const NotificationDetails(
    android: AndroidNotificationDetails(
      kRemindersChannelId,
      'تذكيرات رشاد',
      channelDescription: 'أذكار وورد القرآن وتذكيرات يومية',
      importance: Importance.high,
      priority: Priority.high,
      styleInformation: BigTextStyleInformation(''),
    ),
  );

  /// The prayer channel: maximum importance, the bundled voice clip, and the
  /// alarm audio stream so it is heard like an alarm rather than a chat ping.
  NotificationDetails get prayerDetails => const NotificationDetails(
    android: AndroidNotificationDetails(
      kPrayerChannelId,
      'تنبيه الصلاة',
      channelDescription: 'تنبيه صوتي عند دخول وقت كل صلاة',
      importance: Importance.max,
      priority: Priority.max,
      playSound: true,
      sound: RawResourceAndroidNotificationSound(kPrayerSound),
      audioAttributesUsage: AudioAttributesUsage.alarm,
      category: AndroidNotificationCategory.alarm,
      enableVibration: true,
      styleInformation: BigTextStyleInformation(''),
    ),
  );

  /// تنبيه الصلاة بصوت الأذان المختار للصلاة [key] (قناة مستقلة لكل صوت لأن
  /// أندرويد لا يغيّر صوت قناة موجودة).
  NotificationDetails prayerDetailsFor(AppState state, String key) {
    final mode = state.prayerMode(key);
    if (mode == 'silent') {
      return const NotificationDetails(
        android: AndroidNotificationDetails(
          kSilentChannelId,
          'إشعار الصلاة بلا صوت',
          channelDescription: 'إشعار وقت الصلاة بدون صوت',
          importance: Importance.high,
          priority: Priority.high,
          playSound: false,
          enableVibration: false,
          styleInformation: BigTextStyleInformation(''),
        ),
      );
    }
    if (mode == 'alert') return prayerDetails;
    final a = adhanById(state.prayerAdhanId(key));
    if (a == null) return prayerDetails;
    return NotificationDetails(
      android: AndroidNotificationDetails(
        'basair_adhan_${a.id}_v1',
        'الأذان: ${a.name}',
        channelDescription: 'أذان عند دخول وقت الصلاة',
        importance: Importance.max,
        priority: Priority.max,
        playSound: true,
        sound: RawResourceAndroidNotificationSound(a.raw),
        audioAttributesUsage: AudioAttributesUsage.alarm,
        category: AndroidNotificationCategory.alarm,
        enableVibration: true,
        autoCancel: true,
        actions: const [
          AndroidNotificationAction(
            'stop_adhan',
            'إيقاف الأذان',
            showsUserInterface: false,
            cancelNotification: true,
          ),
        ],
        styleInformation: const BigTextStyleInformation(''),
      ),
    );
  }

  NotificationDetails get _preDetails => const NotificationDetails(
    android: AndroidNotificationDetails(
      kPreChannelId,
      'قبل الصلاة',
      channelDescription: 'إشعار قبل دخول وقت الصلاة',
      importance: Importance.high,
      priority: Priority.high,
      styleInformation: BigTextStyleInformation(''),
    ),
  );

  NotificationDetails get _wakeDetails => const NotificationDetails(
    android: AndroidNotificationDetails(
      kWakeChannelId,
      'استيقاظ الفجر',
      channelDescription: 'منبّه الاستيقاظ لصلاة الفجر',
      importance: Importance.max,
      priority: Priority.max,
      playSound: true,
      sound: RawResourceAndroidNotificationSound(kPrayerSound),
      audioAttributesUsage: AudioAttributesUsage.alarm,
      category: AndroidNotificationCategory.alarm,
      enableVibration: true,
      styleInformation: BigTextStyleInformation(''),
    ),
  );

  /// يجهّز قنوات الأذان المستخدمة حاليًا قبل الجدولة.
  Future<void> _ensureAdhanChannels(AppState state) async {
    final android = _android;
    if (android == null) return;
    for (final id in {for (final p in kPrayers) state.prayerAdhanId(p.key)}) {
      final a = adhanById(id);
      if (a == null) continue;
      try {
        await android.createNotificationChannel(
          AndroidNotificationChannel(
            'basair_adhan_${a.id}_v1',
            'الأذان: ${a.name}',
            description: 'أذان عند دخول وقت الصلاة',
            importance: Importance.max,
            playSound: true,
            sound: RawResourceAndroidNotificationSound(a.raw),
            enableVibration: true,
            audioAttributesUsage: AudioAttributesUsage.alarm,
          ),
        );
      } catch (_) {}
    }
  }

  NotificationDetails get _salawatDetails => const NotificationDetails(
    android: AndroidNotificationDetails(
      kSalawatChannelId,
      'الصلاة على النبي ﷺ',
      channelDescription: 'تذكير متكرر بالصلاة على النبي ﷺ',
      importance: Importance.high,
      priority: Priority.high,
      playSound: true,
      sound: RawResourceAndroidNotificationSound(kSalawatSound),
      styleInformation: BigTextStyleInformation(''),
    ),
  );

  /// Cancels everything and re-schedules the reminders that are switched on:
  /// the five clock reminders, the five prayer alerts, and the salawat
  /// reminder. Called at app start, on resume (throttled) and whenever a
  /// reminder setting changes, so the schedule always matches the settings.
  Future<void> rescheduleAll(AppState state) async {
    await init();
    await _ensureAdhanChannels(state);
    await _plugin.cancelAll();
    scheduled.clear();
    scheduleFailures = 0;
    final mode = exactAllowed
        ? AndroidScheduleMode.exactAllowWhileIdle
        : AndroidScheduleMode.inexactAllowWhileIdle;
    final now = DateTime.now();
    final quiet = state.quietOn;
    final qFrom = state.quietFrom;
    final qTo = state.quietTo;
    bool muted(DateTime at) => quiet && inQuietWindow(at, qFrom, qTo);

    for (final r in kReminders) {
      if (!state.reminderOn(r.key)) continue;
      // تذكير رمضان ما ينفعش يفضل شغّال طول السنة: بيتفعّل في رمضان بس.
      if (r.key == 'ramadan' && HijriDate.fromGregorian(now).month != 9) {
        continue;
      }
      final (hour, minute) = _parse(
        state.reminderTime(r.key, r.defaultTime),
        r.defaultTime,
      );
      final at = _nextInstance(hour, minute);
      if (muted(at)) continue;
      await _schedule(
        id: r.id,
        title: r.title,
        body: _bodyFor(r, state),
        at: at,
        details: _details,
        mode: mode,
        payload: r.key,
        repeat: DateTimeComponents.time,
      );
    }

    final city = state.city;
    final enabled = <String>{
      for (final p in kPrayers)
        if (state.prayerOn(p.key)) p.key,
    };
    if (enabled.isNotEmpty) {
      for (final slot in prayerSlots(city: city, from: now, enabled: enabled)) {
        if (muted(slot.at) && !state.quietPrayer) continue;
        await _schedule(
          id: slot.id,
          title: slot.title,
          body: PrayerSlot.body,
          at: slot.at,
          details: prayerDetailsFor(state, slot.key),
          mode: mode,
          payload: 'prayer:${slot.key}',
        );
      }
    }

    // إشعار قبل كل صلاة (يحدّد المستخدم المدة لكل صلاة؛ ٠ = متوقف).
    for (final p in kPrayers) {
      if (!enabled.contains(p.key)) continue;
      for (final slot in earlySlots(
        city: city,
        from: now,
        key: p.key,
        minutes: state.preMinutes(p.key),
        idBase: kPreIdBase,
      )) {
        if (muted(slot.at)) continue;
        await _schedule(
          id: slot.id,
          title: 'بعد ${state.preMinutes(p.key)} دقيقة: صلاة ${slot.name}',
          body: 'استعدّ للصلاة',
          at: slot.at,
          details: _preDetails,
          mode: mode,
          payload: 'prayer:${slot.key}',
        );
      }
    }

    // منبّه استيقاظ الفجر: مستقل عن الأذان وعن إشعار «قبل الفجر».
    if (state.wakeOn) {
      for (final slot in earlySlots(
        city: city,
        from: now,
        key: 'fajr',
        minutes: state.wakeMinutes,
        idBase: kWakeIdBase,
      )) {
        await _schedule(
          id: slot.id,
          title: 'استيقظ لصلاة الفجر',
          body: 'الفجر بعد ${state.wakeMinutes} دقيقة',
          at: slot.at,
          details: _wakeDetails,
          mode: mode,
          payload: 'prayer:fajr',
        );
      }
    }

    if (state.salawatOn) {
      final slots = salawatSlots(from: now, minutes: state.salawatMinutes);
      for (var i = 0; i < slots.length; i++) {
        if (muted(slots[i])) continue;
        await _schedule(
          id: kSalawatIdBase + i,
          title: 'الصلاة على النبي ﷺ',
          body: kSalawatTexts[i % kSalawatTexts.length],
          at: slots[i],
          details: _salawatDetails,
          mode: mode,
          payload: 'salawat',
        );
      }
    }

    if (state.khatmActive && state.khatmRemind) {
      final (kh, km) = _parse(state.khatmTime, '20:00');
      for (final slot in khatmSlots(
        days: state.khatmDays,
        startDayIndex: state.khatmDayIndex,
        done: state.khatmDone.toSet(),
        hour: kh,
        minute: km,
        from: now,
      )) {
        if (muted(slot.at)) continue;
        await _schedule(
          id: slot.id,
          title: slot.title,
          body: slot.body,
          at: slot.at,
          details: _details,
          mode: mode,
          payload: 'khatm',
        );
      }
    }

    lastScheduledAt = DateTime.now();
    await _saveLog();
    _lastRefresh = DateTime.now();
  }

  /// Re-schedules at most every six hours. Used when the app comes back to the
  /// foreground, so prayer times follow the calendar without waking the phone
  /// with hundreds of platform calls on every resume.
  Future<void> maybeRefresh(AppState state) async {
    final last = _lastRefresh;
    if (last != null &&
        DateTime.now().difference(last) < const Duration(hours: 6))
      return;
    await rescheduleAll(state);
  }

  Future<void> _schedule({
    required int id,
    required String title,
    required String body,
    required DateTime at,
    required NotificationDetails details,
    required AndroidScheduleMode mode,
    required String payload,
    DateTimeComponents? repeat,
  }) async {
    final when = tz.TZDateTime.from(at, tz.local);
    try {
      await _plugin.zonedSchedule(
        id: id,
        title: title,
        body: body,
        scheduledDate: when,
        notificationDetails: details,
        androidScheduleMode: mode,
        matchDateTimeComponents: repeat,
        payload: payload,
      );
      scheduled[id] = (at: at, title: title);
    } catch (_) {
      // A device that refuses exact alarms still gets the inexact schedule.
      try {
        await _plugin.zonedSchedule(
          id: id,
          title: title,
          body: body,
          scheduledDate: when,
          notificationDetails: details,
          androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
          matchDateTimeComponents: repeat,
          payload: payload,
        );
        scheduled[id] = (at: at, title: title);
      } catch (_) {
        // فشل تنبيه واحد ما يوقفش باقي الجدول.
        scheduleFailures++;
      }
    }
  }

  String _bodyFor(ReminderDef r, AppState state) {
    switch (r.key) {
      case 'quran':
        final s = state.lastSurah;
        return s == null
            ? r.body
            : '${r.body} (سورة ${state.lastSurahName ?? s})';
      default:
        return r.body;
    }
  }

  tz.TZDateTime _nextInstance(int hour, int minute) {
    final now = tz.TZDateTime.now(tz.local);
    var next = tz.TZDateTime(
      tz.local,
      now.year,
      now.month,
      now.day,
      hour,
      minute,
    );
    if (!next.isAfter(now)) next = next.add(const Duration(days: 1));
    return next;
  }

  /// If days of the reading plan have slipped past unticked, post one quiet
  /// notification now (at most once a day) so the plan does not die silently.
  Future<void> notifyMissedKhatm(AppState state) async {
    if (!state.khatmActive || !state.khatmRemind) return;
    final missed = state.khatmMissed;
    if (missed <= 0) return;
    final today = AppState.dayKey(DateTime.now());
    if (state.khatmNaggedFor == today) return;
    await init();
    final perDay = (kQuranPages / state.khatmDays).ceil();
    final dayIndex = state.khatmDayIndex.clamp(0, state.khatmDays - 1);
    final fromPage = (dayIndex * perDay + 1).clamp(1, kQuranPages);
    final toPage = ((dayIndex + 1) * perDay).clamp(1, kQuranPages);
    await _plugin.show(
      id: 96,
      title: 'فاتك $missed يوم من الختمة',
      body: 'ورد النهاردة من صفحة $fromPage إلى صفحة $toPage — كمّل اللي فاتك.',
      notificationDetails: _details,
      payload: 'khatm:missed',
    );
    await state.markKhatmNagged(today);
  }

  /// Fires a notification right now, so the user can confirm notifications work.
  Future<void> showNow(String title, String body) async {
    await init();
    await _plugin.show(
      id: 99,
      title: title,
      body: body,
      notificationDetails: _details,
    );
  }

  /// Fires the prayer notification immediately, with its own voice clip, so the
  /// user can hear exactly what the prayer alert will sound like.
  Future<void> showPrayerNow({
    String name = 'الظهر',
    String key = 'dhuhr',
    AppState? state,
  }) async {
    await init();
    if (state != null) await _ensureAdhanChannels(state);
    await _plugin.show(
      id: 98,
      title: 'حان وقت صلاة $name',
      body: PrayerSlot.body,
      notificationDetails: state == null
          ? prayerDetails
          : prayerDetailsFor(state, key),
      payload: 'prayer:test',
    );
  }

  /// Fires a salawat reminder immediately.
  Future<void> showSalawatNow() async {
    await init();
    await _plugin.show(
      id: 97,
      title: 'الصلاة على النبي ﷺ',
      body: kSalawatTexts.first,
      notificationDetails: _salawatDetails,
      payload: 'salawat:test',
    );
  }

  /// Creates the three channels up front. Android only shows a notification
  /// whose channel exists, and creating them at startup means a scheduled alarm
  /// still posts after the app process is gone.
  Future<void> ensureChannels() async {
    await init();
    final android = _android;
    if (android == null) return;
    try {
      await android.deleteNotificationChannel(channelId: kSalawatOldChannelId);
      await android.createNotificationChannel(
        const AndroidNotificationChannel(
          kPrayerChannelId,
          'تنبيه الصلاة',
          description: 'تنبيه صوتي عند دخول وقت كل صلاة',
          importance: Importance.max,
          playSound: true,
          sound: RawResourceAndroidNotificationSound(kPrayerSound),
          enableVibration: true,
          audioAttributesUsage: AudioAttributesUsage.alarm,
        ),
      );
      await android.createNotificationChannel(
        const AndroidNotificationChannel(
          kSalawatChannelId,
          'الصلاة على النبي ﷺ',
          description: 'تذكير متكرر بالصلاة على النبي ﷺ',
          importance: Importance.high,
          playSound: true,
          sound: RawResourceAndroidNotificationSound(kSalawatSound),
        ),
      );
      await android.createNotificationChannel(
        const AndroidNotificationChannel(
          kRemindersChannelId,
          'تذكيرات رشاد',
          description: 'أذكار وورد القرآن وتذكيرات يومية',
          importance: Importance.high,
        ),
      );
    } catch (_) {
      // Older Android versions have no channels at all.
    }
  }

  Future<void> cancelAll() async {
    await init();
    await _plugin.cancelAll();
  }

  Future<List<PendingNotificationRequest>> pending() async {
    await init();
    try {
      return await _plugin.pendingNotificationRequests();
    } catch (_) {
      return const [];
    }
  }
}
