import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/app_state.dart';
import '../../core/format.dart';
import '../../core/reminders.dart';
import '../../data/daily.dart';
import '../../data/quran_repo.dart';
import '../../data/khatm_progress.dart';
import '../../theme/app_theme.dart';
import '../../theme/maab_theme.dart';
import '../../theme/maab_widgets.dart';
import '../circles/circles_screens.dart' show openUrl, tile;
import '../library/library_screen.dart' show BooksScreen;
import '../quran/quran_screen.dart';
import '../quran/surah_screen.dart';
import '../worship/adhkar_screen.dart';
import '../../theme/maab_states.dart';

/// Page number -> first ayah on that page, so a reading plan can point at the
/// mushaf. Built once from the bundled Quran text.
/// سطر تقدّم صغير: عنوان + شريط + عدد.
Widget _progressRow(ThemeData theme, MaabPalette p, String label, int done, int total, Color color) {
  final v = total == 0 ? 0.0 : (done / total).clamp(0.0, 1.0);
  return Padding(
    padding: const EdgeInsets.only(top: 10),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Text(label, style: theme.textTheme.labelLarge),
            const Spacer(),
            Text('${ar(done)} / ${ar(total)}', style: theme.textTheme.labelSmall?.copyWith(color: p.muted)),
          ],
        ),
        const SizedBox(height: 6),
        ClipRRect(
          borderRadius: BorderRadius.circular(8),
          child: LinearProgressIndicator(value: v, minHeight: 7, backgroundColor: p.border, color: color),
        ),
      ],
    ),
  );
}

class _Pages {
  static final Map<int, (int, int)> _map = {};

  static (int, int) at(int page) {
    if (_map.isEmpty) {
      for (final s in QuranRepo.i.surahs) {
        for (final a in s.ayahs) {
          _map.putIfAbsent(a.page, () => (s.n, a.n));
        }
      }
    }
    return _map[page] ?? (1, 1);
  }
}

// ---------------------------------------------------------------- khatm plan

class KhatmScreen extends StatefulWidget {
  const KhatmScreen({super.key});

  @override
  State<KhatmScreen> createState() => _KhatmScreenState();
}

class _KhatmScreenState extends State<KhatmScreen> {
  final TextEditingController _days = TextEditingController();
  String? _err;

  @override
  void dispose() {
    _days.dispose();
    super.dispose();
  }

  Future<void> _start(int days) async {
    final state = AppScope.of(context);
    if (days < 1 || days > 604) {
      setState(() => _err = 'اكتب عدد أيام بين 1 و 604');
      return;
    }
    setState(() => _err = null);
    await state.startKhatm(days);
    await Reminders.i.rescheduleAll(state);
  }

  Future<void> _pickTime(AppState state) async {
    final parts = state.khatmTime.split(':');
    final initial = TimeOfDay(
      hour: int.tryParse(parts.first) ?? 20,
      minute: parts.length > 1 ? int.tryParse(parts.last) ?? 0 : 0,
    );
    final picked = await showTimePicker(context: context, initialTime: initial);
    if (picked == null) return;
    final value = '${picked.hour.toString().padLeft(2, '0')}:${picked.minute.toString().padLeft(2, '0')}';
    await state.setKhatmTime(value);
    await Reminders.i.rescheduleAll(state);
  }

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    final theme = Theme.of(context);
    final p = MaabTheme.paletteOf(context);

    if (!state.khatmActive) {
      return Scaffold(
        appBar: MaabGreenAppBar(title: 'رحلة ختم القرآن'),
        body: ListView(
          padding: const EdgeInsets.fromLTRB(18, 14, 18, 28),
          children: [
            Text(
              'حدد عدد الأيام اللي عايز تختم فيها القرآن، والتطبيق يقولك كل يوم تقرأ من صفحة كام لكام، '
              'ويحسب وردك وتقدمك، وينبهك لو فاتك يوم.',
              style: theme.textTheme.bodyMedium?.copyWith(height: 1.8),
            ),
            const SizedBox(height: 18),
            TextField(
              controller: _days,
              keyboardType: TextInputType.number,
              inputFormatters: [FilteringTextInputFormatter.digitsOnly],
              decoration: InputDecoration(
                labelText: 'عدد الأيام',
                hintText: 'مثال: 45',
                errorText: _err,
                filled: true,
                fillColor: p.surface,
                prefixIcon: const Icon(Icons.calendar_month_rounded),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(16),
                  borderSide: BorderSide.none,
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(16),
                  borderSide: BorderSide.none,
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(16),
                  borderSide: BorderSide(color: p.goldInk, width: 1.4),
                ),
              ),
            ),
            const SizedBox(height: 12),
            FilledButton.icon(
              onPressed: () => _start(int.tryParse(_days.text.trim()) ?? 0),
              icon: const Icon(Icons.flag_rounded),
              label: const Text('ابدأ الختمة'),
            ),
            const SizedBox(height: 22),
            Text('أو اختر خطة جاهزة', style: theme.textTheme.titleSmall?.copyWith(color: p.goldInk)),
            const SizedBox(height: 10),
            ...const [30, 60, 90, 180, 365].map(
              (d) => Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: tile(
                  context: context,
                  icon: Icons.flag_rounded,
                  title: 'ختمة في ${ar(d)} يومًا',
                  subtitle: 'حوالي ${ar((604 / d).ceil())} صفحة يوميًا',
                  onTap: () => _start(d),
                ),
              ),
            ),
          ],
        ),
      );
    }

    final days = state.khatmDays;
    final dayIndex = state.khatmDayIndex.clamp(0, days - 1);
    final perDay = (604 / days).ceil();
    final from = (dayIndex * perDay + 1).clamp(1, 604);
    final to = ((dayIndex + 1) * perDay).clamp(1, 604);
    final done = state.khatmDone;
    final juzDone = state.khatmJuzDone;
    final surahsDone = KhatmProgress.surahsDone(juzDone);
    final percent = (done.length / days).clamp(0.0, 1.0);
    final missed = state.khatmMissed;
    final startRef = _Pages.at(from);
    final endRef = _Pages.at(to);

    return Scaffold(
      appBar: MaabGreenAppBar(title: 'رحلة ختم القرآن',
        actions: [
          IconButton(
            tooltip: 'إعادة الختمة',
            onPressed: () async {
              await state.clearKhatm();
              await Reminders.i.rescheduleAll(state);
            },
            icon: const Icon(Icons.restart_alt_rounded),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(18, 12, 18, 28),
        children: [
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              gradient: LinearGradient(colors: [p.surfaceAlt, p.bg]),
              borderRadius: BorderRadius.circular(20),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('اليوم ${ar(dayIndex + 1)} من ${ar(days)}', style: theme.textTheme.titleMedium),
                const SizedBox(height: 6),
                Text(
                  to >= from ? 'وردك اليوم: من صفحة ${ar(from)} إلى صفحة ${ar(to)}' : 'وردك اليوم: صفحة ${ar(from)}',
                  style: theme.textTheme.bodyMedium,
                ),
                const SizedBox(height: 4),
                Text(
                  '${QuranRepo.i.surah(startRef.$1).shortName} ${ar(startRef.$2)} ← ${QuranRepo.i.surah(endRef.$1).shortName} ${ar(endRef.$2)}',
                  style: theme.textTheme.labelSmall,
                ),
                const SizedBox(height: 14),
                ClipRRect(
                  borderRadius: BorderRadius.circular(8),
                  child: LinearProgressIndicator(value: percent, minHeight: 8, backgroundColor: p.text.withValues(alpha: 0.24)),
                ),
                const SizedBox(height: 8),
                Text('أتممت ${ar(done.length)} من ${ar(days)} يومًا', style: theme.textTheme.labelSmall),
              ],
            ),
          ),
          const SizedBox(height: 14),
          Container(
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 16),
            decoration: BoxDecoration(
              color: p.surface,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: p.border),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(Icons.donut_large_rounded, size: 18, color: p.gold),
                    const SizedBox(width: 8),
                    Text('تقدّمك في المصحف', style: theme.textTheme.titleSmall?.copyWith(color: p.goldInk)),
                  ],
                ),
                _progressRow(theme, p, 'الأجزاء', juzDone.length, 30, p.text),
                _progressRow(theme, p, 'السور', surahsDone, 114, p.gold),
                const SizedBox(height: 8),
                Text(
                  '${ar(KhatmProgress.ayahsDone(juzDone))} آية من ${ar(QuranRepo.i.totalAyahs)} — '
                  '${ar((KhatmProgress.percent(juzDone) * 100).round())}٪ من المصحف',
                  style: theme.textTheme.labelSmall?.copyWith(color: p.muted),
                ),
              ],
            ),
          ),
          if (missed > 0) ...[
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
              decoration: BoxDecoration(
                color: p.goldInk.withValues(alpha: 0.14),
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: p.goldInk.withValues(alpha: 0.5)),
              ),
              child: Row(
                children: [
                  Icon(Icons.notifications_active_rounded, color: p.goldInk, size: 20),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      'فاتك ${ar(missed)} يوم من الختمة — اقرأ ورد النهاردة وزوّد شوية عشان تلحق.',
                      style: theme.textTheme.labelSmall?.copyWith(height: 1.6),
                    ),
                  ),
                ],
              ),
            ),
          ],
          const SizedBox(height: 16),
          FilledButton.icon(
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute(builder: (_) => SurahScreen(surahNumber: startRef.$1, initialAyah: startRef.$2)),
            ),
            icon: const Icon(Icons.menu_book_rounded),
            label: const Text('افتح ورد اليوم'),
          ),
          const SizedBox(height: 10),
          OutlinedButton.icon(
            onPressed: () async {
              await state.toggleKhatmDay(dayIndex);
              await Reminders.i.rescheduleAll(state);
            },
            icon: Icon(done.contains(dayIndex) ? Icons.check_circle_rounded : Icons.check_circle_outline_rounded),
            label: Text(done.contains(dayIndex) ? 'تم ورد اليوم ✓' : 'علّم ورد اليوم كمنتهٍ'),
          ),
          const SizedBox(height: 20),
          Text('علّم الأجزاء اللي خلصتها', style: theme.textTheme.titleSmall?.copyWith(color: p.goldInk)),
          const SizedBox(height: 4),
          Text(
            'دوس على الجزء بعد ما تخلصه، والتطبيق يحسب منه السور والتقدّم.',
            style: theme.textTheme.labelSmall?.copyWith(color: p.muted),
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (var j = 1; j <= 30; j++)
                InkWell(
                  borderRadius: BorderRadius.circular(12),
                  onTap: () => state.toggleKhatmJuz(j),
                  child: Container(
                    width: 54,
                    padding: const EdgeInsets.symmetric(vertical: 8),
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: juzDone.contains(j) ? p.surfaceAlt : p.bg,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: juzDone.contains(j) ? p.text : p.border),
                    ),
                    child: Column(
                      children: [
                        Text('الجزء ${ar(j)}', style: theme.textTheme.labelSmall?.copyWith(
                          color: p.text,
                          fontWeight: FontWeight.w600,
                        )),
                        const SizedBox(height: 2),
                        Icon(
                          juzDone.contains(j) ? Icons.check_circle_rounded : Icons.circle_outlined,
                          size: 14,
                          color: juzDone.contains(j) ? p.text : p.muted,
                        ),
                      ],
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 20),
          Text('تنبيه الورد اليومي', style: theme.textTheme.titleSmall?.copyWith(color: p.goldInk)),
          const SizedBox(height: 6),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            value: state.khatmRemind,
            onChanged: (v) async {
              await state.setKhatmRemind(v);
              await Reminders.i.rescheduleAll(state);
            },
            title: const Text('نبهني كل يوم بورد الختم'),
            subtitle: const Text('ولو فاتك يوم، التنبيه يقولك'),
          ),
          ListTile(
            contentPadding: EdgeInsets.zero,
            leading: Icon(Icons.schedule_rounded, color: p.goldInk),
            title: const Text('وقت التنبيه'),
            trailing: Text(state.khatmTime, style: theme.textTheme.titleMedium),
            onTap: () => _pickTime(state),
          ),
          const SizedBox(height: 18),
          Text('تقدّمك', style: theme.textTheme.titleSmall?.copyWith(color: p.goldInk)),
          const SizedBox(height: 8),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: [
              for (var i = 0; i < days; i++)
                Container(
                  width: 26,
                  height: 26,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: done.contains(i) ? p.goldInk : p.surface,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    '${i + 1}',
                    // نصّ داكن ثابت فوق الذهبي: الخلية المنجزة ذهبية في الوضعين.
                    style: TextStyle(fontSize: 10, color: done.contains(i) ? MaabColors.ink : p.muted),
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

// ------------------------------------------------------------------ daily wird

class WirdScreen extends StatelessWidget {
  const WirdScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    final theme = Theme.of(context);
    final p = MaabTheme.paletteOf(context);
    final cfg = state.wirdCfg;
    final pages = (cfg['pages'] as num?)?.toInt() ?? 1;
    final day = AppState.dayKey(DateTime.now());
    final done = state.wirdDone(day);

    final items = <({String key, String title, String sub, Widget Function() open})>[
      if (cfg['am'] == true)
        (key: 'am', title: 'أذكار الصباح', sub: 'اقرأها بعد الفجر', open: () => const AdhkarScreen()),
      if (cfg['ae'] == true)
        (key: 'ae', title: 'أذكار المساء', sub: 'بعد العصر', open: () => const AdhkarScreen()),
      (key: 'quran', title: 'قراءة ${ar(pages)} صفحة', sub: 'من المصحف', open: () => const QuranScreen()),
      if (cfg['book'] == true)
        (key: 'book', title: 'قراءة من كتاب', sub: 'من المكتبة', open: () => const BooksScreen()),
    ];

    return Scaffold(
      appBar: MaabGreenAppBar(title: 'ورد يومي'),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 10, 16, 28),
        children: [
          Text(
            'وردك ثابت كل يوم، وعلامة الإتمام تُحفظ على جهازك وتُصفَّر مع يوم جديد.',
            style: theme.textTheme.labelSmall,
          ),
          const SizedBox(height: 12),
          ...items.map(
            (it) => Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: Material(
                color: p.surface,
                borderRadius: BorderRadius.circular(16),
                child: InkWell(
                  borderRadius: BorderRadius.circular(16),
                  onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => it.open())),
                  child: Row(
                    children: [
                      Checkbox(
                        value: done.contains(it.key),
                        onChanged: (_) => state.toggleWird(day, it.key),
                      ),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(it.title, style: theme.textTheme.titleMedium?.copyWith(fontSize: 15)),
                            const SizedBox(height: 2),
                            Text(it.sub, style: theme.textTheme.labelSmall),
                          ],
                        ),
                      ),
                      const Icon(Icons.chevron_right_rounded),
                      const SizedBox(width: 8),
                    ],
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(height: 10),
          Text('إعداد الورد', style: theme.textTheme.titleSmall?.copyWith(color: p.goldInk)),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            children: [
              for (final n in const [1, 2, 3, 5])
                ChoiceChip(
                  label: Text('${ar(n)} صفحة'),
                  selected: pages == n,
                  onSelected: (_) => state.setWirdCfg({...cfg, 'pages': n}),
                ),
            ],
          ),
          const SizedBox(height: 8),
          SwitchListTile(
            value: cfg['am'] == true,
            title: const Text('أذكار الصباح'),
            onChanged: (v) => state.setWirdCfg({...cfg, 'am': v}),
          ),
          SwitchListTile(
            value: cfg['ae'] == true,
            title: const Text('أذكار المساء'),
            onChanged: (v) => state.setWirdCfg({...cfg, 'ae': v}),
          ),
          SwitchListTile(
            value: cfg['book'] == true,
            title: const Text('قراءة من كتاب'),
            onChanged: (v) => state.setWirdCfg({...cfg, 'book': v}),
          ),
        ],
      ),
    );
  }
}

// ------------------------------------------------------------------- journal

class JournalScreen extends StatelessWidget {
  const JournalScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    final theme = Theme.of(context);
    final p = MaabTheme.paletteOf(context);
    final entries = state.journalEntries;
    return Scaffold(
      appBar: MaabGreenAppBar(title: 'مفكرتي'),
      floatingActionButton: FloatingActionButton(
        onPressed: () => _add(context, state),
        child: const Icon(Icons.add_rounded),
      ),
      body: entries.isEmpty
          ? const MaabStateView.empty(
              title: 'مفكرتك فاضية',
              message: 'اكتب هنا ما تريد الرجوع إليه: فائدة، تدبر، أو سؤال.\nكل ما تكتبه يبقى على جهازك فقط.',
              icon: Symbols.edit_note,
            )
          : ListView.separated(
              padding: const EdgeInsets.fromLTRB(16, 10, 16, 90),
              itemCount: entries.length,
              separatorBuilder: (_, i) => const SizedBox(height: 10),
              itemBuilder: (context, i) {
                final e = entries[i];
                return Material(
                  color: p.surface,
                  borderRadius: BorderRadius.circular(16),
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(14, 12, 6, 8),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Text(e['type']?.toString() ?? 'فائدة', style: theme.textTheme.labelSmall?.copyWith(color: p.goldInk)),
                            const Spacer(),
                            IconButton(
                              onPressed: () => state.removeJournal(i),
                              icon: const Icon(Icons.delete_outline_rounded, size: 20),
                              tooltip: 'حذف',
                            ),
                          ],
                        ),
                        Text(e['text']?.toString() ?? '', style: theme.textTheme.bodyLarge?.copyWith(height: 1.8)),
                        if ((e['src']?.toString() ?? '').isNotEmpty) ...[
                          const SizedBox(height: 6),
                          Text('المصدر: ${e['src']}', style: theme.textTheme.labelSmall),
                        ],
                      ],
                    ),
                  ),
                );
              },
            ),
    );
  }

  Future<void> _add(BuildContext context, AppState state) async {
    final text = TextEditingController();
    final src = TextEditingController();
    var type = 'فائدة';
    const types = ['فائدة', 'تدبر', 'سؤال', 'دعاء'];
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setLocal) => AlertDialog(
          title: const Text('إضافة إلى مفكرتي'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Wrap(
                spacing: 6,
                children: types
                    .map((t) => ChoiceChip(label: Text(t), selected: type == t, onSelected: (_) => setLocal(() => type = t)))
                    .toList(),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: text,
                maxLines: 4,
                autofocus: true,
                decoration: const InputDecoration(hintText: 'اكتب ما تريد حفظه'),
              ),
              TextField(
                controller: src,
                decoration: const InputDecoration(hintText: 'المصدر (اختياري)'),
              ),
            ],
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('إلغاء')),
            FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('حفظ')),
          ],
        ),
      ),
    );
    if (ok == true && text.text.trim().isNotEmpty) {
      await state.addJournal(type, src.text.trim(), text.text.trim());
    }
    text.dispose();
    src.dispose();
  }
}

// --------------------------------------------------------------- daily cards

class CardsScreen extends StatelessWidget {
  const CardsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final p = MaabTheme.paletteOf(context);
    final ayah = Daily.i.ayahOfDay();
    final hadith = Daily.i.hadithOfDay();
    final hText = hadith?['text']?.toString() ?? '';
    final hSrc = hadith?['source']?.toString() ?? hadith?['book']?.toString() ?? '';
    final ayahText = '﴿${ayah.ayah.text}﴾\n${ayah.surah.shortName} — الآية ${ar(ayah.ayah.n)}';
    final shareText = '$ayahText\n\n$hText\n$hSrc\n\nمن تطبيق رشاد';

    return Scaffold(
      appBar: MaabGreenAppBar(title: 'بطاقات يومية'),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 28),
        children: [
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              gradient: LinearGradient(begin: Alignment.topRight, end: Alignment.bottomLeft, colors: [p.surfaceAlt, p.bg]),
              borderRadius: BorderRadius.circular(22),
            ),
            child: Column(
              children: [
                Text(ayah.ayah.text, textAlign: TextAlign.center, style: theme.textTheme.bodyLarge?.copyWith(fontFamily: AppTheme.quranFont, fontSize: 22, height: 2)),
                const SizedBox(height: 12),
                Text('${ayah.surah.shortName} — الآية ${ar(ayah.ayah.n)}', style: theme.textTheme.labelSmall),
              ],
            ),
          ),
          const SizedBox(height: 12),
          if (hText.isNotEmpty)
            Container(
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(color: p.surface, borderRadius: BorderRadius.circular(20)),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(hText, style: theme.textTheme.bodyLarge?.copyWith(height: 1.9)),
                  if (hSrc.isNotEmpty) ...[
                    const SizedBox(height: 8),
                    Text(hSrc, style: theme.textTheme.labelSmall),
                  ],
                ],
              ),
            ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: () async {
                    await Clipboard.setData(ClipboardData(text: shareText));
                    if (context.mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('تم النسخ')));
                    }
                  },
                  icon: const Icon(Icons.copy_rounded, size: 18),
                  label: const Text('نسخ'),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: FilledButton.icon(
                  onPressed: () => openUrl(context, 'https://wa.me/?text=${Uri.encodeComponent(shareText)}', fail: 'تعذّر فتح واتساب'),
                  icon: const Icon(Icons.share_rounded, size: 18),
                  label: const Text('مشاركة'),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Text(
            'البطاقة تتغيّر كل يوم: آية وحديث اليوم من المحتوى الموجود داخل التطبيق.',
            style: theme.textTheme.labelSmall,
          ),
        ],
      ),
    );
  }
}

