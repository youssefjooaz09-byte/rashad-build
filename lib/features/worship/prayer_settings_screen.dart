import 'package:flutter/material.dart';

import '../../core/app_state.dart';
import '../../core/format.dart';
import '../../core/reminders.dart';
import '../../data/prayer_times.dart';
import '../../theme/maab_theme.dart';
import '../../theme/maab_widgets.dart';
import 'muezzin_screen.dart';

class PrayerSettingsScreen extends StatelessWidget {
  const PrayerSettingsScreen({super.key});

  static const _names = {
    'fajr': 'الفجر',
    'sunrise': 'الشروق',
    'dhuhr': 'الظهر',
    'asr': 'العصر',
    'maghrib': 'المغرب',
    'isha': 'العشاء',
  };

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    final theme = Theme.of(context);
    final p = MaabTheme.paletteOf(context);
    Future<void> after() => Reminders.i.rescheduleAll(state);
    return Scaffold(
      appBar: MaabGreenAppBar(title: 'إعدادات حساب المواقيت'),
      body: ListenableBuilder(
        listenable: state,
        builder: (context, _) => ListView(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 28),
          children: [
            ListTile(
              leading: Icon(Icons.volume_up_rounded, color: p.goldInk),
              title: const Text('صوت الأذان'),
              subtitle: const Text('اختر المؤذن واستمع له'),
              trailing: const Icon(Icons.chevron_right_rounded),
              onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const MuezzinScreen())),
            ),
            const Divider(height: 20),
            Text('طريقة الحساب', style: theme.textTheme.titleMedium),
            RadioGroup<CalcMethod>(
              groupValue: state.calcMethod,
              onChanged: (m) async {
                if (m == null) return;
                await state.setCalcMethod(m);
                await after();
              },
              child: Column(
                children: [
                  for (final m in CalcMethod.values)
                    RadioListTile<CalcMethod>(
                      dense: true,
                      value: m,
                      title: Text(m.label),
                      subtitle: Text(
                        m.ishaMinutes > 0
                            ? 'الفجر ${ar(m.fajr)}° والعشاء بعد المغرب بـ ${ar(m.ishaMinutes)} دقيقة'
                            : 'الفجر ${ar(m.fajr)}° والعشاء ${ar(m.isha)}°',
                        style: theme.textTheme.labelSmall,
                      ),
                    ),
                ],
              ),
            ),
            const Divider(height: 28),
            Text('وقت العصر', style: theme.textTheme.titleMedium),
            RadioGroup<Madhab>(
              groupValue: state.madhab,
              onChanged: (m) async {
                if (m == null) return;
                await state.setMadhab(m);
                await after();
              },
              child: Column(
                children: [for (final m in Madhab.values) RadioListTile<Madhab>(dense: true, value: m, title: Text(m.label))],
              ),
            ),
            const Divider(height: 28),
            Text('تعديل يدوي بالدقائق', style: theme.textTheme.titleMedium),
            const SizedBox(height: 4),
            Text('لمطابقة تقويم مسجدك أو جهتك الرسمية (من −٣٠ إلى ٣٠ دقيقة).', style: theme.textTheme.labelSmall),
            for (final e in _names.entries)
              ListTile(
                dense: true,
                title: Text(e.value),
                trailing: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    IconButton(
                      icon: const Icon(Icons.remove_circle_outline_rounded),
                      onPressed: () async {
                        await state.setPrayerOffset(e.key, (state.prayerOffsets[e.key] ?? 0) - 1);
                        await after();
                      },
                    ),
                    SizedBox(
                      width: 44,
                      child: Text(
                        (state.prayerOffsets[e.key] ?? 0) == 0 ? '٠' : ar(state.prayerOffsets[e.key]!),
                        textAlign: TextAlign.center,
                        style: theme.textTheme.titleSmall?.copyWith(color: p.goldInk),
                      ),
                    ),
                    IconButton(
                      icon: const Icon(Icons.add_circle_outline_rounded),
                      onPressed: () async {
                        await state.setPrayerOffset(e.key, (state.prayerOffsets[e.key] ?? 0) + 1);
                        await after();
                      },
                    ),
                  ],
                ),
              ),
            const SizedBox(height: 10),
            Text(
              'الحساب يتم داخل التطبيق بدون إنترنت، ويراعي المنطقة الزمنية للمدينة المختارة والتوقيت الصيفي. المواقيت تقديرية، فاعتمد على الجهة الرسمية في بلدك.',
              style: theme.textTheme.bodySmall,
            ),
          ],
        ),
      ),
    );
  }
}

