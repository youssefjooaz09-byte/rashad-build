import 'package:flutter/material.dart';

import '../../data/fatwa_repo.dart';
import '../../theme/maab_theme.dart';
import 'fatwa_screen.dart' show FatwaCard;

/// A subject section (العبادات، الفقه، الأسرة…) built out of the fatwa bank:
/// each chapter lists the questions filed under it, with the answer and the
/// source, so nothing here is written by the app.
class FiqhScreen extends StatefulWidget {
  const FiqhScreen({super.key, required this.title, required this.needles, this.intro});

  final String title;

  /// Category names to include, matched by substring against the bank.
  final List<String> needles;
  final String? intro;

  @override
  State<FiqhScreen> createState() => _FiqhScreenState();
}

class _FiqhScreenState extends State<FiqhScreen> {
  bool _loading = true;
  List<String> _cats = const [];

  @override
  void initState() {
    super.initState();
    _boot();
  }

  Future<void> _boot() async {
    await FatwaRepo.i.load();
    if (!mounted) return;
    setState(() {
      _cats = FatwaRepo.i
          .categoriesMatching(widget.needles)
          .where((c) => FatwaRepo.i.countIn(c) > 0)
          .toList()
        ..sort((a, b) => FatwaRepo.i.countIn(b).compareTo(FatwaRepo.i.countIn(a)));
      _loading = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final p = MaabTheme.paletteOf(context);

    return Scaffold(
      appBar: AppBar(title: Text(widget.title)),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 28),
              children: [
                if (widget.intro != null)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: Text(widget.intro!, style: theme.textTheme.labelSmall?.copyWith(height: 1.7)),
                  ),
                Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: Text('أسئلة وأجوبة بمصادرها',
                      style: theme.textTheme.labelSmall),
                ),
                for (final c in _cats)
                  Card(
                    child: ListTile(
                      leading: Icon(Icons.menu_book_rounded, color: p.goldInk),
                      title: Text(c, style: theme.textTheme.titleMedium),
                      trailing: const Icon(Icons.chevron_right_rounded),
                      onTap: () => Navigator.of(context).push(
                        MaterialPageRoute(builder: (_) => FiqhChapterScreen(title: c, category: c)),
                      ),
                    ),
                  ),
              ],
            ),
    );
  }
}

class FiqhChapterScreen extends StatefulWidget {
  const FiqhChapterScreen({super.key, required this.title, required this.category});
  final String title;
  final String category;

  @override
  State<FiqhChapterScreen> createState() => _FiqhChapterScreenState();
}

class _FiqhChapterScreenState extends State<FiqhChapterScreen> {
  bool _loading = true;
  List<Fatwa> _items = const [];
  int _shown = 40;

  @override
  void initState() {
    super.initState();
    _boot();
  }

  Future<void> _boot() async {
    await FatwaRepo.i.load();
    if (!mounted) return;
    setState(() {
      _items = FatwaRepo.i.byCategory(widget.category);
      _loading = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return Scaffold(appBar: AppBar(title: Text(widget.title)), body: const Center(child: CircularProgressIndicator()));
    }
    return Scaffold(
      appBar: AppBar(title: Text(widget.title)),
      body: NotificationListener<ScrollNotification>(
        onNotification: (n) {
          if (n.metrics.extentAfter < 600 && _shown < _items.length) {
            setState(() => _shown = (_shown + 40).clamp(0, _items.length));
          }
          return false;
        },
        child: ListView.separated(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 28),
          itemCount: _shown.clamp(0, _items.length),
          separatorBuilder: (_, i) => const SizedBox(height: 10),
          itemBuilder: (context, i) => FatwaCard(fatwa: _items[i]),
        ),
      ),
    );
  }
}

