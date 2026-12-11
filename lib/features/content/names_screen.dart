import 'package:flutter/material.dart';

import '../../core/format.dart';
import '../../data/content.dart';
import '../../theme/maab_theme.dart';
import '../../theme/maab_widgets.dart';

/// أسماء الله الحسنى — شبكة أقراص النجمة الثمانية حسب التصميم المعتمد،
/// والضغط على اسم بيفتح ورقة المعنى من تحت.
class NamesScreen extends StatefulWidget {
  const NamesScreen({super.key});

  @override
  State<NamesScreen> createState() => _NamesScreenState();
}

class _NamesScreenState extends State<NamesScreen> {
  String _q = '';

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final p = MaabTheme.paletteOf(context);
    final all = ContentRepo.i.names;
    final names = <int>[
      for (var i = 0; i < all.length; i++)
        if (_q.isEmpty || all[i].contains(_q)) i,
    ];

    return Scaffold(
      appBar: MaabGreenAppBar(title: 'أسماء الله الحسنى'),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(18, 4, 18, 10),
            child: MaabSearchField(
              hint: 'ابحث في الأسماء',
              onChanged: (v) => setState(() => _q = v.trim()),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(18, 0, 18, 8),
            child: Row(
              children: [
                Text('${ar(all.length)} اسمًا',
                    style: theme.textTheme.labelSmall?.copyWith(color: p.muted)),
                const Spacer(),
                if (names.length != all.length)
                  Text('${ar(names.length)} نتيجة',
                      style: theme.textTheme.labelSmall
                          ?.copyWith(color: p.goldInk)),
              ],
            ),
          ),
          Expanded(
            child: GridView.builder(
              padding: const EdgeInsets.fromLTRB(18, 4, 18, 28),
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 3,
                mainAxisSpacing: 12,
                crossAxisSpacing: 12,
                childAspectRatio: 1,
              ),
              itemCount: names.length,
              itemBuilder: (context, k) {
                final i = names[k];
                return LayoutBuilder(
                  builder: (context, box) {
                    // النجمة بتترسم على عرض الخانة نفسه، والنصّ محصور في
                    // المربّع الداخلي (٦٢٪ من نصف القطر) فالتشكيل ما يلمسش الحدّ.
                    final side = box.maxWidth;
                    return InkWell(
                      customBorder: const CircleBorder(),
                      onTap: () => _show(context, all[i], i),
                      child: MaabStar(
                        size: side,
                        strokeOnly: true,
                        child: SizedBox(
                          // المربّع الداخلي المنقوش في النجمة: ٠٫٤٦ من الخانة
                          width: side * MaabStar.innerRatio,
                          height: side * MaabStar.innerRatio,
                          child: FittedBox(
                            fit: BoxFit.scaleDown,
                            child: Text(
                              all[i],
                              textAlign: TextAlign.center,
                              maxLines: 2,
                              style: TextStyle(
                                fontFamily: MaabFonts.scripture,
                                fontSize: 16,
                                height: 1.3,
                                color: p.text,
                              ),
                            ),
                          ),
                        ),
                      ),
                    );
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  void _show(BuildContext context, String name, int i) {
    final theme = Theme.of(context);
    final p = MaabTheme.paletteOf(context);
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      builder: (ctx) => Padding(
        padding: const EdgeInsets.fromLTRB(24, 0, 24, 40),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            MaabStar(
              size: 92,
              strokeOnly: true,
              child: Text(
                name,
                style: TextStyle(
                  fontFamily: MaabFonts.scripture,
                  fontSize: 26,
                  color: p.text,
                ),
              ),
            ),
            const SizedBox(height: 14),
            Text(
              'الاسم ${ar(i + 1)} من أسماء الله الحسنى',
              textAlign: TextAlign.center,
              style: theme.textTheme.bodyMedium?.copyWith(color: p.text2),
            ),
          ],
        ),
      ),
    );
  }
}
