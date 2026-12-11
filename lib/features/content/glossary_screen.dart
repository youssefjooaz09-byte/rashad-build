import 'package:flutter/material.dart';

import '../../data/content.dart';
import '../../theme/maab_states.dart';
import '../../theme/maab_theme.dart';
import '../../theme/maab_widgets.dart';

class GlossaryScreen extends StatefulWidget {
  const GlossaryScreen({super.key});
  @override
  State<GlossaryScreen> createState() => _GlossaryScreenState();
}

class _GlossaryScreenState extends State<GlossaryScreen> {
  String _query = '';

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final p = MaabTheme.paletteOf(context);
    final items = ContentRepo.i.glossary.where((g) => _query.isEmpty || g.t.contains(_query) || g.lug.contains(_query)).toList();
    return Scaffold(
      appBar: MaabGreenAppBar(title: 'المعجم'),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 8),
            child: MaabSearchField(
              hint: 'ابحث عن مصطلح',
              onChanged: (v) => setState(() => _query = v.trim()),
            ),
          ),
          Expanded(
            child: items.isEmpty
                ? const MaabStateView.empty(
                    title: 'مفيش مصطلح بالاسم ده',
                    message: 'جرّب كلمة أقصر أو جزء من المصطلح.',
                    icon: Symbols.menu_book,
                  )
                : ListView.separated(
              padding: const EdgeInsets.fromLTRB(20, 4, 20, 28),
              itemCount: items.length,
              separatorBuilder: (_, i) => const SizedBox(height: 10),
              itemBuilder: (context, i) {
                final g = items[i];
                return Material(
                  color: p.surface,
                  borderRadius: BorderRadius.circular(16),
                  clipBehavior: Clip.antiAlias,
                  child: ExpansionTile(
                  tilePadding: const EdgeInsets.symmetric(horizontal: 8),
                  shape: const Border(),
                  leading: const MaabDisc(Icons.menu_book_outlined),
                  title: Text(g.t, style: theme.textTheme.titleMedium?.copyWith(fontSize: 18)),
                  children: [
                    if (g.lug.isNotEmpty) Padding(
                      padding: const EdgeInsets.fromLTRB(12, 0, 12, 10),
                      child: Text(g.lug, textAlign: TextAlign.justify, style: theme.textTheme.bodyMedium?.copyWith(height: 1.9)),
                    ),
                    if (g.ist.isNotEmpty) Padding(
                      padding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
                      child: Text(g.ist, textAlign: TextAlign.justify, style: theme.textTheme.bodyMedium?.copyWith(height: 1.9)),
                    ),
                    if (g.src.isNotEmpty) Padding(
                      padding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
                      child: Align(
                        alignment: AlignmentDirectional.centerStart,
                        child: Text('المصدر: ${g.src}', style: theme.textTheme.labelSmall),
                      ),
                    ),
                  ],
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

