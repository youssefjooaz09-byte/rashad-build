import 'package:flutter/material.dart';

import '../../core/app_state.dart';
import '../../core/format.dart';
import '../../data/prayer_times.dart';
import '../../data/reciters_repo.dart';
import '../quran/player.dart';
import '../../core/keep_awake.dart';
import '../../theme/maab_theme.dart';
import '../home/site_hero.dart';
import '../more/site_page.dart';
import '../../core/reminders.dart';
import 'reminders_screen.dart';
import 'sources_screen.dart';

/// «الإعدادات» بنفس صفحة الموقع: المظهر، حجم خط المصحف، القارئ الافتراضي،
/// طريقة حساب المواقيت، القراءة والخط، والتذكيرات — بنفس العناوين والنصوص.
class SiteSettingsScreen extends StatefulWidget {
  const SiteSettingsScreen({super.key});

  @override
  State<SiteSettingsScreen> createState() => _SiteSettingsScreenState();
}

class _SiteSettingsScreenState extends State<SiteSettingsScreen> {
  static const _methods = <String, CalcMethod>{
    'الهيئة المصرية العامة للمساحة': CalcMethod.egyptian,
    'جامعة أم القرى، مكة': CalcMethod.ummAlQura,
    'الجمعية الإسلامية لأمريكا الشمالية (ISNA)': CalcMethod.isna,
    'رابطة العالم الإسلامي': CalcMethod.mwl,
    'جامعة العلوم الإسلامية، كراتشي': CalcMethod.karachi,
  };

  @override
  void initState() {
    super.initState();
    RecitersRepo.i.load().then((_) {
      if (mounted) setState(() {});
    }).catchError((Object _) {});
  }

  @override
  Widget build(BuildContext context) {
    final p = MaabTheme.paletteOf(context);
    final state = AppScope.of(context);
    final dark = Theme.of(context).brightness == Brightness.dark;
    return Scaffold(
      backgroundColor: p.bg,
      body: Stack(
        children: [
          const SitePageBackdrop(),
          SafeArea(
            bottom: false,
            child: ListView(
              padding: EdgeInsets.only(
                bottom: MediaQuery.of(context).padding.bottom +
                    MaabSize.navBar +
                    24,
              ),
              children: [
                const SiteHeader(),
                Padding(
                  padding: const EdgeInsets.fromLTRB(18, 18, 18, 0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      const SiteCrumbs(current: 'الإعدادات'),
                      const SiteSecTitle('الإعدادات'),
                      const SiteGroupTitle('المظهر'),
                      _segmented(
                        p,
                        ['داكن', 'فاتح'],
                        dark ? 0 : 1,
                        (i) => state.setTheme(i == 0 ? 'dark' : 'light'),
                      ),
                      const SizedBox(height: 12),
                      _row(
                        p,
                        'حجم خط المصحف',
                        '${ar((state.quranScale * 100).round())}٪',
                        Slider(
                          value: state.quranScale,
                          min: 0.8,
                          max: 1.6,
                          divisions: 8,
                          activeColor: p.goldInk,
                          onChanged: (v) => state.setQuranScale(v),
                        ),
                      ),
                      const SiteGroupTitle('القارئ الافتراضي'),
                      _reciterPicker(p, state),
                      const SiteGroupTitle('طريقة حساب المواقيت'),
                      _methodPicker(p),
                      const SiteGroupTitle('القراءة والخط'),
                      _row(
                        p,
                        'حجم الخط في كل الموقع (الأحاديث والقصص والأذكار...)',
                        '${ar((state.quranScale * 100).round())}٪',
                        Slider(
                          value: state.quranScale,
                          min: 0.8,
                          max: 1.6,
                          divisions: 8,
                          activeColor: p.goldInk,
                          onChanged: (v) => state.setQuranScale(v),
                        ),
                      ),
                      _row(
                        p,
                        'نوع خط النص (القرآن والأحاديث والقصص)',
                        '',
                        _pickRow(
                          p,
                          AppState.siteFonts.keys.toList(),
                          state.siteFontLabel,
                          (v) async {
                            await state.setSiteFont(v);
                            if (mounted) setState(() {});
                          },
                        ),
                      ),
                      _row(
                        p,
                        'تباعد الأسطر',
                        '',
                        _pickRow(
                          p,
                          AppState.lineSpacings.keys.toList(),
                          state.lineSpacingLabel,
                          (v) async {
                            await state.setLineSpacing(v);
                            if (mounted) setState(() {});
                          },
                        ),
                      ),
                      _switchRow(
                        p,
                        'إبقاء الشاشة مضاءة أثناء القراءة أو التلاوة',
                        state.keepAwake,
                        (v) async {
                          await state.setKeepAwake(v);
                          if (v) {
                            await applyKeepAwake();
                          } else {
                            await releaseKeepAwake();
                          }
                          if (mounted) setState(() {});
                        },
                      ),
                      const SiteGroupTitle('التلاوة'),
                      _switchRow(
                        p,
                        'الانتقال تلقائيًا إلى السورة التالية عند الانتهاء',
                        state.autoNext,
                        (v) async {
                          await state.setAutoNext(v);
                          AudioController.i.autoNext = v;
                          if (mounted) setState(() {});
                        },
                      ),
                      _row(
                        p,
                        'وضع التشغيل الافتراضي',
                        '',
                        _pickRow(
                          p,
                          AppState.playModes.keys.toList(),
                          state.playModeLabel,
                          (v) async {
                            await state.setPlayMode(v);
                            await AudioController.i.applySaved(state);
                            if (mounted) setState(() {});
                          },
                        ),
                      ),
                      _row(
                        p,
                        'سرعة التشغيل الافتراضية',
                        '',
                        _pickRow(
                          p,
                          [for (final s in AppState.playSpeeds) '${s == s.roundToDouble() ? s.toInt() : s}×'],
                          '${state.playSpeed == state.playSpeed.roundToDouble() ? state.playSpeed.toInt() : state.playSpeed}×',
                          (v) async {
                            final sp = double.parse(v.replaceAll('×', ''));
                            await state.setPlaySpeed(sp);
                            await AudioController.i.setSpeed(sp, state: state);
                            if (mounted) setState(() {});
                          },
                        ),
                      ),
                      const SiteGroupTitle('التذكيرات'),
                      const SiteNoticeCard(
                        'تعمل التذكيرات والموقع أو التطبيق مفتوح فقط (الموقع بلا '
                        'خادم). التفاصيل الكاملة والحدود في صفحة التذكيرات.',
                      ),
                      const SizedBox(height: 10),
                      _switchRow(
                        p,
                        'تشغيل التذكيرات (الصلاة والصلاة على النبي)',
                        state.reminderOn('prayers'),
                        (v) => state.setReminderOn('prayers', v),
                      ),
                      _switchRow(
                        p,
                        'تذكير بأذكار الصباح والمساء',
                        state.reminderOn('morning') || state.reminderOn('evening'),
                        (v) async {
                          await state.setReminderOn('morning', v);
                          await state.setReminderOn('evening', v);
                          if (mounted) setState(() {});
                        },
                      ),
                      _timeRow(p, 'وقت أذكار الصباح', 'morning', '06:30'),
                      _timeRow(p, 'وقت أذكار المساء', 'evening', '17:30'),
                      _permRow(p),
                      const SizedBox(height: 10),
                      _linkTile(p, 'التذكيرات وإشعارات الصلاة',
                          () => Navigator.of(context).push(
                                MaterialPageRoute<void>(
                                  builder: (_) => const RemindersScreen(),
                                ),
                              )),
                      const SiteGroupTitle('المتابعة'),
                      _linkTile(p, 'نسيان موضع القراءة والتلاوة', () async {
                        await state.forgetReadingPosition();
                        if (!mounted) return;
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(content: Text('تم نسيان موضع القراءة.')),
                        );
                      }),
                      _linkTile(p, 'المصادر',
                          () => Navigator.of(context).push(
                                MaterialPageRoute<void>(
                                  builder: (_) => const SourcesScreen(),
                                ),
                              )),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _segmented(MaabPalette p, List<String> labels, int active,
          ValueChanged<int> onPick) =>
      Row(
        children: [
          for (var i = 0; i < labels.length; i++) ...[
            if (i > 0) const SizedBox(width: 8),
            Expanded(
              child: GestureDetector(
                onTap: () => onPick(i),
                child: Container(
                  constraints: const BoxConstraints(minHeight: 44),
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: i == active
                        ? (p.isDark
                            ? const Color(0xFFBFC8D3)
                            : const Color(0xFF263D58))
                        : p.surface,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: i == active
                          ? const Color(0xFFBFC8D3)
                          : p.border,
                    ),
                  ),
                  child: Text(
                    labels[i],
                    style: TextStyle(
                      fontFamily: MaabFonts.heading,
                      fontSize: 13.12,
                      fontWeight: FontWeight.w700,
                      color: i == active
                          ? (p.isDark ? const Color(0xFF101C2C) : Colors.white)
                          : (p.isDark ? p.text : const Color(0xFF263D58)),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ],
      );

  Widget _row(MaabPalette p, String label, String value, Widget control) =>
      Container(
        margin: const EdgeInsets.only(bottom: 10),
        padding: const EdgeInsets.fromLTRB(14, 10, 14, 6),
        decoration: BoxDecoration(
          color: p.surface,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: p.border),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    label,
                    style: TextStyle(
                      fontFamily: MaabFonts.ui,
                      fontSize: 13.5,
                      color: p.text,
                    ),
                  ),
                ),
                Text(
                  value,
                  style: TextStyle(
                    fontFamily: MaabFonts.ui,
                    fontSize: 13,
                    color: p.muted,
                  ),
                ),
              ],
            ),
            control,
          ],
        ),
      );

  Widget _reciterPicker(MaabPalette p, AppState state) {
    final list = RecitersRepo.i.list;
    final key = state.reciterKey;
    final name = list
        .where((r) => r.key == key)
        .map((r) => r.name)
        .followedBy(['ياسر الدوسري']).first;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12),
      decoration: BoxDecoration(
        color: p.surface,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: p.border),
      ),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<String>(
          value: key,
          isExpanded: true,
          dropdownColor: p.surface,
          style: TextStyle(
            fontFamily: MaabFonts.ui,
            fontSize: 13.33,
            color: p.text,
          ),
          items: [
            for (final r in list)
              DropdownMenuItem<String>(value: r.key, child: Text(r.name)),
          ],
          onChanged: (v) {
            if (v != null) state.setReciter(v);
          },
          hint: Text(name),
        ),
      ),
    );
  }

  Widget _methodPicker(MaabPalette p) {
    final current = _methods.entries
        .firstWhere((e) => e.value == PrayerSettings.method,
            orElse: () => _methods.entries.first)
        .key;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12),
      decoration: BoxDecoration(
        color: p.surface,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: p.border),
      ),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<String>(
          value: current,
          isExpanded: true,
          dropdownColor: p.surface,
          style: TextStyle(
            fontFamily: MaabFonts.ui,
            fontSize: 13.33,
            color: p.text,
          ),
          items: [
            for (final k in _methods.keys)
              DropdownMenuItem<String>(value: k, child: Text(k)),
          ],
          onChanged: (v) {
            if (v == null) return;
            setState(() => PrayerSettings.method = _methods[v]!);
          },
        ),
      ),
    );
  }

  Widget _pickRow(MaabPalette p, List<String> items, String value,
          ValueChanged<String> onPick) =>
      Container(
        padding: const EdgeInsets.symmetric(horizontal: 10),
        decoration: BoxDecoration(
          color: p.surface,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: p.border),
        ),
        child: DropdownButtonHideUnderline(
          child: DropdownButton<String>(
            value: items.contains(value) ? value : items.first,
            isExpanded: true,
            dropdownColor: p.surface,
            style: TextStyle(fontFamily: MaabFonts.ui, fontSize: 13, color: p.text),
            items: [
              for (final i in items)
                DropdownMenuItem<String>(value: i, child: Text(i)),
            ],
            onChanged: (v) {
              if (v != null) onPick(v);
            },
          ),
        ),
      );

  Widget _switchRow(MaabPalette p, String label, bool value,
          ValueChanged<bool> onChanged) =>
      Container(
        margin: const EdgeInsets.only(bottom: 8),
        padding: const EdgeInsets.symmetric(horizontal: 8),
        decoration: BoxDecoration(
          color: p.surface,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: p.border),
        ),
        child: Material(
          color: Colors.transparent,
          child: SwitchListTile(
          value: value,
          onChanged: (v) {
            onChanged(v);
            if (mounted) setState(() {});
          },
          activeThumbColor: p.goldInk,
          title: Text(
            label,
            style: TextStyle(
              fontFamily: MaabFonts.ui,
              fontSize: 13.5,
              color: p.text,
            ),
          ),
        ),
        ),
      );

  Widget _timeRow(MaabPalette p, String label, String key, String fallback) {
    final state = AppScope.of(context);
    final value = state.reminderTime(key, fallback);
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: GestureDetector(
        onTap: () async {
          final parts = value.split(':');
          final picked = await showTimePicker(
            context: context,
            initialTime: TimeOfDay(
              hour: int.tryParse(parts.first) ?? 6,
              minute: int.tryParse(parts.last) ?? 30,
            ),
          );
          if (picked == null) return;
          final v = '${picked.hour.toString().padLeft(2, '0')}:'
              '${picked.minute.toString().padLeft(2, '0')}';
          await state.setReminderTime(key, v);
          if (mounted) setState(() {});
        },
        child: Container(
          constraints: const BoxConstraints(minHeight: 44),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          decoration: BoxDecoration(
            color: p.surface,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: p.border),
          ),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  label,
                  style: TextStyle(
                    fontFamily: MaabFonts.ui,
                    fontSize: 14,
                    color: p.text,
                  ),
                ),
              ),
              Text(
                ar(value),
                style: TextStyle(
                  fontFamily: MaabFonts.ui,
                  fontSize: 14,
                  color: p.goldInk,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _permRow(MaabPalette p) => Padding(
        padding: const EdgeInsets.only(bottom: 8),
        child: GestureDetector(
          onTap: () async {
            final ok = await Reminders.i.requestPermissions();
            if (!mounted) return;
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text(ok
                    ? 'تم السماح بالإشعارات.'
                    : 'الإشعارات مرفوضة — لازم تسمح بها من إعدادات الجهاز.'),
              ),
            );
          },
          child: Container(
            constraints: const BoxConstraints(minHeight: 44),
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            decoration: BoxDecoration(
              color: p.surface,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: p.border),
            ),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    'السماح بالإشعارات',
                    style: TextStyle(
                      fontFamily: MaabFonts.ui,
                      fontSize: 14,
                      color: p.text,
                    ),
                  ),
                ),
                Icon(Icons.chevron_right_rounded, size: 18, color: p.muted),
              ],
            ),
          ),
        ),
      );

  Widget _linkTile(MaabPalette p, String label, VoidCallback onTap) => Padding(
        padding: const EdgeInsets.only(bottom: 8),
        child: GestureDetector(
          onTap: onTap,
          child: Container(
            constraints: const BoxConstraints(minHeight: 44),
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            decoration: BoxDecoration(
              color: p.surface,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: p.border),
            ),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    label,
                    style: TextStyle(
                      fontFamily: MaabFonts.ui,
                      fontSize: 14.4,
                      color: p.text,
                    ),
                  ),
                ),
                Icon(Icons.chevron_right_rounded, size: 18, color: p.muted),
              ],
            ),
          ),
        ),
      );
}
