import 'package:flutter/material.dart';

import '../../core/app_state.dart';
import '../../core/reminders.dart';
import '../../data/adhan_library.dart';
import '../../theme/maab_states.dart';
import '../../theme/maab_theme.dart';
import '../../theme/maab_widgets.dart';
import '../../widgets/adhan_limits.dart';
import '../quran/player.dart';
import '../settings/sources_screen.dart';

/// مكتبة الأذان: اختيار صوت التنبيه لكل الصلوات، وصوت خاص للفجر، مع استماع.
/// مكتبة الأذان على نظام التصميم المعتمد: المؤذن المختار فوق، شبكة الأصوات،
/// وصوت خاص للفجر، مع استماع وتجربة التنبيه.
class AdhanScreen extends StatelessWidget {
  const AdhanScreen({super.key});

  AudioItem _item(Adhan a) => AudioItem(
    id: 'adhan:${a.id}',
    title: a.name,
    subtitle: 'الأذان',
    url: a.previewUri,
  );

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    final audio = AudioController.i;
    final p = MaabTheme.paletteOf(context);
    final tt = Theme.of(context).textTheme;
    Future<void> after() => Reminders.i.rescheduleAll(state);

    return Scaffold(
      appBar: AppBar(
        title: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text('الصلاة والأذان'),
            Text(
              'أصوات المؤذنين والتنبيهات',
              style: tt.labelSmall?.copyWith(color: p.muted),
            ),
          ],
        ),
        actions: [
          IconButton(
            tooltip: 'جرّب التنبيه الآن',
            icon: const Icon(Icons.volume_up_rounded),
            onPressed: () => Reminders.i.showPrayerNow(state: state),
          ),
        ],
      ),
      body: ListenableBuilder(
        listenable: state,
        builder: (context, _) {
          final chosen = adhanById(state.adhanId);
          return ListView(
            padding: const EdgeInsets.fromLTRB(20, 6, 20, 28),
            children: [
              // المؤذن المختار
              MaabCard(
                hero: true,
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 16),
                child: Row(
                  children: [
                    AnimatedBuilder(
                      animation: audio,
                      builder: (context, _) {
                        final on =
                            chosen != null &&
                            audio.current?.id == 'adhan:${chosen.id}' &&
                            audio.player.playing;
                        return _PlayButton(
                          playing: on,
                          onTap: () {
                            if (chosen == null) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(
                                  content: Text('اختر صوتًا من القائمة الأول'),
                                ),
                              );
                              return;
                            }
                            if (audio.current?.id == 'adhan:${chosen.id}') {
                              audio.toggle();
                            } else {
                              audio.playOne(_item(chosen));
                            }
                          },
                        );
                      },
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'المؤذن المختار',
                            style: tt.labelSmall?.copyWith(
                              color: MaabColors.gold400,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            chosen?.name ?? 'تنبيه رشاد الافتراضي',
                            style: tt.titleLarge?.copyWith(color: p.onGreen),
                          ),
                          // نص ثانوي فوق البطاقة الخضراء الغامقة: كريمي شفاف مش muted.
                          Text(
                            'صوت التنبيه لكل الصلوات',
                            style: tt.labelSmall?.copyWith(
                              color: p.onGreen.withValues(alpha: 0.78),
                            ),
                          ),
                        ],
                      ),
                    ),
                    Icon(
                      Icons.graphic_eq_rounded,
                      color: p.gold.withValues(alpha: 0.5),
                      size: 34,
                    ),
                  ],
                ),
              ),
              MaabSectionHeader(
                title: 'أصوات الأذان',
                trailing: Text(
                  'لكل الصلوات',
                  style: tt.labelSmall?.copyWith(color: p.muted),
                ),
              ),
              if (kAdhans.isEmpty)
                const MaabStateView.empty(
                  title: 'مفيش أصوات أذان متاحة دلوقتي',
                  message: 'التنبيه بيستخدم صوت التنبيه الافتراضي في جهازك. أول ما تتضاف أصوات الأذان هتظهر هنا.',
                  icon: Icons.library_music_outlined,
                )
              else
                GridView.count(
                  crossAxisCount: 2,
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  mainAxisSpacing: 12,
                  crossAxisSpacing: 12,
                  childAspectRatio: 1.9,
                  children: [
                    for (final a in kAdhans)
                      MaabCard(
                        onTap: () async {
                          await state.setAdhan(a.id);
                          await after();
                        },
                        padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
                        child: Row(
                          children: [
                            AnimatedBuilder(
                              animation: audio,
                              builder: (context, _) {
                                final on =
                                    audio.current?.id == 'adhan:${a.id}' &&
                                    audio.player.playing;
                                return _PlayButton(
                                  playing: on,
                                  size: 32,
                                  onTap: () =>
                                      audio.current?.id == 'adhan:${a.id}'
                                      ? audio.toggle()
                                      : audio.playOne(_item(a)),
                                );
                              },
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    a.name,
                                    maxLines: 2,
                                    overflow: TextOverflow.ellipsis,
                                    style: tt.labelMedium?.copyWith(
                                      color: p.text,
                                    ),
                                  ),
                                  if (state.adhanId == a.id)
                                    Text(
                                      'مختار',
                                      style: tt.labelSmall?.copyWith(
                                        color: p.goldInk,
                                      ),
                                    ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                  ],
                ),
              MaabSectionHeader(
                title: 'صوت الفجر',
                trailing: Text(
                  'اختياري',
                  style: tt.labelSmall?.copyWith(color: p.muted),
                ),
              ),
              MaabCard(
                padding: const EdgeInsets.fromLTRB(14, 4, 14, 4),
                child: RadioGroup<String>(
                  groupValue: state.fajrAdhanId,
                  onChanged: (v) async {
                    if (v == null) return;
                    await state.setFajrAdhan(v);
                    await after();
                  },
                  child: Column(
                    children: [
                      for (final entry in <({String id, String label})>[
                        (id: '', label: 'نفس صوت باقي الصلوات'),
                        for (final a in kAdhans) (id: a.id, label: a.name),
                      ])
                        RadioListTile<String>(
                          dense: true,
                          value: entry.id,
                          contentPadding: EdgeInsets.zero,
                          visualDensity: const VisualDensity(vertical: -2),
                          title: Text(
                            entry.label,
                            style: tt.labelMedium?.copyWith(color: p.text),
                          ),
                        ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 12),
              OutlinedButton.icon(
                onPressed: () => Reminders.i.showPrayerNow(state: state),
                icon: Icon(
                  Icons.notifications_active_rounded,
                  color: p.goldInk,
                ),
                label: const Text('جرّب التنبيه الآن'),
              ),
              const SizedBox(height: 10),
              const _AdhanSourcesCard(),
              const SizedBox(height: 10),
              AdhanLimits(state: state),
              const SizedBox(height: 10),
              MaabCard(
                padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
                child: Row(
                  children: [
                    const MaabIconBox(icon: Icons.info_outline_rounded),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        kAdhans.isEmpty
                            ? 'مفيش أصوات أذان مضمّنة حاليًا، فالتنبيه بيستخدم صوت التنبيه الافتراضي في جهازك. التنبيه بيشتغل عند دخول الوقت إن كان إذن الإشعارات مفعّلًا، وقد يمنعه وضع عدم الإزعاج أو توفير البطارية في جهازك.'
                            : 'الأصوات مضمّنة في التطبيق وتعمل بدون إنترنت. التنبيه يشغّل الصوت كاملًا عند دخول الوقت إن كان إذن الإشعارات مفعّلًا، وقد يمنعه وضع عدم الإزعاج أو توفير البطارية في جهازك.',
                        style: tt.labelSmall?.copyWith(color: p.muted),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

/// زر تشغيل ذهبي دائري.
class _PlayButton extends StatelessWidget {
  const _PlayButton({
    required this.playing,
    required this.onTap,
    this.size = 46,
  });

  final bool playing;
  final VoidCallback onTap;
  final double size;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: MaabColors.gold400,
      shape: const CircleBorder(),
      child: InkWell(
        customBorder: const CircleBorder(),
        onTap: onTap,
        child: SizedBox(
          width: size,
          height: size,
          child: Icon(
            playing ? Icons.pause_rounded : Icons.play_arrow_rounded,
            color: MaabColors.green900,
            size: size * 0.55,
          ),
        ),
      ),
    );
  }
}

/// «مصادر الأصوات وتراخيصها»: بند يتفتح جوه الشاشة بنص الإسناد الكامل،
/// عشان الرخصة تفضل مقروءة من غير ما المستخدم يسيب شاشة الأذان.
class _AdhanSourcesCard extends StatefulWidget {
  const _AdhanSourcesCard();

  @override
  State<_AdhanSourcesCard> createState() => _AdhanSourcesCardState();
}

class _AdhanSourcesCardState extends State<_AdhanSourcesCard> {
  bool _open = false;

  @override
  Widget build(BuildContext context) {
    final p = MaabTheme.paletteOf(context);
    final tt = Theme.of(context).textTheme;
    return MaabCard(
      onTap: () => setState(() => _open = !_open),
      padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const MaabIconBox(icon: Icons.verified_rounded),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  'مصادر الأصوات وتراخيصها',
                  style: tt.labelMedium?.copyWith(color: p.text),
                ),
              ),
              Icon(
                _open
                    ? Icons.keyboard_arrow_up_rounded
                    : Icons.keyboard_arrow_down_rounded,
                size: 20,
                color: p.muted,
              ),
            ],
          ),
          if (_open) ...[
            const SizedBox(height: 10),
            Text(
              SourcesScreen.attribution,
              style: tt.labelSmall?.copyWith(color: p.text2, height: 1.9),
            ),
          ],
        ],
      ),
    );
  }
}
