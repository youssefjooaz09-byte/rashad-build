import 'package:flutter/material.dart';

import '../core/format.dart';
import '../features/quran/player.dart';
import '../theme/maab_theme.dart';

/// مفتاح الملاح الجذري: الشريط يعيش فوق الملاح (في MaterialApp.builder) فلا يجد
/// Navigator ولا Overlay، فتفشل النوافذ المنبثقة وشريط السحب. نفتح النوافذ من
/// سياق الملاح، ونعطي شريط السحب Overlay خاصًا.
final GlobalKey<NavigatorState> miniNavKey = GlobalKey<NavigatorState>();

class _SeekHost extends StatefulWidget {
  const _SeekHost({required this.c});
  final AudioController c;
  @override
  State<_SeekHost> createState() => _SeekHostState();
}

class _SeekHostState extends State<_SeekHost> {
  late final OverlayEntry _entry = OverlayEntry(
    builder: (_) => _Seek(c: widget.c),
  );

  @override
  Widget build(BuildContext context) =>
      SizedBox(height: 40, child: Overlay(initialEntries: [_entry]));
}

String _clock(Duration d) => clockLatin(d);

const _modeLabels = {
  PlayMode.sequential: 'التشغيل: متتابع',
  PlayMode.repeatOne: 'التشغيل: تكرار واحد',
  PlayMode.shuffle: 'التشغيل: عشوائي',
};
const _modeIcons = {
  PlayMode.sequential: Icons.playlist_play_rounded,
  PlayMode.repeatOne: Icons.repeat_one_rounded,
  PlayMode.shuffle: Icons.shuffle_rounded,
};

/// الشريط السفلي العام: يظهر لما تشغّل أي تلاوة أو درس أو ابتهال أو إذاعة،
/// ويبقى وأنت تتنقل بين الأقسام.
class MiniPlayer extends StatelessWidget {
  const MiniPlayer({super.key});

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<bool>(
      valueListenable: playerSheetOpen,
      builder: (context, sheetOpen, _) {
        if (sheetOpen) return const SizedBox.shrink();
        final c = AudioController.i;
        return AnimatedBuilder(
          animation: c,
          builder: (context, _) {
            final item = c.current;
            if (item == null) return const SizedBox.shrink();
            return _Bar(c: c, item: item);
          },
        );
      },
    );
  }
}

class _Bar extends StatelessWidget {
  const _Bar({required this.c, required this.item});
  final AudioController c;
  final AudioItem item;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final p = MaabTheme.paletteOf(context);
    final bottom = MediaQuery.of(context).viewPadding.bottom;
    final playing = c.player.playing;
    final isDl = c.downloading.containsKey(item.id);
    final done = c.downloaded.contains(item.id);

    return Material(
      color: p.bg,
      elevation: 12,
      child: Container(
        decoration: BoxDecoration(
          border: Border(
            top: BorderSide(color: p.goldInk.withValues(alpha: 0.5)),
          ),
        ),
        padding: EdgeInsets.fromLTRB(12, 8, 12, 6 + bottom),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text.rich(
                    TextSpan(
                      children: [
                        TextSpan(
                          text: item.title,
                          style: theme.textTheme.titleSmall?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        TextSpan(
                          text: '  ${item.subtitle}',
                          style: theme.textTheme.labelSmall,
                        ),
                      ],
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                if (c.loading)
                  const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  ),
                IconButton(
                  visualDensity: VisualDensity.compact,
                  icon: const Icon(Icons.close_rounded),
                  onPressed: c.stop,
                ),
              ],
            ),
            if (c.error != null)
              Align(
                alignment: Alignment.centerRight,
                child: Text(
                  c.error!,
                  style: theme.textTheme.labelSmall?.copyWith(
                    color: p.bad,
                  ),
                ),
              ),
            if (!item.live) _SeekHost(c: c),
            SizedBox(
              width: double.infinity,
              child: Wrap(
                alignment: WrapAlignment.spaceBetween,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  IconButton.filled(
                    style: IconButton.styleFrom(
                      backgroundColor: p.goldInk,
                      // نصّ داكن ثابت فوق الذهبي: الزر الذهبي فاتح في الوضعين.
                      foregroundColor: MaabColors.ink,
                    ),
                    icon: Icon(
                      playing ? Icons.pause_rounded : Icons.play_arrow_rounded,
                    ),
                    onPressed: c.toggle,
                  ),
                  IconButton(
                    icon: const Icon(Icons.skip_next_rounded, textDirection: TextDirection.ltr),
                    onPressed: item.live ? null : c.previous,
                  ),
                  IconButton(
                    icon: const Icon(Icons.skip_previous_rounded, textDirection: TextDirection.ltr),
                    onPressed: item.live ? null : c.next,
                  ),
                  if (!item.live)
                    TextButton.icon(
                      icon: Icon(_modeIcons[c.mode], size: 18),
                      label: Text(_modeLabels[c.mode]!),
                      onPressed: c.cycleMode,
                    ),
                  if (!item.live)
                    isDl
                        ? Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 12),
                            child: SizedBox(
                              width: 22,
                              height: 22,
                              child: CircularProgressIndicator(
                                strokeWidth: 2.5,
                                value: (c.downloading[item.id] ?? 0) == 0
                                    ? null
                                    : c.downloading[item.id],
                              ),
                            ),
                          )
                        : IconButton(
                            icon: Icon(
                              done
                                  ? Icons.download_done_rounded
                                  : Icons.download_rounded,
                            ),
                            onPressed: done ? null : () => c.download(item),
                          ),
                  if (c.queue.length > 1)
                    TextButton.icon(
                      icon: const Icon(Icons.queue_music_rounded, size: 18),
                      label: const Text('القائمة'),
                      onPressed: () =>
                          _showQueue(miniNavKey.currentContext ?? context, c),
                    ),
                  TextButton.icon(
                    icon: Icon(Icons.bedtime_rounded, size: 18, color: c.sleepAt != null ? p.goldInk : null),
                    label: Text(c.sleepAt == null ? 'مؤقت النوم' : 'يتوقف ${ar(c.sleepAt!.difference(DateTime.now()).inMinutes + 1)} د'),
                    onPressed: () => _showSleep(miniNavKey.currentContext ?? context, c),
                  ),
                  TextButton.icon(
                    icon: const Icon(Icons.speed_rounded, size: 18),
                    label: Text('${ar(c.speed)}×'),
                    onPressed: () =>
                        _showSpeed(miniNavKey.currentContext ?? context, c),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _showSleep(BuildContext context, AudioController c) {
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      builder: (ctx) => SafeArea(
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          for (final m in const [10, 20, 30, 45, 60, 90])
            ListTile(
              dense: true,
              title: Text('بعد ${ar(m)} دقيقة'),
              onTap: () {
                c.setSleep(Duration(minutes: m));
                Navigator.of(ctx).pop();
              },
            ),
          if (c.sleepAt != null)
            ListTile(
              dense: true,
              leading: const Icon(Icons.close_rounded),
              title: const Text('إلغاء المؤقت'),
              onTap: () {
                c.setSleep(null);
                Navigator.of(ctx).pop();
              },
            ),
        ]),
      ),
    );
  }

  void _showSpeed(BuildContext context, AudioController c) {
    final p = MaabTheme.paletteOf(context);
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      builder: (ctx) => SafeArea(
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              for (final s in const [0.5, 0.75, 1.0, 1.25, 1.5, 2.0])
                ListTile(
                  dense: true,
                  title: Text('${ar(s)}×'),
                  trailing: c.speed == s
                      ? Icon(Icons.check_rounded, color: p.goldInk)
                      : null,
                  onTap: () {
                    c.setSpeed(s);
                    Navigator.of(ctx).pop();
                  },
                ),
            ],
          ),
        ),
      ),
    );
  }

  void _showQueue(BuildContext context, AudioController c) {
    final p = MaabTheme.paletteOf(context);
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      builder: (ctx) => DraggableScrollableSheet(
        expand: false,
        initialChildSize: 0.6,
        maxChildSize: 0.92,
        builder: (ctx, controller) => AnimatedBuilder(
          animation: c,
          builder: (ctx, _) => ListView.builder(
            controller: controller,
            itemCount: c.queue.length,
            itemBuilder: (ctx, i) {
              final it = c.queue[i];
              final cur = i == c.index;
              return ListTile(
                dense: true,
                leading: Icon(
                  cur ? Icons.graphic_eq_rounded : Icons.play_arrow_outlined,
                  color: cur ? p.goldInk : null,
                ),
                title: Text(
                  it.title,
                  style: TextStyle(
                    fontWeight: cur ? FontWeight.w700 : FontWeight.w400,
                  ),
                ),
                subtitle: Text(it.subtitle),
                onTap: () {
                  c.jumpTo(i);
                  Navigator.of(ctx).pop();
                },
              );
            },
          ),
        ),
      ),
    );
  }
}

class _Seek extends StatelessWidget {
  const _Seek({required this.c});
  final AudioController c;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return StreamBuilder<Duration?>(
      stream: c.player.durationStream,
      builder: (context, dsnap) {
        // نفس مصدر الشاشة الكبيرة: القيمة الحيّة من المشغّل، مش آخر قيمة محفوظة.
        final total = c.player.duration ?? dsnap.data ?? Duration.zero;
        return StreamBuilder<Duration>(
          stream: c.player.positionStream,
          builder: (context, psnap) {
            final pos = c.player.position;
            final max = total.inMilliseconds.toDouble();
            final value = pos.inMilliseconds.toDouble().clamp(
              0.0,
              max <= 0 ? 1.0 : max,
            );
            return Row(
              children: [
                Text(_clock(pos), style: theme.textTheme.labelSmall),
                Expanded(
                  child: SliderTheme(
                    data: SliderTheme.of(context).copyWith(
                      trackHeight: 3,
                      thumbShape: const RoundSliderThumbShape(
                        enabledThumbRadius: 7,
                      ),
                    ),
                    child: Slider(
                      value: value,
                      max: max <= 0 ? 1.0 : max,
                      onChanged: max <= 0
                          ? null
                          : (v) => c.player.seek(
                              Duration(milliseconds: v.round()),
                            ),
                    ),
                  ),
                ),
                Text(_clock(total), style: theme.textTheme.labelSmall),
              ],
            );
          },
        );
      },
    );
  }
}

