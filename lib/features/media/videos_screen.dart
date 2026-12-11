import 'package:flutter/material.dart';
import 'package:video_player/video_player.dart';

import '../../core/format.dart';
import '../../data/content.dart';
import '../../theme/maab_theme.dart';
import '../../theme/maab_widgets.dart';
import '../../theme/maab_states.dart';

class VideosScreen extends StatefulWidget {
  const VideosScreen({super.key});
  @override
  State<VideosScreen> createState() => _VideosScreenState();
}

class _VideosScreenState extends State<VideosScreen> {
  String _query = '';

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final p = MaabTheme.paletteOf(context);
    final items = ContentRepo.i.videos
        .where((v) => _query.isEmpty || v.t.contains(_query) || v.a.contains(_query))
        .toList();
    return Scaffold(
      appBar: MaabGreenAppBar(title: 'الدروس المرئية'),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
            child: TextField(
              onChanged: (v) => setState(() => _query = v.trim()),
              decoration: const InputDecoration(hintText: 'ابحث عن درس أو شيخ', prefixIcon: Icon(Icons.search_rounded)),
            ),
          ),
          Expanded(
            child: items.isEmpty
                ? const MaabStateView.empty(
                    title: 'مفيش فيديوهات هنا',
                    message: 'جرّب كلمة تانية في البحث.',
                    icon: Symbols.video_library,
                  )
                : ListView.separated(
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 28),
              itemCount: items.length,
              separatorBuilder: (_, i) => const SizedBox(height: 8),
              itemBuilder: (context, i) {
                final v = items[i];
                return Material(
                  color: p.surface,
                  borderRadius: BorderRadius.circular(14),
                  child: InkWell(
                    borderRadius: BorderRadius.circular(14),
                    onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => VideoCourseScreen(course: v))),
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(14, 10, 14, 10),
                      child: Row(
                        children: [
                          const MaabDisc(Icons.play_circle_outline_rounded),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(v.t, style: theme.textTheme.titleSmall?.copyWith(fontSize: 15)),
                                const SizedBox(height: 2),
                                Text(v.a, style: theme.textTheme.labelSmall),
                              ],
                            ),
                          ),
                          const MaabChevron(),
                        ],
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

class VideoCourseScreen extends StatelessWidget {
  const VideoCourseScreen({super.key, required this.course});
  final VideoCourse course;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final p = MaabTheme.paletteOf(context);
    return Scaffold(
      appBar: MaabGreenAppBar(title: course.t),
      body: ListView.separated(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 28),
        itemCount: course.lessons.length,
        separatorBuilder: (_, i) => const Divider(height: 1),
        itemBuilder: (context, i) {
          final l = course.lessons[i];
          return ListTile(
            contentPadding: const EdgeInsets.symmetric(horizontal: 4),
            leading: SizedBox(
              width: 34,
              child: Text(ar(i + 1), textAlign: TextAlign.center, style: TextStyle(color: p.goldInk, fontWeight: FontWeight.w700)),
            ),
            title: Text(l.t, style: theme.textTheme.bodyLarge),
            subtitle: Text('${l.mb.toStringAsFixed(0)} م.ب · يحتاج إنترنت', style: theme.textTheme.labelSmall),
            trailing: const Icon(Icons.play_arrow_rounded),
            onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => VideoPlayerScreen(title: l.t, url: l.url))),
          );
        },
      ),
    );
  }
}

class VideoPlayerScreen extends StatefulWidget {
  const VideoPlayerScreen({super.key, required this.title, required this.url});
  final String title;
  final String url;

  @override
  State<VideoPlayerScreen> createState() => _VideoPlayerScreenState();
}

class _VideoPlayerScreenState extends State<VideoPlayerScreen> {
  VideoPlayerController? _controller;
  String? _error;

  @override
  void initState() {
    super.initState();
    _init();
  }

  Future<void> _init() async {
    final controller = VideoPlayerController.networkUrl(Uri.parse(widget.url));
    _controller = controller;
    try {
      await controller.initialize().timeout(const Duration(seconds: 25));
      await controller.play();
      if (mounted) setState(() {});
    } catch (e) {
      if (mounted) setState(() => _error = 'تعذر تشغيل الفيديو — تحقق من الاتصال بالإنترنت');
    }
  }

  @override
  void dispose() {
    _controller?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = _controller;
    final p = MaabTheme.paletteOf(context);
    return Scaffold(
      backgroundColor: p.bg,
      appBar: AppBar(title: Text(widget.title, style: const TextStyle(fontSize: 14))),
      body: Center(
        child: _error != null
            ? Padding(
                padding: const EdgeInsets.all(24),
                child: Text(_error!, style: TextStyle(color: p.muted), textAlign: TextAlign.center),
              )
            : c == null || !c.value.isInitialized
                ? const CircularProgressIndicator()
                : AspectRatio(
                    aspectRatio: c.value.aspectRatio,
                    child: Stack(
                      alignment: Alignment.bottomCenter,
                      children: [
                        VideoPlayer(c),
                        VideoProgressIndicator(c, allowScrubbing: true, padding: const EdgeInsets.only(top: 8)),
                      ],
                    ),
                  ),
      ),
    );
  }
}

