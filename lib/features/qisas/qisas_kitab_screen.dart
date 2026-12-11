import 'package:flutter/material.dart';

import '../../core/format.dart';
import '../../data/content.dart';
import '../../theme/maab_theme.dart';
import '../../theme/maab_widgets.dart';

/// قسم «قصص الأنبياء لابن كثير»: فهرس الأبواب وقارئ للنص المنقول.
class QisasKitabScreen extends StatefulWidget {
  const QisasKitabScreen({super.key});

  @override
  State<QisasKitabScreen> createState() => _QisasKitabScreenState();
}

class _QisasKitabScreenState extends State<QisasKitabScreen> {
  List<QisasSection> _chapters = const [];
  bool _failed = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      if (ContentRepo.i.qisas.isEmpty) await ContentRepo.i.load();
      // الجزآن في المصدر بيتعرضوا كتاب واحد متصل: فهرس واحد لكل الأبواب.
      final chapters = <QisasSection>[];
      for (final p in ContentRepo.i.qisas) {
        chapters.addAll(p.sections);
      }
      if (!mounted) return;
      setState(() => _chapters = chapters);
    } catch (_) {
      if (mounted) setState(() => _failed = true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final p = MaabTheme.paletteOf(context);
    return Scaffold(
      appBar: MaabGreenAppBar(title: 'قصص الأنبياء لابن كثير'),
      body: _failed
          ? const _KitabEmpty()
          : _chapters.isEmpty
              ? const Center(child: CircularProgressIndicator())
              : ListView.builder(
                  padding: const EdgeInsets.fromLTRB(16, 10, 16, 28),
                  itemCount: _chapters.length + 1,
                  itemBuilder: (context, i) {
                    if (i == 0) {
                      return Padding(
                        padding: const EdgeInsets.fromLTRB(2, 2, 2, 12),
                        child: Text(
                          'فهرس أبواب الكتاب: ${ar(_chapters.length)} بابًا بالترتيب. اختَر بابًا لقراءته.',
                          style: theme.textTheme.bodySmall?.copyWith(height: 1.8, color: p.muted),
                        ),
                      );
                    }
                    final k = i - 1;
                    return Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                      child: Material(
                        color: p.surface,
                        borderRadius: BorderRadius.circular(14),
                        child: InkWell(
                          borderRadius: BorderRadius.circular(14),
                          onTap: () => Navigator.of(context).push(
                            MaterialPageRoute(
                              builder: (_) => QisasChapterScreen(chapters: _chapters, index: k),
                            ),
                          ),
                          child: Padding(
                            padding: const EdgeInsets.fromLTRB(12, 11, 12, 11),
                            child: Row(
                              children: [
                                Container(
                                  width: 30,
                                  height: 30,
                                  alignment: Alignment.center,
                                  decoration: BoxDecoration(
                                    shape: BoxShape.circle,
                                    // الذهبي على green700 كان ٣.٣٨:١؛ green800
                                    // بيدّي ٧.٨٥:١.
                                    color: p.isDark
                                        ? MaabColors.green800
                                        : const Color(0xFFDDEDE4),
                                  ),
                                  child: Text(
                                    ar(k + 1),
                                    style: theme.textTheme.labelMedium?.copyWith(
                                        color: p.isDark
                                            ? MaabColors.gold400
                                            : MaabColors.green600,
                                        fontWeight: FontWeight.w700),
                                  ),
                                ),
                                Expanded(
                                  child: Text(
                                    _chapters[k].t,
                                    style: theme.textTheme.titleMedium,
                                  ),
                                ),
                                const MaabChevron(size: 20),
                              ],
                            ),
                          ),
                        ),
                      ),
                    );
                  },
                ),
    );
  }
}

/// قارئ الباب: نص واحد متصل، ومؤشر الموضع، والتنقل بين الأبواب.
class QisasChapterScreen extends StatefulWidget {
  const QisasChapterScreen({
    super.key,
    required this.chapters,
    required this.index,
  });

  final List<QisasSection> chapters;
  final int index;

  @override
  State<QisasChapterScreen> createState() => _QisasChapterScreenState();
}

class _QisasChapterScreenState extends State<QisasChapterScreen> {
  /// موضع القراءة لكل باب، عشان الرجوع لنفس المكان بعد فتح باب تاني.
  static final Map<int, double> _offsets = {};

  late int _index;
  late ScrollController _scroll;

  @override
  void initState() {
    super.initState();
    _index = widget.index;
    _scroll = ScrollController(initialScrollOffset: _offsets[_index] ?? 0);
  }

  @override
  void dispose() {
    _offsets[_index] = _scroll.hasClients ? _scroll.offset : (_offsets[_index] ?? 0);
    _scroll.dispose();
    super.dispose();
  }

  void _go(int i) {
    if (i < 0 || i >= widget.chapters.length) return;
    _offsets[_index] = _scroll.hasClients ? _scroll.offset : 0;
    setState(() {
      _index = i;
      _scroll.dispose();
      // كل باب بيرجع للموضع اللي سيبته عنده، حتى لو وصلته من السابق/التالي.
      _scroll = ScrollController(initialScrollOffset: _offsets[i] ?? 0);
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final p = MaabTheme.paletteOf(context);
    final chapter = widget.chapters[_index];
    final total = widget.chapters.length;
    return Scaffold(
      appBar: MaabGreenAppBar(title: 'قصص الأنبياء لابن كثير'),
      body: Column(
        children: [
          Expanded(
            child: ListView(
              controller: _scroll,
              padding: const EdgeInsets.fromLTRB(20, 14, 20, 28),
              children: [
                Text(
                  'الرئيسية › قصص الأنبياء لابن كثير › ${chapter.t}',
                  textAlign: TextAlign.center,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.labelSmall?.copyWith(color: p.muted, height: 1.6),
                ),
                const SizedBox(height: 8),
                Text(
                  chapter.t,
                  textAlign: TextAlign.center,
                  style: theme.textTheme.titleLarge?.copyWith(
                    color: p.goldInk,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  'باب ${ar(_index + 1)} من ${ar(total)}',
                  textAlign: TextAlign.center,
                  style: theme.textTheme.labelSmall?.copyWith(color: p.muted),
                ),
                const SizedBox(height: 14),
                Divider(color: p.border, height: 1),
                const SizedBox(height: 16),
                for (final para in chapter.paras)
                  if (para.trim().isNotEmpty)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 14),
                      child: Text(
                        para,
                        textDirection: TextDirection.rtl,
                        textAlign: TextAlign.justify,
                        style: TextStyle(
                          fontFamily: 'Amiri',
                          fontSize: 19,
                          height: 2,
                          color: p.text,
                        ),
                      ),
                    ),
              ],
            ),
          ),
          SafeArea(
            top: false,
            child: Container(
              decoration: BoxDecoration(
                border: Border(top: BorderSide(color: p.border)),
              ),
              padding: const EdgeInsets.fromLTRB(12, 8, 12, 8),
              child: Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: _index > 0 ? () => _go(_index - 1) : null,
                      // رجوع = chevron_left (بيترسم يمين في RTL).
                      icon: const Icon(Icons.chevron_left_rounded, size: 20),
                      label: const Text('السابق'),
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 10),
                    child: Text(
                      '${ar(_index + 1)} / ${ar(total)}',
                      style: theme.textTheme.labelSmall?.copyWith(color: p.muted),
                    ),
                  ),
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: _index < total - 1 ? () => _go(_index + 1) : null,
                      // قدّام = chevron_right (بيترسم شمال في RTL).
                      icon: const Icon(Icons.chevron_right_rounded, size: 20),
                      label: const Text('التالي'),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _KitabEmpty extends StatelessWidget {
  const _KitabEmpty();

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final p = MaabTheme.paletteOf(context);
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Text(
          'النص مش متاح في النسخة الحالية.',
          textAlign: TextAlign.center,
          style: theme.textTheme.bodyMedium?.copyWith(color: p.text2),
        ),
      ),
    );
  }
}

