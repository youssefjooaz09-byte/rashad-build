import 'package:flutter/material.dart';

import '../../core/app_state.dart';
import '../../core/format.dart';
import '../../core/reminders.dart';
import '../../data/prayer_times.dart';
import '../../theme/maab_theme.dart';
import '../../theme/maab_widgets.dart';

class RemindersScreen extends StatefulWidget {
  const RemindersScreen({super.key});
  @override
  State<RemindersScreen> createState() => _RemindersScreenState();
}

class _RemindersScreenState extends State<RemindersScreen> {
  bool? _allowed;
  bool _exact = true;

  @override
  void initState() {
    super.initState();
    _refresh();
  }

  Future<void> _refresh() async {
    // A device that refuses to talk to the notification plugin shows the
    // "not allowed" card instead of crashing the screen.
    var allowed = false;
    try {
      allowed = await Reminders.i.areEnabled();
    } catch (_) {}
    if (!mounted) return;
    setState(() {
      _allowed = allowed;
      _exact = Reminders.i.exactAllowed;
    });
  }

  Future<void> _enable() async {
    final state = AppScope.of(context);
    await Reminders.i.requestPermissions();
    await Reminders.i.rescheduleAll(state);
    await _refresh();
  }

  Future<void> _apply(AppState state) async {
    await Reminders.i.requestPermissions();
    await Reminders.i.rescheduleAll(state);
    await _refresh();
  }

  Future<void> _pickTime(String key, String current) async {
    final parts = current.split(':');
    final picked = await showTimePicker(
      context: context,
      initialTime: TimeOfDay(hour: int.tryParse(parts[0]) ?? 6, minute: int.tryParse(parts.length > 1 ? parts[1] : '0') ?? 0),
    );
    if (picked == null || !mounted) return;
    final value = '${picked.hour.toString().padLeft(2, '0')}:${picked.minute.toString().padLeft(2, '0')}';
    final state = AppScope.of(context);
    await state.setReminderTime(key, value);
    await Reminders.i.rescheduleAll(state);
    await _refresh();
  }

  Future<void> _pickCustomInterval(int current) async {
    final controller = TextEditingController(text: '$current');
    final value = await showDialog<int>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('كل كم دقيقة؟'),
        content: TextField(
          controller: controller,
          autofocus: true,
          keyboardType: TextInputType.number,
          decoration: const InputDecoration(hintText: 'من ٥ إلى ٧٢٠ دقيقة'),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('إلغاء')),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, int.tryParse(controller.text.trim())),
            child: const Text('حفظ'),
          ),
        ],
      ),
    );
    controller.dispose();
    if (value == null || !mounted) return;
    if (value < kSalawatMinMinutes || value > kSalawatMaxMinutes) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('اختر مدة بين ٥ و٧٢٠ دقيقة')),
      );
      return;
    }
    final state = AppScope.of(context);
    await state.setSalawatMinutes(value);
    await _apply(state);
  }

  Future<void> _test() async {
    final state = AppScope.of(context);
    final ok = await Reminders.i.requestPermissions();
    if (!ok) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('الإشعارات غير مسموحة — افتح إعدادات التطبيق واسمح بالإشعارات')),
        );
      }
      return;
    }
    await Reminders.i.showNow('رشاد', 'هذا إشعار تجريبي — التذكيرات تعمل على جهازك');
    await Reminders.i.rescheduleAll(state);
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('تم إرسال إشعار تجريبي')));
    }
    await _refresh();
  }

  Future<void> _testPrayer() async {
    final state = AppScope.of(context);
    final ok = await Reminders.i.requestPermissions();
    if (!ok) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('الإشعارات غير مسموحة — افتح إعدادات التطبيق واسمح بالإشعارات')),
        );
      }
      return;
    }
    await Reminders.i.showPrayerNow(state: state);
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('هذا هو تنبيه الصلاة بصوته')));
    }
  }

  static String _hm(DateTime d) => '${d.hour.toString().padLeft(2, '0')}:${d.minute.toString().padLeft(2, '0')}';

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    final theme = Theme.of(context);
    final p = MaabTheme.paletteOf(context);
    final city = state.city;
    final times = PrayerTimes.forDate(DateTime.now(), city);
    final salawatMinutes = state.salawatMinutes;

    return Scaffold(
      appBar: MaabGreenAppBar(title: 'التذكيرات'),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 28),
        children: [
          if (_allowed == false)
            Container(
              margin: const EdgeInsets.only(bottom: 14),
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(color: p.gold.withValues(alpha: 0.12), borderRadius: BorderRadius.circular(14)),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('الإشعارات غير مسموحة لهذا التطبيق'),
                  const SizedBox(height: 8),
                  FilledButton(onPressed: _enable, child: const Text('السماح بالإشعارات')),
                ],
              ),
            ),
          if (_allowed == true && !_exact)
            Padding(
              padding: const EdgeInsets.only(bottom: 14),
              child: Text(
                'التنبيهات الدقيقة غير مسموحة على هذا الجهاز، لذلك قد تتأخر التذكيرات بضع دقائق. يمكنك السماح بها من إعدادات النظام.',
                style: theme.textTheme.labelSmall,
              ),
            ),

          // ---------------- prayer alerts ----------------
          _SectionTitle('تنبيهات الصلاة'),
          Card(
            margin: const EdgeInsets.only(bottom: 10),
            elevation: 0,
            color: theme.cardTheme.color,
            clipBehavior: Clip.antiAlias,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
            child: Column(
              children: [
                ListTile(
                  leading: Icon(Icons.volume_up_rounded, color: p.goldInk),
                  title: const Text('صوت التنبيه'),
                  subtitle: Text('يلا يا عم نصلي — الجنة غالية يا صاحبي', style: theme.textTheme.labelSmall),
                  trailing: TextButton(onPressed: _testPrayer, child: const Text('تجربة')),
                ),
                const Divider(height: 1),
                ...kPrayers.map((pr) {
                  final on = state.prayerOn(pr.key);
                  return SwitchListTile(
                    value: on,
                    dense: true,
                    secondary: Icon(Icons.access_time_rounded, color: on ? p.goldInk : p.muted),
                    title: Text(pr.name),
                    subtitle: Text(_hm(pr.timeOf(times)), style: theme.textTheme.labelSmall),
                    onChanged: (v) async {
                      await state.setPrayerOn(pr.key, v);
                      await _apply(state);
                    },
                  );
                }),
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 4, 16, 14),
                  child: Text(
                    'الأوقات تُحسب على جهازك حسب مدينة ${city.name}. غيّر المدينة من شاشة مواقيت الصلاة، '
                    'وتُحدَّث التنبيهات تلقائيًا كل يوم تفتح فيه التطبيق.',
                    style: theme.textTheme.labelSmall,
                  ),
                ),
              ],
            ),
          ),

          // ---------------- salawat ----------------
          _SectionTitle('الصلاة على النبي ﷺ'),
          Card(
            margin: const EdgeInsets.only(bottom: 10),
            elevation: 0,
            color: theme.cardTheme.color,
            clipBehavior: Clip.antiAlias,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
            child: Column(
              children: [
                SwitchListTile(
                  value: state.salawatOn,
                  secondary: Icon(Icons.favorite_rounded, color: p.goldInk),
                  title: const Text('تذكير متكرر'),
                  subtitle: Text('كل ${ar(salawatMinutes)} دقيقة', style: theme.textTheme.labelSmall),
                  onChanged: (v) async {
                    await state.setSalawatOn(v);
                    await _apply(state);
                  },
                ),
                if (state.salawatOn)
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 0, 16, 14),
                    child: Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        for (final m in const [15, 30, 60, 120])
                          ChoiceChip(
                            label: Text('${ar(m)} دقيقة'),
                            selected: salawatMinutes == m,
                            onSelected: (_) async {
                              await state.setSalawatMinutes(m);
                              await _apply(state);
                            },
                          ),
                        ChoiceChip(
                          label: Text(const [15, 30, 60, 120].contains(salawatMinutes) ? 'مدة أخرى' : '${ar(salawatMinutes)} دقيقة'),
                          selected: !const [15, 30, 60, 120].contains(salawatMinutes),
                          onSelected: (_) => _pickCustomInterval(salawatMinutes),
                        ),
                      ],
                    ),
                  ),
              ],
            ),
          ),

          // ---------------- the daily reminders ----------------
          _SectionTitle('تذكيرات أخرى'),
          ...kReminders.map((r) {
            final on = state.reminderOn(r.key);
            final time = state.reminderTime(r.key, r.defaultTime);
            return Card(
              margin: const EdgeInsets.only(bottom: 10),
              elevation: 0,
              color: theme.cardTheme.color,
              clipBehavior: Clip.antiAlias,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
              child: Column(
                children: [
                  SwitchListTile(
                    value: on,
                    secondary: Icon(r.icon, color: p.goldInk),
                    title: Text(r.title),
                    subtitle: Text(r.body, style: theme.textTheme.labelSmall),
                    onChanged: (v) async {
                      await state.setReminderOn(r.key, v);
                      await _apply(state);
                    },
                  ),
                  if (on)
                    ListTile(
                      dense: true,
                      leading: const SizedBox(width: 24, child: Icon(Icons.schedule_rounded, size: 18)),
                      title: Text('الوقت: $time'),
                      trailing: const Text('تغيير'),
                      onTap: () => _pickTime(r.key, time),
                    ),
                ],
              ),
            );
          }),
          const SizedBox(height: 8),
          OutlinedButton.icon(
            onPressed: _test,
            icon: const Icon(Icons.notifications_active_rounded),
            label: const Text('إرسال إشعار تجريبي الآن'),
          ),
          const SizedBox(height: 14),
          Text(
            'التذكيرات تُجدول على الجهاز نفسه (بدون إنترنت ولا سيرفر)، وتُعاد جدولتها كل مرة تفتح فيها التطبيق.',
            style: theme.textTheme.labelSmall,
          ),
        ],
      ),
    );
  }
}

class _SectionTitle extends StatelessWidget {
  const _SectionTitle(this.text);
  final String text;

  @override
  Widget build(BuildContext context) {
    final p = MaabTheme.paletteOf(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(4, 8, 4, 10),
      child: Text(text, style: Theme.of(context).textTheme.titleSmall?.copyWith(color: p.goldInk)),
    );
  }
}

