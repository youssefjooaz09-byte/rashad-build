import 'package:flutter/material.dart';

import '../../data/fatwa_repo.dart';
import '../../theme/maab_widgets.dart';
import 'fatwa_screen.dart' show FatwaCard;
import '../../theme/maab_states.dart';

/// قسم «المسلم الجديد»: كل باب يجمع من بنك الفتاوى ما يخص موضوعه،
/// وكل جواب منقول بنصه مع مصدره (إسلام سؤال وجواب أو دار الإفتاء المصرية).
/// التطبيق لا يكتب أي حكم من عنده، والكلمات هنا لاختيار الأسئلة فقط.
class _Chapter {
  const _Chapter(this.title, this.icon, this.words);
  final String title;
  final IconData icon;
  final List<String> words;
}

const _chapters = <_Chapter>[
  _Chapter('الشهادتان ومعنى الإسلام', Icons.auto_awesome_rounded, ['الشهادتين', 'شهادة أن لا إله', 'اعتناق الإسلام', 'دخول في الإسلام', 'أسلم', 'أركان الإسلام']),
  _Chapter('الطهارة والوضوء', Icons.water_drop_rounded, ['الوضوء', 'الغسل', 'الجنابة', 'التيمم', 'نواقض الوضوء']),
  _Chapter('الصلاة', Icons.mosque_rounded, ['كيفية الصلاة', 'أركان الصلاة', 'مواقيت الصلاة', 'تعلم الصلاة', 'الأذان', 'صلاة الجمعة']),
  _Chapter('الصيام', Icons.nightlight_round, ['الصيام', 'صيام رمضان', 'الإفطار', 'السحور']),
  _Chapter('الزكاة', Icons.volunteer_activism_rounded, ['الزكاة', 'نصاب', 'زكاة المال']),
  _Chapter('الحج والعمرة', Icons.location_city_rounded, ['الحج', 'العمرة', 'الإحرام']),
  _Chapter('آداب وأخلاق المسلم', Icons.favorite_rounded, ['آداب', 'الأخلاق', 'بر الوالدين', 'الصدق', 'الأمانة', 'الحياء']),
  _Chapter('أسئلة يكثر سؤالها من المسلم الجديد', Icons.help_rounded, ['مسلم جديد', 'أسلمت', 'حديث العهد بالإسلام', 'أهلي غير مسلمين', 'أبوي غير مسلمين', 'كيف أبدأ']),
];

class NewMuslimScreen extends StatelessWidget {
  const NewMuslimScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      appBar: MaabGreenAppBar(title: 'المسلم الجديد'),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 28),
        children: [
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: Text(
              'أبواب تعين من دخل الإسلام حديثًا. كل جواب منقول بنصه من إسلام سؤال وجواب أو دار الإفتاء المصرية، ومصدره مكتوب تحته.',
              style: theme.textTheme.labelSmall?.copyWith(height: 1.7),
            ),
          ),
          for (final c in _chapters)
            Card(
              child: ListTile(
                leading: MaabDisc(c.icon),
                title: Text(c.title, style: theme.textTheme.titleMedium),
                trailing: const MaabChevron(),
                onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => _NmChapter(chapter: c))),
              ),
            ),
        ],
      ),
    );
  }
}

class _NmChapter extends StatefulWidget {
  const _NmChapter({required this.chapter});
  final _Chapter chapter;

  @override
  State<_NmChapter> createState() => _NmChapterState();
}

class _NmChapterState extends State<_NmChapter> {
  bool _loading = true;
  List<Fatwa> _items = const [];
  int _shown = 30;

  @override
  void initState() {
    super.initState();
    _boot();
  }

  Future<void> _boot() async {
    await FatwaRepo.i.load();
    final seen = <int>{};
    for (final w in widget.chapter.words) {
      seen.addAll(FatwaRepo.i.search(w));
      if (seen.length > 300) break;
    }
    final items = [for (final i in seen) FatwaRepo.i.at(i)];
    if (!mounted) return;
    setState(() {
      _items = items;
      _loading = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      appBar: MaabGreenAppBar(title: widget.chapter.title),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _items.isEmpty
              ? const MaabStateView.empty(
                  title: 'لا توجد مواد موثقة لهذا الباب بعد',
                  message: 'مش بنكتب محتوى من عندنا: الباب ده مستني مصدره.',
                  icon: Symbols.menu_book,
                )
              : NotificationListener<ScrollNotification>(
                  onNotification: (n) {
                    if (n.metrics.extentAfter < 600 && _shown < _items.length) {
                      setState(() => _shown = (_shown + 30).clamp(0, _items.length));
                    }
                    return false;
                  },
                  child: ListView.separated(
                    padding: const EdgeInsets.fromLTRB(20, 8, 20, 28),
                    itemCount: _shown.clamp(0, _items.length) + 1,
                    separatorBuilder: (_, i) => const SizedBox(height: 10),
                    itemBuilder: (context, i) => i == 0
                        ? Text('أسئلة وأجوبة بمصادرها', style: theme.textTheme.labelSmall)
                        : FatwaCard(fatwa: _items[i - 1]),
                  ),
                ),
    );
  }
}

