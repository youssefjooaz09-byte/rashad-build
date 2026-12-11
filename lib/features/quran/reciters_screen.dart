import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../data/library_store.dart';
import '../../data/models.dart';
import '../../data/quran_repo.dart';
import '../../data/reciters_repo.dart';
import '../../core/format.dart';
import '../../theme/maab_theme.dart';
import '../../theme/maab_widgets.dart';
import 'player.dart';
import 'reciter_picker.dart';
import 'site_reciters_page.dart';
import '../../theme/app_theme.dart';
import '../../theme/maab_states.dart';
import 'egypt_reciters_screen.dart';
import '../../data/egypt_reciters.dart';

/// تبويب «القراء»: تصفّح القرّاء، بحث، مفضلة، وصفحة لكل قارئ فيها سوره
/// مع تشغيل متتابع وتنزيل. المحتوى كله من كتالوج التطبيق الموثّق.
class RecitersScreen extends StatelessWidget {
  const RecitersScreen({super.key});

  @override
  Widget build(BuildContext context) => const SiteRecitersPage();
}

/// «قوائمي» و«التنزيلات» مش في الموقع، فمش جزء من صفحة التلاوات؛ بقوا شاشة
/// مستقلة بتتفتح من الإعدادات عشان الوظيفة ما تضيعش.
class PlaylistsDownloadsScreen extends StatelessWidget {
  const PlaylistsDownloadsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 2,
      child: Scaffold(
        appBar: MaabGreenAppBar(
          title: 'قوائمي والتنزيلات',
          bottom: const TabBar(
            tabs: [Tab(text: 'قوائمي'), Tab(text: 'التنزيلات')],
          ),
        ),
        body: const TabBarView(
          children: [_PlaylistsTab(), _DownloadsTab()],
        ),
      ),
    );
  }
}

Future<void> addToPlaylistDialog(BuildContext context, AudioItem it) async {
  final p = MaabTheme.paletteOf(context);
  final store = LibraryStore.i;
  await store.load();
  if (!context.mounted) return;
  await showModalBottomSheet<void>(
    context: context,
    showDragHandle: true,
    builder: (ctx) => SafeArea(
      child: StatefulBuilder(
        builder: (ctx, set) => Column(mainAxisSize: MainAxisSize.min, children: [
          ListTile(
            leading: Icon(Icons.add_rounded, color: p.goldInk),
            title: const Text('قائمة جديدة'),
            onTap: () async {
              final c = TextEditingController();
              final name = await showDialog<String>(
                context: ctx,
                builder: (d) => AlertDialog(
                  title: const Text('اسم القائمة'),
                  content: TextField(controller: c, autofocus: true),
                  actions: [
                    TextButton(onPressed: () => Navigator.pop(d), child: const Text('إلغاء')),
                    FilledButton(onPressed: () => Navigator.pop(d, c.text), child: const Text('إنشاء')),
                  ],
                ),
              );
              if (name != null && name.trim().isNotEmpty) {
                await store.createPlaylist(name);
                await store.addToPlaylist(name.trim(), it);
                if (ctx.mounted) Navigator.pop(ctx);
              }
            },
          ),
          for (final n in store.playlists.keys)
            ListTile(
              leading: const Icon(Icons.queue_music_rounded),
              title: Text(n),
              onTap: () async {
                await store.addToPlaylist(n, it);
                if (ctx.mounted) Navigator.pop(ctx);
              },
            ),
        ]),
      ),
    ),
  );
}

class _PlaylistsTab extends StatefulWidget {
  const _PlaylistsTab();
  @override
  State<_PlaylistsTab> createState() => _PlaylistsTabState();
}

class _PlaylistsTabState extends State<_PlaylistsTab> {
  final _store = LibraryStore.i;
  @override
  void initState() {
    super.initState();
    _store.load();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final p = MaabTheme.paletteOf(context);
    return AnimatedBuilder(
      animation: _store,
      builder: (context, _) {
        final names = _store.playlists.keys.toList();
        if (names.isEmpty) {
          return Center(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Text('لا قوائم بعد. من صفحة أي قارئ اضغط ⋮ بجانب السورة لإضافتها لقائمة.',
                  textAlign: TextAlign.center, style: theme.textTheme.bodyMedium),
            ),
          );
        }
        return ListView(padding: const EdgeInsets.fromLTRB(20, 8, 20, 100), children: [
          for (final n in names)
            Card(
              child: ExpansionTile(
                shape: const Border(),
                leading: Icon(Icons.queue_music_rounded, color: p.goldInk),
                title: Text(n),
                subtitle: Text('${_store.playlists[n]!.length} مقطع', style: theme.textTheme.labelSmall),
                children: [
                  if (_store.playlists[n]!.isNotEmpty)
                    ListTile(
                      dense: true,
                      leading: Icon(Icons.play_arrow_rounded, color: p.goldInk),
                      title: const Text('تشغيل القائمة'),
                      onTap: () => AudioController.i.playQueue(_store.playlists[n]!, 0),
                    ),
                  for (var k = 0; k < _store.playlists[n]!.length; k++)
                    ListTile(
                      dense: true,
                      title: Text(_store.playlists[n]![k].title),
                      subtitle: Text(_store.playlists[n]![k].subtitle),
                      trailing: IconButton(
                        icon: const Icon(Icons.close_rounded),
                        onPressed: () => _store.removeFromPlaylist(n, _store.playlists[n]![k].id),
                      ),
                      onTap: () => AudioController.i.playQueue(_store.playlists[n]!, k),
                    ),
                  TextButton.icon(
                    icon: const Icon(Icons.delete_outline_rounded),
                    label: const Text('حذف القائمة'),
                    onPressed: () => _store.deletePlaylist(n),
                  ),
                ],
              ),
            ),
        ]);
      },
    );
  }
}

class _DownloadsTab extends StatefulWidget {
  const _DownloadsTab();
  @override
  State<_DownloadsTab> createState() => _DownloadsTabState();
}

class _DownloadsTabState extends State<_DownloadsTab> {
  final _store = LibraryStore.i;
  final _audio = AudioController.i;
  String _needle = '';
  @override
  void initState() {
    super.initState();
    _store.load();
  }

  @override
  Widget build(BuildContext context) {
    final p = MaabTheme.paletteOf(context);
    return AnimatedBuilder(
      animation: Listenable.merge([_store, _audio]),
      builder: (context, _) {
        final n = _needle.trim();
        final all = _store.downloads.values.toList();
        final list = [for (final a in all) if (n.isEmpty || a.title.contains(n) || a.subtitle.contains(n)) a];
        return Column(children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 6),
            child: TextField(
              decoration: const InputDecoration(hintText: 'ابحث في التنزيلات', prefixIcon: Icon(Icons.search_rounded)),
              onChanged: (v) => setState(() => _needle = v),
            ),
          ),
          Expanded(
            child: list.isEmpty
                ? MaabStateView.empty(
                    title: all.isEmpty ? 'لا تنزيلات بعد' : 'لا نتيجة',
                    message: all.isEmpty
                        ? 'أي تلاوة تنزّلها هتظهر هنا وتشتغل من غير نت.'
                        : 'جرّب اسم قارئ تاني.',
                    icon: Symbols.download_for_offline,
                  )
                : ListView.builder(
                    padding: const EdgeInsets.fromLTRB(20, 0, 20, 100),
                    itemCount: list.length,
                    itemBuilder: (ctx, i) {
                      final a = list[i];
                      return ListTile(
                        dense: true,
                        leading: Icon(Icons.download_done_rounded, color: p.goldInk),
                        title: Text(a.title),
                        subtitle: Text(a.subtitle),
                        trailing: IconButton(icon: const Icon(Icons.delete_outline_rounded), onPressed: () => _audio.removeDownload(a)),
                        onTap: () => _audio.playQueue(list, i),
                      );
                    },
                  ),
          ),
        ]);
      },
    );
  }
}

// ignore: unused_element
class _RecitersTab extends StatefulWidget {
  const _RecitersTab();

  @override
  State<_RecitersTab> createState() => _RecitersScreenState();
}

const _favKey = 'favReciters';

// ignore: unused_element
class _RecitersScreenState extends State<_RecitersTab> {
  static const _cats = <String>['الكل', 'مصريون', 'مرتل', 'مجود'];

  String _needle = '';
  bool _favOnly = false;
  String _cat = 'الكل';
  Set<String> _fav = {};

  /// القرّاء المصريون (تسجيلات مجوّدة من أرشيف) بقوا جوه نفس الشاشة بدل
  /// شاشة تانية، زي ما ميوز طلب.
  void _reloadEgypt() {
    EgyptReciters.i.load().then((_) {
      if (mounted) setState(() {});
    }).catchError((Object _) {});
  }

  void _ensureEgypt() {
    if (EgyptReciters.i.loaded || EgyptReciters.i.failed) return;
    EgyptReciters.i.load().then((_) {
      if (mounted) setState(() {});
    }).catchError((Object _) {});
  }

  @override
  void initState() {
    super.initState();
    SharedPreferences.getInstance().then((p) {
      if (mounted) setState(() => _fav = (p.getStringList(_favKey) ?? const []).toSet());
    });
  }

  Future<void> _toggleFav(String key) async {
    setState(() => _fav.contains(key) ? _fav.remove(key) : _fav.add(key));
    final p = await SharedPreferences.getInstance();
    await p.setStringList(_favKey, _fav.toList());
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final p = MaabTheme.paletteOf(context);
    final n = _needle.trim();
    final egypt = _cat == 'مصريون';
    final list = egypt
        ? const <Reciter>[]
        : [
            for (final r in RecitersRepo.i.list)
              // «مرتل» و«مجود» من وصف الرواية نفسه في الكتالوج.
              if ((_cat == 'الكل' || r.riwaya.contains(_cat)) &&
                  (!_favOnly || _fav.contains(r.key)) &&
                  (n.isEmpty || r.name.contains(n) || r.riwaya.contains(n)))
                r,
          ];
    final egyptList = egypt
        ? [
            for (final r in EgyptReciters.i.list)
              if (n.isEmpty || r.name.contains(n)) r,
          ]
        : const <EgyptReciter>[];
    return Scaffold(
      body: Column(
        children: [
          SizedBox(
            height: 46,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.fromLTRB(20, 4, 20, 0),
              // آخر شيب هو فلتر المفضلة: مكانه مع باقي الفلاتر مش زرار لوحده.
              itemCount: _cats.length + 1,
              separatorBuilder: (_, i) => const SizedBox(width: 8),
              itemBuilder: (ctx, i) {
                if (i == _cats.length) {
                  return MaabChip(
                    label: 'المفضلة',
                    gold: _favOnly,
                    selected: _favOnly,
                    onTap: () => setState(() => _favOnly = !_favOnly),
                  );
                }
                final c = _cats[i];
                return MaabChip(
                  label: c,
                  selected: _cat == c,
                  onTap: () {
                    setState(() => _cat = c);
                    if (c == 'مصريون') _ensureEgypt();
                  },
                );
              },
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 6),
            child: TextField(
              decoration: const InputDecoration(
                hintText: 'ابحث باسم القارئ أو الرواية',
                prefixIcon: Icon(Icons.search_rounded),
              ),
              onChanged: (v) => setState(() => _needle = v),
            ),
          ),
          Expanded(
            child: egypt
                ? (EgyptReciters.i.failed
                    ? MaabStateView.retry(
                        title: 'مش قادر أجيب تسجيلات القراء المصريين',
                        message: 'اتأكد من الاتصال وجرّب تاني.',
                        onRetry: _reloadEgypt,
                      )
                    : !EgyptReciters.i.loaded
                        ? const Center(child: CircularProgressIndicator())
                        : egyptList.isEmpty
                            ? MaabStateView.empty(
                                title: 'مفيش تسجيلات بالاسم ده',
                                message: 'جرّب اسم شيخ تاني.',
                                icon: Symbols.person_search,
                              )
                            : ListView.separated(
                                padding:
                                    const EdgeInsets.fromLTRB(20, 4, 20, 100),
                                itemCount: egyptList.length,
                                separatorBuilder: (_, i) =>
                                    const Divider(height: 1),
                                itemBuilder: (ctx, i) {
                                  final r = egyptList[i];
                                  return ListTile(
                                    // مونوجرام: أول حرف من اسم الشيخ بخط أميري على
                                    // دايرة خضراء باهتة — بدل دايرة فاضية أو أيقونة عامة.
                                    leading: CircleAvatar(
                                      radius: 20,
                                      backgroundColor:
                                          p.gold.withValues(alpha: 0.16),
                                      child: Text(
                                        r.name.trim().isEmpty
                                            ? '؟'
                                            : r.name.trim().substring(0, 1),
                                        style: TextStyle(
                                          fontFamily: MaabFonts.scripture,
                                          fontSize: 19,
                                          color: p.goldInk,
                                        ),
                                      ),
                                    ),
                                    title: Text(
                                      r.name,
                                      style: theme.textTheme.titleMedium,
                                    ),
                                    subtitle: Text(
                                      '${ar(r.tracks.length)} تلاوة',
                                      style: theme.textTheme.bodySmall,
                                    ),
                                    trailing:
                                        const Icon(Icons.chevron_right_rounded),
                                    onTap: () => Navigator.of(context).push(
                                      MaterialPageRoute<void>(
                                        builder: (_) => EgyptReciterTracksScreen(
                                          reciter: r,
                                        ),
                                      ),
                                    ),
                                  );
                                },
                              ))
                : list.isEmpty
                ? MaabStateView.empty(
                    title: _favOnly ? 'لم تضف قارئًا للمفضلة بعد' : 'لا نتيجة بهذا الاسم',
                    message: _favOnly
                        ? 'دوس على القلب جنب أي قارئ وهيتحفظ هنا.'
                        : 'جرّب اسم قارئ تاني.',
                    icon: Symbols.person_search,
                  )
                : ListView.separated(
                    padding: const EdgeInsets.fromLTRB(20, 4, 20, 100),
                    itemCount: list.length,
                    separatorBuilder: (_, i) => const Divider(height: 1),
                    itemBuilder: (ctx, i) {
                      final r = list[i];
                      return ListTile(
                        leading: reciterAvatar(context, r),
                        title: Text(r.name, style: theme.textTheme.titleMedium),
                        subtitle: Text('${r.riwaya} · ${ar(r.available.length)} سورة',
                            style: theme.textTheme.bodySmall),
                        trailing: IconButton(
                          icon: Icon(_fav.contains(r.key) ? Icons.favorite_rounded : Icons.favorite_border_rounded,
                              color: _fav.contains(r.key) ? p.goldInk : p.muted),
                          onPressed: () => _toggleFav(r.key),
                        ),
                        onTap: () => Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => ReciterScreen(reciter: r))),
                      );
                    },
                  ),
                  ),
        ],
      ),
    );
  }
}

class ReciterScreen extends StatefulWidget {
  const ReciterScreen({super.key, required this.reciter});
  final Reciter reciter;

  @override
  State<ReciterScreen> createState() => _ReciterScreenState();
}

class _ReciterScreenState extends State<ReciterScreen> {
  final AudioController _audio = AudioController.i;
  String _needle = '';

  List<Surah> get _surahs {
    final r = widget.reciter;
    final n = _needle.trim();
    return [
      for (final s in QuranRepo.i.surahs)
        if (r.hasSurah(s.n) && (n.isEmpty || s.name.contains(n) || s.shortName.contains(n))) s,
    ];
  }

  AudioItem _item(Surah s) {
    final u = widget.reciter.urlFor(s.n);
    return AudioItem(id: u, title: 'سورة ${s.shortName}', subtitle: widget.reciter.name, url: u);
  }

  Future<void> _playAll(Surah from) =>
      _audio.playSurah(widget.reciter, from, all: _surahs.isEmpty ? QuranRepo.i.surahs : QuranRepo.i.surahs.where((s) => widget.reciter.hasSurah(s.n)).toList());

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final p = MaabTheme.paletteOf(context);
    final r = widget.reciter;
    final list = _surahs;
    return Scaffold(
      appBar: AppBar(title: Text(r.name)),
      body: AnimatedBuilder(
        animation: _audio,
        builder: (context, _) => ListView(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 100),
          children: [
            Row(children: [
              reciterAvatar(context, r),
              const SizedBox(width: 12),
              Expanded(child: Text(r.riwaya, style: theme.textTheme.bodyMedium)),
              if (r.streamable && list.isNotEmpty)
                FilledButton.icon(
                  icon: const Icon(Icons.play_arrow_rounded),
                  label: const Text('تشغيل متتابع'),
                  onPressed: () => _playAll(list.first),
                ),
            ]),
            const SizedBox(height: 10),
            if (!r.streamable)
              Padding(
                padding: const EdgeInsets.only(top: 20),
                child: Text('تسجيلات هذا القارئ غير متاحة للتشغيل داخل التطبيق حاليًا.', style: theme.textTheme.bodyMedium),
              )
            else ...[
              TextField(
                decoration: const InputDecoration(hintText: 'ابحث عن سورة', prefixIcon: Icon(Icons.search_rounded)),
                onChanged: (v) => setState(() => _needle = v),
              ),
              const SizedBox(height: 6),
              for (final s in list)
                Builder(builder: (ctx) {
                  final it = _item(s);
                  final cur = _audio.current?.id == it.id;
                  final dl = _audio.downloading[it.id];
                  final done = _audio.downloaded.contains(it.id);
                  return ListTile(
                    dense: true,
                    leading: Icon(cur && _audio.player.playing ? Icons.pause_circle_filled_rounded : Icons.play_circle_outline_rounded, color: p.goldInk),
                    title: Text('سورة ${s.shortName}', style: theme.textTheme.bodyLarge?.copyWith(fontFamily: AppTheme.quranFont, height: 1.9, fontWeight: cur ? FontWeight.w700 : null)),
                    trailing: Row(mainAxisSize: MainAxisSize.min, children: [
                      dl != null
                          ? SizedBox(width: 22, height: 22, child: CircularProgressIndicator(strokeWidth: 2.5, value: dl == 0 ? null : dl))
                          : IconButton(
                              tooltip: done ? 'منزّلة' : 'تنزيل',
                              icon: Icon(done ? Icons.download_done_rounded : Icons.download_rounded),
                              onPressed: done ? null : () => _audio.download(it),
                            ),
                      IconButton(
                        tooltip: 'إضافة لقائمة',
                        icon: const Icon(Icons.playlist_add_rounded),
                        onPressed: () => addToPlaylistDialog(context, it),
                      ),
                    ]),
                    onTap: () => cur ? _audio.toggle() : _playAll(s),
                  );
                }),
            ],
          ],
        ),
      ),
    );
  }
}

