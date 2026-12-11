import 'package:flutter/material.dart';

import '../quran/player.dart';

import 'package:url_launcher/url_launcher.dart';
import 'package:youtube_player_iframe/youtube_player_iframe.dart';

import '../../core/format.dart';
import '../../data/extra_repo.dart';
import '../../data/remote_lessons.dart';
import '../../data/quran_repo.dart';
import '../../theme/maab_theme.dart';
import '../../theme/maab_widgets.dart';
import '../../theme/maab_states.dart';

Future<void> openUrl(BuildContext context, String url, {String? fail}) async {
  final ok = await launchUrl(
    Uri.parse(url),
    mode: LaunchMode.externalApplication,
  );
  if (!ok && context.mounted) {
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(fail ?? 'تعذّر فتح الرابط')));
  }
}

Widget tile({
  required BuildContext context,
  required IconData icon,
  required String title,
  String? subtitle,
  String? trailing,
  VoidCallback? onTap,
}) {
  final theme = Theme.of(context);
  final p = MaabTheme.paletteOf(context);
  return Padding(
    padding: const EdgeInsets.only(bottom: MaabSpace.sm),
    child: Material(
      color: p.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(MaabRadius.card),
        side: BorderSide(color: p.border),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
          child: Row(
            children: [
              MaabIconBox(icon: icon, size: 40),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: theme.textTheme.titleSmall
                          ?.copyWith(color: p.text, fontWeight: FontWeight.w600),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    if (subtitle != null) ...[
                      const SizedBox(height: 2),
                      Text(
                        subtitle,
                        style: theme.textTheme.labelSmall
                            ?.copyWith(color: p.muted),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ],
                ),
              ),
              if (trailing != null)
                Text(trailing, style: theme.textTheme.labelSmall?.copyWith(color: p.goldInk)),
              Icon(Icons.chevron_right_rounded, size: 20, color: p.muted),
            ],
          ),
        ),
      ),
    ),
  );
}

// ------------------------------------------------------------------ scholars

class ScholarsScreen extends StatelessWidget {
  const ScholarsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final list = ExtraRepo.i.scholars;
    return Scaffold(
      appBar: MaabGreenAppBar(title: 'سير العلماء'),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 28),
        children: [
          Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: Text(
              'مقتطفات حرفية من «سير أعلام النبلاء» للحافظ الذهبي كما نُسخت في ويكي مصدر، دون إضافة أو تعديل. '
              'لم تُكتب سيرة أحد من الذاكرة؛ النص الكامل في الرابط.',
              style: theme.textTheme.labelSmall,
            ),
          ),
          ...list.map(
            (s) => Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: tile(
                context: context,
                icon: Icons.history_edu_rounded,
                title: s.name,
                subtitle: 'مقتطفات من كلامه',
                onTap: () => Navigator.of(context).push(
                  MaterialPageRoute(builder: (_) => ScholarScreen(scholar: s)),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class ScholarScreen extends StatelessWidget {
  const ScholarScreen({super.key, required this.scholar});
  final Scholar scholar;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(title: Text(scholar.name)),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(18, 12, 18, 30),
        children: [
          Text(
            scholar.name,
            style: theme.textTheme.headlineSmall,
          ),
          const SizedBox(height: 12),
          ...scholar.excerpt.map(
            (p) => Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: Text(
                p,
                style: theme.textTheme.bodyLarge?.copyWith(height: 1.9),
              ),
            ),
          ),
          const SizedBox(height: 8),
          OutlinedButton.icon(
            onPressed: () =>
                openUrl(context, scholar.url, fail: 'تعذّر فتح ويكي مصدر'),
            icon: const Icon(Icons.open_in_new_rounded, size: 18),
            label: const Text('النص الكامل على ويكي مصدر'),
          ),
        ],
      ),
    );
  }
}

// -------------------------------------------------------------- sheikh lessons

// ------------------------------------------------- in-app youtube lesson player

class LessonPlayerScreen extends StatefulWidget {
  const LessonPlayerScreen({super.key, required this.lesson});
  final Lesson lesson;

  @override
  State<LessonPlayerScreen> createState() => _LessonPlayerScreenState();
}

class _LessonPlayerScreenState extends State<LessonPlayerScreen> {
  late final YoutubePlayerController _c = YoutubePlayerController.fromVideoId(
    videoId: widget.lesson.id,
    autoPlay: true,
    params: const YoutubePlayerParams(
      showControls: true,
      showFullscreenButton: true,
      interfaceLanguage: 'ar',
      captionLanguage: 'ar',
      strictRelatedVideos: true,
    ),
  );

  @override
  void dispose() {
    _c.close();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final l = widget.lesson;
    return Scaffold(
      appBar: MaabGreenAppBar(title: 'درس'),
      body: ListView(
        children: [
          YoutubePlayer(controller: _c),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(l.title, style: theme.textTheme.titleMedium),
                const SizedBox(height: 6),
                Text(
                  '${l.author} · ${l.group}',
                  style: theme.textTheme.labelSmall,
                ),
                const SizedBox(height: 16),
                Text(
                  'لو الدرس مش بيفتح هنا، افتحه على يوتيوب.',
                  style: theme.textTheme.labelSmall,
                ),
                TextButton.icon(
                  onPressed: () =>
                      openUrl(context, l.url, fail: 'تعذّر فتح يوتيوب'),
                  icon: const Icon(Icons.open_in_new_rounded, size: 18),
                  label: const Text('افتح على يوتيوب'),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class LessonsScreen extends StatefulWidget {
  const LessonsScreen({super.key});
  @override
  State<LessonsScreen> createState() => _LessonsScreenState();
}

class _LessonsScreenState extends State<LessonsScreen> {
  String _author = '';
  String _q = '';
  bool _remoteFailed = false;

  @override
  void initState() {
    super.initState();
    _loadRemote();
  }

  /// دروس الشيخين تُجلب من الموقع؛ لو فشل الجلب نعرض سطر إعادة المحاولة.
  void _loadRemote() {
    _remoteFailed = false;
    RemoteLessons.i.refresh().whenComplete(() {
      if (!mounted) return;
      setState(() => _remoteFailed = RemoteLessons.i.sheikhs.isEmpty);
    });
  }

  @override
  Widget build(BuildContext context) {
    final all = ExtraRepo.i.lessons;
    final list = all
        .where(
          (l) =>
              (_author.isEmpty || l.author == _author) &&
              (_q.isEmpty || l.title.contains(_q) || l.group.contains(_q)),
        )
        .toList();
    // دروس الشيخين من الموقع تظهر كصفوف في أول القائمة، مش شرائح مخفية.
    final site = _q.isEmpty ? RemoteLessons.i.sheikhs : const <RemoteSheikh>[];
    final header = site.isEmpty ? 0 : 1 + site.length;
    return Scaffold(
      appBar: MaabGreenAppBar(title: 'دروس الشيوخ'),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
            child: TextField(
              decoration: const InputDecoration(
                hintText: 'ابحث في الدروس',
                prefixIcon: Icon(Icons.search_rounded),
              ),
              onChanged: (v) => setState(() => _q = v.trim()),
            ),
          ),
          SizedBox(
            height: 46,
            child: ListView(
              key: const Key('lesson-authors'),
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.fromLTRB(16, 6, 16, 0),
              children: [
                Padding(
                  padding: const EdgeInsets.only(left: 8),
                  child: ChoiceChip(
                    label: const Text('الكل'),
                    selected: _author.isEmpty,
                    onSelected: (_) => setState(() => _author = ''),
                  ),
                ),
                ...ExtraRepo.i.lessonAuthors.map(
                  (a) => Padding(
                    padding: const EdgeInsets.only(left: 8),
                    child: ChoiceChip(
                      label: Text(a),
                      selected: _author == a,
                      onSelected: (_) => setState(() => _author = a),
                    ),
                  ),
                ),
              ],
            ),
          ),
          if (_remoteFailed)
            MaabStateBanner(
              message: 'تعذّر تحميل دروس الشيخين من الموقع. محتاجة إنترنت.',
              retryLabel: 'إعادة المحاولة',
              onRetry: () => setState(_loadRemote),
            ),
          Expanded(
            child: ListView.separated(
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
              itemCount: (header + list.length) == 0 ? 1 : header + list.length,
              separatorBuilder: (_, i) => const SizedBox(height: 8),
              itemBuilder: (context, i) {
                if (header + list.length == 0) {
                  return const MaabStateView.empty(
                    title: 'مفيش دروس بالاسم ده',
                    message: 'جرّب كلمة تانية أو اختار شيخ تاني.',
                    icon: Symbols.search_off,
                  );
                }
                if (i < header) {
                  if (i == 0) {
                    return Padding(
                      padding: const EdgeInsets.fromLTRB(2, 8, 2, 0),
                      child: Text(
                        'دروس من الموقع',
                        style: Theme.of(context).textTheme.titleSmall,
                      ),
                    );
                  }
                  final sh = site[i - 1];
                  return tile(
                    context: context,
                    icon: Icons.video_library_rounded,
                    title: sh.name,
                    subtitle: 'سلاسل دروس تُحمَّل من الموقع',
                    onTap: () => Navigator.of(context).push(
                      MaterialPageRoute(
                        builder: (_) => _SheikhScreen(sheikh: sh),
                      ),
                    ),
                  );
                }
                final l = list[i - header];
                return tile(
                  context: context,
                  icon: Icons.play_circle_fill_rounded,
                  title: l.title,
                  subtitle: '${l.author} · ${l.group}',
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (_) => LessonPlayerScreen(lesson: l),
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

class FullMushafScreen extends StatefulWidget {
  const FullMushafScreen({super.key, required this.name, required this.base});
  final String name;
  final String base;

  @override
  State<FullMushafScreen> createState() => _FullMushafScreenState();
}

class _FullMushafScreenState extends State<FullMushafScreen> {
  final AudioController _audio = AudioController.i;

  String _url(int n) => '${widget.base}${n.toString().padLeft(3, '0')}.mp3';

  Future<void> _play(int idx) {
    final all = QuranRepo.i.surahs;
    return _audio.playQueue([
      for (final s in all)
        AudioItem(
          id: _url(s.n),
          title: 'سورة ${s.shortName}',
          subtitle: widget.name,
          url: _url(s.n),
        ),
    ], idx);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final p = MaabTheme.paletteOf(context);
    return Scaffold(
      appBar: AppBar(title: Text(widget.name)),
      body: AnimatedBuilder(
        animation: _audio,
        builder: (context, _) => ListView.builder(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 28),
          itemCount: QuranRepo.i.surahs.length,
          itemBuilder: (context, i) {
            final s = QuranRepo.i.surahs[i];
            final cur = _audio.current?.id == _url(s.n);
            final playing = cur && _audio.player.playing;
            return ListTile(
              dense: true,
              leading: Icon(
                playing
                    ? Icons.pause_circle_filled_rounded
                    : Icons.play_circle_outline_rounded,
                color: p.goldInk,
              ),
              title: Text(
                '${s.n}. ${s.shortName}',
                style: theme.textTheme.bodyMedium,
              ),
              onTap: () => cur ? _audio.toggle() : _play(i),
            );
          },
        ),
      ),
    );
  }
}

/// سلاسل شيخ محمّل من الموقع، ثم فيديوهات كل سلسلة، ثم «فيديوهات أخرى» بالملفات.
class _SheikhSeries extends StatelessWidget {
  const _SheikhSeries({required this.sheikh, required this.query});
  final RemoteSheikh sheikh;
  final String query;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final series = [
      for (final s in sheikh.series)
        if (query.isEmpty || s.title.contains(query)) s,
    ];
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
      children: [
        for (final s in series)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: tile(
              context: context,
              icon: Icons.video_library_rounded,
              title: s.title,
              subtitle: 'سلسلة دروس',
              onTap: () => Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => _VideoListScreen(
                    title: s.title,
                    sheikh: sheikh,
                    videos: s.videos,
                    group: s.title,
                  ),
                ),
              ),
            ),
          ),
        if (sheikh.otherChunks > 0 && query.isEmpty) ...[
          Padding(
            padding: const EdgeInsets.fromLTRB(2, 8, 2, 6),
            child: Text('فيديوهات أخرى', style: theme.textTheme.titleSmall),
          ),
          for (var n = 1; n <= sheikh.otherChunks; n++)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: tile(
                context: context,
                icon: Icons.folder_open_rounded,
                title: 'فيديوهات أخرى ${ar(n)}',
                subtitle: 'تُحمَّل عند الفتح',
                onTap: () => Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => _VideoListScreen(
                      title: 'فيديوهات أخرى ${ar(n)}',
                      sheikh: sheikh,
                      chunk: n,
                      group: 'فيديوهات أخرى',
                    ),
                  ),
                ),
              ),
            ),
        ],
      ],
    );
  }
}

class _VideoListScreen extends StatefulWidget {
  const _VideoListScreen({
    required this.title,
    required this.sheikh,
    required this.group,
    this.videos,
    this.chunk,
  });
  final String title;
  final RemoteSheikh sheikh;
  final String group;
  final List<RemoteVideo>? videos;
  final int? chunk;

  @override
  State<_VideoListScreen> createState() => _VideoListScreenState();
}

class _VideoListScreenState extends State<_VideoListScreen> {
  List<RemoteVideo>? _videos;
  String _q = '';

  @override
  void initState() {
    super.initState();
    _videos = widget.videos;
    if (_videos == null) {
      RemoteLessons.i.other(widget.sheikh.key, widget.chunk!).then((v) {
        if (mounted) setState(() => _videos = v);
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final all = _videos;
    final list = all == null
        ? const <RemoteVideo>[]
        : [
            for (final v in all)
              if (_q.isEmpty || v.title.contains(_q)) v,
          ];
    return Scaffold(
      appBar: AppBar(title: Text(widget.title)),
      body: all == null
          ? const Center(child: CircularProgressIndicator())
          : all.isEmpty
          ? const Center(
              child: Padding(
                padding: EdgeInsets.all(24),
                child: Text(
                  'تعذّر تحميل القائمة. تحقق من الإنترنت وجرّب مرة أخرى.',
                  textAlign: TextAlign.center,
                ),
              ),
            )
          : Column(
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
                  child: TextField(
                    decoration: const InputDecoration(
                      hintText: 'ابحث في الفيديوهات',
                      prefixIcon: Icon(Icons.search_rounded),
                    ),
                    onChanged: (v) => setState(() => _q = v.trim()),
                  ),
                ),
                Expanded(
                  child: ListView.separated(
                    padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
                    itemCount: list.length,
                    separatorBuilder: (_, i) => const SizedBox(height: 8),
                    itemBuilder: (context, i) {
                      final v = list[i];
                      return tile(
                        context: context,
                        icon: Icons.play_circle_fill_rounded,
                        title: v.title,
                        subtitle: widget.sheikh.name,
                        onTap: () => Navigator.of(context).push(
                          MaterialPageRoute<void>(
                            builder: (_) => LessonPlayerScreen(
                              lesson: widget.sheikh.lesson(v, widget.group),
                            ),
                          ),
                        ),
                      );
                    },
                  ),
                ),
              ],
            ),
    );
  }
}

/// شاشة شيخ واحد: بحث في أسماء سلاسله، ثم مجلدات «فيديوهات أخرى».
class _SheikhScreen extends StatefulWidget {
  const _SheikhScreen({required this.sheikh});
  final RemoteSheikh sheikh;

  @override
  State<_SheikhScreen> createState() => _SheikhScreenState();
}

class _SheikhScreenState extends State<_SheikhScreen> {
  String _q = '';

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(widget.sheikh.name)),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
            child: TextField(
              decoration: const InputDecoration(
                hintText: 'ابحث في السلاسل',
                prefixIcon: Icon(Icons.search_rounded),
              ),
              onChanged: (v) => setState(() => _q = v.trim()),
            ),
          ),
          Expanded(
            child: _SheikhSeries(sheikh: widget.sheikh, query: _q),
          ),
        ],
      ),
    );
  }
}

