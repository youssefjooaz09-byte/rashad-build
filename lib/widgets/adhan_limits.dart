// حدود التنبيهات (الإشعارات، التنبيه الدقيق، البطارية) — ودجت مستقل.
//
// كان معرّفًا جوّه `adhan_screen.dart` ومستخدمًا في شاشتين، فأي تغيير في شاشة
// أذان كل صلاة كان ممكن يكسر شاشة المؤذّن. مكانه هنا: ملف ودجتس، والاتنين
// بيستوردوه.
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../core/app_state.dart';
import '../core/format.dart';
import '../core/reminders.dart';
import '../theme/maab_theme.dart';
import '../theme/maab_widgets.dart';

class AdhanLimits extends StatefulWidget {
  const AdhanLimits({super.key, required this.state});
  final AppState state;
  @override
  State<AdhanLimits> createState() => _LimitsState();
}

class _LimitsState extends State<AdhanLimits> {
  bool? _notif;
  bool? _exact;
  bool? _battery;
  int _pending = 0;
  int _failures = 0;
  ({int id, DateTime at, String title})? _next;
  DateTime? _lastAt;

  static const MethodChannel _sound = MethodChannel('maab/sound');

  @override
  void initState() {
    super.initState();
    _check();
  }

  Future<void> _check() async {
    var notif = false;
    var exact = false;
    var pending = 0;
    final probe = Reminders.debugStatusOverride;
    if (probe != null) {
      final v = await probe();
      _notif = v.notif;
      _exact = v.exact;
      _battery = v.battery;
      _pending = v.pending;
    } else {
      bool? b;
      try {
        notif = await Reminders.i.areEnabled();
      } catch (_) {}
      try {
        exact = await Reminders.i.canExact();
      } catch (_) {}
      try {
        pending = (await Reminders.i.pending()).length;
      } catch (_) {}
      try {
        b = await _sound.invokeMethod<bool>('ignoringBatteryOptimizations');
      } catch (_) {}
      _notif = notif;
      _exact = exact;
      _pending = pending;
      _battery = b;
    }
    _failures = Reminders.i.scheduleFailures;
    _next = Reminders.i.nextScheduled;
    _lastAt = Reminders.i.lastScheduledAt;
    if (!mounted) return;
    setState(() {});
  }

  Future<void> _askExact() async {
    await Reminders.i.requestPermissions();
    await Reminders.i.rescheduleAll(widget.state);
    await _check();
  }

  Future<void> _batteryExempt() async {
    try {
      await _sound.invokeMethod<bool>('requestIgnoreBatteryOptimizations');
    } catch (_) {}
    await _check();
  }

  Future<void> _reschedule() async {
    await Reminders.i.rescheduleAll(widget.state);
    await _check();
  }

  static String _hm(DateTime d) => ar(
    '${d.hour.toString().padLeft(2, '0')}:${d.minute.toString().padLeft(2, '0')}',
  );

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final p = MaabTheme.paletteOf(context);
    Widget row(String label, bool? ok, {String? why}) => Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Icon(
              ok == null
                  ? Icons.help_outline_rounded
                  : (ok
                        ? Icons.check_circle_rounded
                        : Icons.error_outline_rounded),
              size: 18,
              color: ok == true ? p.ok : (ok == false ? p.bad : p.muted),
            ),
            const SizedBox(width: 8),
            Expanded(child: Text(label, style: theme.textTheme.bodySmall)),
          ],
        ),
        if (ok != true && why != null)
          Padding(
            padding: const EdgeInsetsDirectional.only(
              start: 26,
              top: 2,
              bottom: 2,
            ),
            child: Text(
              why,
              style: theme.textTheme.labelSmall?.copyWith(
                color: p.muted,
                height: 1.7,
              ),
            ),
          ),
      ],
    );
    final next = _next;
    return MaabCard(
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('حالة التنبيهات', style: theme.textTheme.titleSmall),
          const SizedBox(height: 8),
          row('إذن الإشعارات', _notif),
          const SizedBox(height: 4),
          row(
            'إذن المنبّهات الدقيقة',
            _exact,
            why:
                'من غير الإذن ده أندرويد بيأخّر الأذان دقايق طويلة أو بيسقطه '
                'لما الموبايل يكون نايم. دوس «اسمح بالمنبّهات الدقيقة» ووافق '
                'من الشاشة اللي هتفتح.',
          ),
          const SizedBox(height: 4),
          row(
            'استثناء رشاد من توفير البطارية',
            _battery,
            why:
                'شاومي وأوبو وڤيفو وسامسونج بيوقفوا التطبيقات في الخلفية، '
                'فيضيع الأذان. لازم رشاد يبقى مستثنى من توفير البطارية، '
                'وكمان «التشغيل التلقائي» مفعّل من إعدادات الجهاز.',
          ),
          const Divider(height: 18),
          row(
            'تنبيهات مسجّلة في النظام: ${_pending == 0 ? 'ولا حاجة' : ar(_pending)}',
            _pending > 0,
            why:
                'ده معناه إن مفيش ولا تنبيه اتسجّل عند أندرويد أصلًا. شوف '
                'مفتاح «أذان» لكل صلاة في «أذان كل صلاة»، وبعدها دوس '
                '«أعد الجدولة».',
          ),
          const SizedBox(height: 4),
          row(
            next == null
                ? 'أقرب تنبيه متسجّل: مفيش'
                : 'أقرب تنبيه: ${_hm(next.at)} · ${next.title}',
            next == null ? false : true,
          ),
          const SizedBox(height: 4),
          row(
            _lastAt == null
                ? 'آخر جدولة: لسه ما حصلتش'
                : 'آخر جدولة: ${_hm(_lastAt!)}',
            _lastAt == null ? false : true,
          ),
          if (_failures > 0) ...[
            const SizedBox(height: 4),
            row('تنبيهات فشلت في الجدولة: ${ar(_failures)}', false),
          ],
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              OutlinedButton(
                onPressed: _askExact,
                child: const Text('اسمح بالإشعارات والمنبّهات الدقيقة'),
              ),
              OutlinedButton(
                onPressed: _batteryExempt,
                child: const Text('استثنِ رشاد من توفير البطارية'),
              ),
              OutlinedButton(
                onPressed: _reschedule,
                child: const Text('أعد الجدولة'),
              ),
              TextButton(onPressed: _check, child: const Text('تحديث الحالة')),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            'حدود أندرويد: بعض الأجهزة (شاومي، هواوي، سامسونج، أوبو) توقف التطبيقات في الخلفية فيتأخر الأذان أو لا يعمل. استثنِ رشاد من «توفير البطارية» وفعّل «التشغيل التلقائي» من إعدادات الجهاز. وضع «عدم الإزعاج» والصامت قد يكتمان الصوت. الأذان إشعار بصوت كامل وزر «إيقاف الأذان»، وليس خدمة تعمل بشاشة كاملة.',
            style: theme.textTheme.labelSmall?.copyWith(height: 1.7),
          ),
        ],
      ),
    );
  }
}
