import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/app_state.dart';
import '../../core/format.dart';
import '../../theme/maab_theme.dart';
import '../../theme/maab_widgets.dart';

/// السبحة الإلكترونية — شاشة خضراء غامقة في الوضعين حسب التصميم المعتمد:
/// حلقة ٢٤٨، عدّاد كبير، أهداف ٣٣/٩٩/١٠٠٠، تراجع وتصفير، سجل أسبوعي،
/// وهدف يومي بشريط تقدّم.
class TasbihScreen extends StatefulWidget {
  const TasbihScreen({super.key});

  static const presets = <({String text, String short, int target})>[
    (text: 'سُبْحَانَ اللَّهِ', short: 'سبحان الله', target: 33),
    (text: 'الْحَمْدُ لِلَّهِ', short: 'الحمد لله', target: 33),
    (text: 'اللَّهُ أَكْبَرُ', short: 'الله أكبر', target: 34),
    (text: 'لَا إِلَهَ إِلَّا اللَّهُ', short: 'لا إله إلا الله', target: 100),
    (text: 'أَسْتَغْفِرُ اللَّهَ', short: 'أستغفر الله', target: 100),
  ];

  @override
  State<TasbihScreen> createState() => _TasbihScreenState();
}

class _TasbihScreenState extends State<TasbihScreen> {
  int _index = 0;

  @override
  Widget build(BuildContext context) {
    // الشاشة خضراء غامقة في الوضعين، فبنفرض لوحة الغامق جوّاها.
    return Theme(
      data: MaabTheme.dark(),
      child: Builder(builder: _build),
    );
  }

  Widget _build(BuildContext context) {
    final state = AppScope.of(context);
    final theme = Theme.of(context);
    final p = MaabPalette.dark;
    final target = state.tasbihTarget;
    final preset = TasbihScreen.presets[_index];
    final today = state.countOn(DateTime.now());
    final yesterday = state.countOn(
      DateTime(DateTime.now().year, DateTime.now().month, DateTime.now().day - 1),
    );
    final goal = state.tasbihGoal;
    final streak = state.tasbihStreak;

    return Scaffold(
      appBar: MaabGreenAppBar(title: 'السبحة الإلكترونية',
        actions: [
          IconButton(
            tooltip: 'سجل التسبيح',
            onPressed: () => _showLog(context, state),
            icon: const Icon(Icons.history_rounded),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(18, 6, 18, 28),
        children: [
          // ---- أذكار جاهزة ----
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (var i = 0; i < TasbihScreen.presets.length; i++)
                _Pill(
                  label: TasbihScreen.presets[i].short,
                  selected: i == _index,
                  onTap: () {
                    setState(() => _index = i);
                    state.setTasbihTarget(TasbihScreen.presets[i].target);
                  },
                ),
            ],
          ),
          const SizedBox(height: 22),
          // ---- الحلقة والعدّاد ----
          Center(
            child: GestureDetector(
              onTap: () {
                HapticFeedback.selectionClick();
                state.bumpTasbih();
              },
              child: MaabRing(
                value: goal == 0 ? 0 : (today / goal).clamp(0.0, 1.0),
                size: 248,
                strokeWidth: 10,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      ar(today),
                      style: const TextStyle(
                        fontFamily: MaabFonts.ui,
                        fontSize: 56,
                        fontWeight: FontWeight.w700,
                        height: 1.1,
                        color: MaabColors.onGreen,
                      ),
                    ),
                    Text(
                      '/ ${ar(goal)}',
                      textDirection: TextDirection.ltr,
                      style: const TextStyle(
                        fontFamily: MaabFonts.ui,
                        fontSize: 18,
                        color: MaabColors.gold400,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      'المستهدف اليومي · أضغط للتسبيح',
                      style: theme.textTheme.labelSmall?.copyWith(color: p.muted),
                    ),
                  ],
                ),
              ),
            ),
          ),
          const SizedBox(height: 14),
          Center(
            child: Text(
              preset.text,
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontFamily: MaabFonts.scripture,
                fontSize: 19,
                height: 1.7,
                color: MaabColors.onGreen,
              ),
            ),
          ),
          const SizedBox(height: 18),
          // ---- الأهداف ----
          Center(
            child: Wrap(
              spacing: 10,
              children: [33, 99, 1000].map((t) {
                return _Pill(
                  label: ar(t),
                  selected: t == target,
                  onTap: () => state.setTasbihTarget(t),
                );
              }).toList(),
            ),
          ),
          const SizedBox(height: 18),
          // ---- تراجع وتصفير ----
          Row(
            children: [
              Expanded(
                child: _ActionButton(
                  icon: Icons.undo_rounded,
                  label: 'تراجع',
                  onTap: state.undoTasbih,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _ActionButton(
                  icon: Icons.restart_alt_rounded,
                  label: 'تصفير',
                  onTap: state.resetTasbih,
                ),
              ),
            ],
          ),
          const SizedBox(height: 22),
          // ---- السجل الأسبوعي ----
          MaabCard(
            hero: true,
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
            child: Column(
              children: [
                Row(
                  children: [
                    Flexible(
                      child: Text('سجل التسبيح',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.titleSmall
                              ?.copyWith(color: MaabColors.onGreen)),
                    ),
                    const SizedBox(width: 8),
                    Flexible(
                      child: Text('هذا الأسبوع',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          textAlign: TextAlign.end,
                          style: theme.textTheme.labelSmall?.copyWith(color: p.muted)),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                _WeekBars(state: state),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: Text('$streak أيام متتالية',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.labelSmall
                              ?.copyWith(color: MaabColors.gold400)),
                    ),
                    Text('${ar(yesterday)} أمس',
                        style: theme.textTheme.labelSmall?.copyWith(color: p.muted)),
                    const SizedBox(width: 10),
                    Text('${ar(today)} اليوم',
                        style: theme.textTheme.labelSmall?.copyWith(color: p.muted)),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          // ---- هدف اليوم ----
          MaabCard(
            hero: true,
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
            child: Column(
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text('هدف اليوم ${ar(goal)} تسبيحة',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.titleSmall
                              ?.copyWith(color: MaabColors.onGreen)),
                    ),
                    Text('${ar(today)}/${ar(goal)}',
                        style: theme.textTheme.labelSmall
                            ?.copyWith(color: MaabColors.gold400)),
                  ],
                ),
                const SizedBox(height: 10),
                MaabProgressBar(
                  value: goal == 0 ? 0 : today / goal,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  void _showLog(BuildContext context, AppState state) {
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      builder: (ctx) {
        final p = MaabPalette.dark;
        final days = List<DateTime>.generate(
          14,
          (i) => DateTime(
              DateTime.now().year, DateTime.now().month, DateTime.now().day - i),
        );
        return SafeArea(
          child: ListView(
            shrinkWrap: true,
            padding: const EdgeInsets.fromLTRB(18, 0, 18, 18),
            children: [
              Text('سجل التسبيح',
                  style: Theme.of(ctx).textTheme.titleMedium),
              const SizedBox(height: 10),
              for (final d in days)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 4),
                  child: Row(
                    children: [
                      Text(arabicDate(d),
                          style: Theme.of(ctx).textTheme.bodySmall),
                      const Spacer(),
                      Text('${ar(state.countOn(d))} تسبيحة',
                          style: Theme.of(ctx)
                              .textTheme
                              .labelSmall
                              ?.copyWith(color: p.goldInk)),
                    ],
                  ),
                ),
            ],
          ),
        );
      },
    );
  }
}

/// شريحة بحجم ٣٢: المختارة بحدّ ذهبي ونصّ ذهبي.
class _Pill extends StatelessWidget {
  const _Pill({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final p = MaabPalette.dark;
    return Material(
      color: p.surface,
      shape: StadiumBorder(
        side: BorderSide(
          color: selected ? MaabColors.gold500 : p.border,
          width: selected ? 1.4 : 1,
        ),
      ),
      child: InkWell(
        customBorder: const StadiumBorder(),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
          child: Text(
            label,
            style: Theme.of(context).textTheme.labelSmall?.copyWith(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: selected ? MaabColors.gold400 : p.text2,
                ),
          ),
        ),
      ),
    );
  }
}

class _ActionButton extends StatelessWidget {
  const _ActionButton({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final p = MaabPalette.dark;
    return Material(
      color: p.surface,
      borderRadius: BorderRadius.circular(MaabRadius.button),
      child: InkWell(
        borderRadius: BorderRadius.circular(MaabRadius.button),
        onTap: onTap,
        child: SizedBox(
          height: MaabSize.buttonHeight,
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, size: 17, color: MaabColors.gold400),
              const SizedBox(width: 6),
              Text(label,
                  style: Theme.of(context).textTheme.labelLarge?.copyWith(
                      fontSize: 12.5, color: MaabColors.onGreen)),
            ],
          ),
        ),
      ),
    );
  }
}

class _WeekBars extends StatelessWidget {
  const _WeekBars({required this.state});
  final AppState state;

  static const _names = <String>[
    'اثن', 'ثلا', 'أرب', 'خمي', 'جمع', 'سبت', 'أحد', //
  ];

  @override
  Widget build(BuildContext context) {
    final p = MaabPalette.dark;
    final days = List<DateTime>.generate(
      7,
      (i) => DateTime(
          DateTime.now().year, DateTime.now().month, DateTime.now().day - 6 + i),
    );
    final counts = days.map(state.countOn).toList();
    final max = counts.fold<int>(1, (a, b) => b > a ? b : a);
    return Row(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        for (var i = 0; i < 7; i++)
          Expanded(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 3),
              child: Column(
                children: [
                  Container(
                    height: 8 + 46 * (counts[i] / max),
                    decoration: BoxDecoration(
                      gradient: counts[i] == 0
                          ? null
                          : MaabGradients.buttonGold,
                      color: counts[i] == 0 ? p.surfaceAlt : null,
                      borderRadius: BorderRadius.circular(6),
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    _names[days[i].weekday - 1],
                    style: Theme.of(context)
                        .textTheme
                        .labelSmall
                        ?.copyWith(fontSize: 9.5, color: p.muted),
                  ),
                ],
              ),
            ),
          ),
      ],
    );
  }
}

