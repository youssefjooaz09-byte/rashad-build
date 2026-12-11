import 'dart:math';

import 'package:flutter/material.dart';

import '../../core/format.dart';
import '../../data/fatwa_repo.dart';
import '../circles/circles_screens.dart' show openUrl;
import '../../theme/maab_states.dart';
import '../../theme/maab_theme.dart';
import '../../theme/maab_widgets.dart';

/// A never-ending feed of real fatwas: every card is a question with the answer
/// its source published, plus the source name and a link where one exists.
class FatwaScreen extends StatefulWidget {
  const FatwaScreen({super.key});

  @override
  State<FatwaScreen> createState() => _FatwaScreenState();
}

class _FatwaScreenState extends State<FatwaScreen> {
  final TextEditingController _search = TextEditingController();
  final Random _rnd = Random();
  String _cat = '';
  String _query = '';
  bool _loading = true;
  List<int> _order = const [];
  List<int> _results = const [];
  int _shown = 40;

  @override
  void initState() {
    super.initState();
    _boot();
  }

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  Future<void> _boot() async {
    await FatwaRepo.i.load();
    if (!mounted) return;
    setState(() {
      _loading = false;
      _shuffle();
    });
  }

  void _shuffle() {
    _order = FatwaRepo.i.shuffled(FatwaRepo.i.pool(_cat), _rnd);
    _shown = min(40, _order.length);
  }

  void _runSearch(String value) {
    final q = value.trim();
    setState(() {
      _query = q;
      _results = q.isEmpty ? const [] : FatwaRepo.i.search(q).take(200).toList();
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final repo = FatwaRepo.i;

    if (_loading) {
      return Scaffold(
        appBar: MaabGreenAppBar(title: 'أسئلة وأجوبة'),
        body: const Center(child: CircularProgressIndicator()),
      );
    }

    final ids = _query.isEmpty ? _order : _results;

    return Scaffold(
      appBar: MaabGreenAppBar(title: 'أسئلة وأجوبة',
        actions: [
          IconButton(
            tooltip: 'اسأل عن حاجة تانية',
            onPressed: () {
              setState(() {
                _query = '';
                _search.clear();
                _shuffle();
              });
            },
            icon: const Icon(Icons.casino_rounded),
          ),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 0),
            child: MaabSearchField(
              hint: 'ابحث في الأسئلة',
              controller: _search,
              onChanged: _runSearch,
            ),
          ),
          SizedBox(
            height: 46,
            child: ListView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.fromLTRB(20, 6, 20, 0),
              children: [
                Padding(
                  padding: const EdgeInsets.only(left: 8),
                  child: ChoiceChip(
                    label: const Text('الكل'),
                    selected: _cat.isEmpty,
                    onSelected: (_) => setState(() {
                      _cat = '';
                      _shuffle();
                    }),
                  ),
                ),
                ...repo.categories.map(
                  (c) => Padding(
                    padding: const EdgeInsets.only(left: 8),
                    child: ChoiceChip(
                      label: Text(c),
                      selected: _cat == c,
                      onSelected: (_) => setState(() {
                        _cat = c;
                        _shuffle();
                      }),
                    ),
                  ),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 4),
            child: Align(
              alignment: AlignmentDirectional.centerStart,
              child: Text(
                _query.isEmpty
                    ? '${ar(repo.count)} سؤال من مصادر معتمدة — القائمة مش بتخلص'
                    : '${ar(_results.length)} نتيجة',
                style: theme.textTheme.labelSmall,
              ),
            ),
          ),
          Expanded(
            child: ids.isEmpty
                ? MaabStateView.empty(
                    title: _query.isEmpty ? 'مفيش أسئلة في القسم ده' : 'مفيش نتائج',
                    message: _query.isEmpty
                        ? 'الأقسام بتتملى من المصدر، وده لسه فاضي.'
                        : 'جرّب كلمة تانية في البحث.',
                    icon: Symbols.search_off,
                  )
                : NotificationListener<ScrollNotification>(
                    onNotification: (n) {
                      if (_query.isEmpty && n.metrics.extentAfter < 600 && _shown < ids.length) {
                        setState(() => _shown = min(_shown + 40, ids.length));
                      }
                      return false;
                    },
                    child: ListView.separated(
                      padding: const EdgeInsets.fromLTRB(20, 4, 20, 28),
                      itemCount: _query.isEmpty ? _shown : ids.length,
                      separatorBuilder: (_, i) => const SizedBox(height: 10),
                      itemBuilder: (context, i) => FatwaCard(fatwa: repo.at(ids[i])),
                    ),
                  ),
          ),
        ],
      ),
    );
  }
}

class FatwaCard extends StatelessWidget {
  const FatwaCard({super.key, required this.fatwa});
  final Fatwa fatwa;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final p = MaabTheme.paletteOf(context);
    return Material(
      color: theme.cardTheme.color,
      borderRadius: BorderRadius.circular(18),
      clipBehavior: Clip.antiAlias,
      child: Theme(
        data: theme.copyWith(dividerColor: Colors.transparent),
        child: ExpansionTile(
          shape: const Border(),
          leading: Icon(Icons.help_outline_rounded, color: p.goldInk),
          title: Text(
            fatwa.heading,
            style: theme.textTheme.titleMedium?.copyWith(fontSize: 15, height: 1.6),
          ),
          subtitle: Text(
            fatwa.q,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: theme.textTheme.labelSmall?.copyWith(height: 1.6),
          ),
          childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 14),
          expandedCrossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(fatwa.a, style: theme.textTheme.bodyMedium?.copyWith(height: 1.9)),
            const SizedBox(height: 12),
            Row(
              children: [
                Icon(Icons.verified_outlined, size: 15, color: p.goldInk),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    'المصدر: ${fatwa.s}',
                    style: theme.textTheme.labelSmall?.copyWith(height: 1.5),
                  ),
                ),
              ],
            ),
            if (fatwa.u.isNotEmpty)
              Align(
                alignment: AlignmentDirectional.centerStart,
                child: TextButton.icon(
                  onPressed: () => openUrl(context, fatwa.u, fail: 'تعذّر فتح الرابط'),
                  icon: const Icon(Icons.open_in_new_rounded, size: 16),
                  label: const Text('افتح الفتوى عند المصدر'),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

