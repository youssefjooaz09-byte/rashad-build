import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:path_provider/path_provider.dart';
import 'package:pdfx/pdfx.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../data/content.dart';
import '../../theme/maab_theme.dart';
import '../../theme/maab_widgets.dart';
import '../content/glossary_screen.dart';
import '../content/names_screen.dart';
import '../content/sahaba_screen.dart';
import '../qisas/qisas_kitab_screen.dart';
import '../content/topics_screen.dart';
import '../content/fiqh_screen.dart';
import '../content/sirah_screen.dart';
import '../content/new_muslim_screen.dart';
import '../more/site_radio_screen.dart';
import '../content/site_sheikhs_screen.dart';
import '../content/site_video_maker_screen.dart';
import '../hadith/hadith_screen.dart';
import '../hadith/tafsir_screen.dart';
import '../media/majalis_screen.dart';
import '../media/stories_screen.dart';
import '../media/videos_screen.dart';
import '../quiz/quiz_screen.dart';
import '../quran/egypt_reciters_screen.dart';
import '../quran/record_screen.dart';
import '../quran/tasmee_screen.dart';
import '../act/act_screens.dart';
import '../circles/circles_screens.dart';
import '../tajweed/tajweed_screen.dart';
import '../more/all_sections_screen.dart';
import '../more/more_screens.dart';
import '../qisas/qisas_screen.dart';
import '../media/ibtihalat_screen.dart';
import '../worship/muezzin_screen.dart';
import '../live/live_screen.dart';
import '../../theme/maab_states.dart';

class LibraryScreen extends StatefulWidget {
  const LibraryScreen({super.key});

  @override
  State<LibraryScreen> createState() => _LibraryScreenState();
}

class _LibraryScreenState extends State<LibraryScreen> {
  int _tab = 0;

  @override
  void initState() {
    super.initState();
    // محتوى المكتبة بيتحمّل بعد أول إطار عشان الإقلاع يبقى أسرع؛ لو المستخدم
    // فتح التاب قبل ما يخلص، بنستناه هنا ونبني تاني.
    if (ContentRepo.i.library.isEmpty) {
      ContentRepo.i.load().then((_) {
        if (mounted) setState(() {});
      }).catchError((Object _) {});
    }
  }

  static const _tabs = ['الكل', 'الحرمين', 'القرآن', 'الحديث والعلم', 'السيرة', 'المكتبة', 'أدوات'];

  static const _groups = <String, List<String>>{
    'الحرمين': ['الحرمين · بث مباشر'],
    'القرآن': ['مقتطفات للقراء المصريين', 'التفسير الميسر', 'أحكام التجويد', 'تسميع الحفظ', 'سجّل تلاوتك', 'رحلة ختم القرآن', 'ورد يومي', 'إذاعة القرآن الكريم'],
    'الحديث والعلم': ['الحديث النبوي', 'المعجم', 'الفقه والأخلاق', 'فقه العبادات', 'مجالس العلم', 'دروس الشيوخ'],
    'السيرة': ['قصص الأنبياء لابن كثير', 'الصحابة', 'قصص الأنبياء بالراوي', 'السيرة النبوية', 'سير العلماء', 'قصص وعبر', 'المسلم الجديد', 'أسماء الله الحسنى'],
    'المكتبة': ['الابتهالات', 'المكتبة الإسلامية', 'رفّ كتبي', 'الصور والخلفيات', 'معرض صور المساجد', 'بطاقات يومية', 'مفكرتي', 'صانع الفيديو'],
    'أدوات': ['الاختبارات', 'الدروس المرئية', 'جميع الأقسام'],
  };

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final p = MaabTheme.paletteOf(context);
    final entries = <({IconData icon, String title, String subtitle, Widget Function() open})>[       (icon: Icons.auto_stories_rounded, title: 'مقتطفات للقراء المصريين', subtitle: 'تسجيلات مجودة لشيوخ مصر', open: () => const EgyptRecitersScreen()),
      (icon: Icons.live_tv_rounded, title: 'الحرمين · بث مباشر', subtitle: 'المسجد الحرام والمسجد النبوي على الهواء', open: () => const LiveScreen()),
      (icon: Icons.auto_stories_rounded, title: 'الحديث النبوي', subtitle: 'الكتب التسعة بأبوابها', open: () => const HadithScreen()),
      (icon: Icons.menu_book_rounded, title: 'التفسير الميسر', subtitle: 'تفسير كل آية في القرآن', open: () => const TafsirScreen()),
      (icon: Icons.spellcheck_rounded, title: 'أحكام التجويد', subtitle: 'أبواب وأحكام بمصادرها', open: () => const TajweedScreen()),
      (icon: Icons.history_edu_rounded, title: 'قصص الأنبياء لابن كثير', subtitle: 'نص الكتاب كامل، منقول من ويكي مصدر', open: () => const QisasKitabScreen()),
      (icon: Icons.groups_rounded, title: 'الصحابة', subtitle: '٣١ ترجمة بمصادرها', open: () => const SahabaScreen()),
      (icon: Icons.headphones_rounded, title: 'قصص الأنبياء بالراوي', subtitle: 'حكايات مسموعة بصوت راوي مصري', open: () => const QisasAudioScreen()),
      (icon: Icons.waving_hand_rounded, title: 'المسلم الجديد', subtitle: 'أبواب للبداية من فتاوى بمصادرها', open: () => const NewMuslimScreen()),
      (icon: Icons.mosque_rounded, title: 'السيرة النبوية', subtitle: 'سيرة ابن هشام بنصها من ويكي مصدر', open: () => const SeerahScreen()),
      (icon: Icons.spa_rounded, title: 'أسماء الله الحسنى', subtitle: '٩٩ اسمًا', open: () => const NamesScreen()),
      (icon: Icons.menu_book_outlined, title: 'المعجم', subtitle: 'مصطلحات بشرحها', open: () => const GlossaryScreen()),
      (icon: Icons.gavel_rounded, title: 'الفقه والأخلاق', subtitle: 'أبواب في الأمانة والصبر', open: () => const TopicsScreen()),
      (icon: Icons.local_library_rounded, title: 'المكتبة الإسلامية', subtitle: 'كتب PDF', open: () => const BooksScreen()),
      (icon: Icons.co_present_rounded, title: 'مجالس العلم', subtitle: 'سلاسل صوتية', open: () => const MajalisScreen()),
      (icon: Icons.ondemand_video_rounded, title: 'الدروس المرئية', subtitle: 'دروس مرئية', open: () => const VideosScreen()),
      (icon: Icons.mosque_rounded, title: 'المؤذّن', subtitle: 'أذان كل صلاة ومكتبة المؤذنين', open: () => const MuezzinScreen()),
      (icon: Icons.campaign_rounded, title: 'الابتهالات', subtitle: 'مبتهلون وتسجيلاتهم الأصلية', open: () => const IbtihalatScreen()),
      (icon: Icons.record_voice_over_rounded, title: 'قصص وعبر', subtitle: 'قصص قرآنية وحكايات', open: () => const StoriesScreen()),
      (icon: Icons.quiz_rounded, title: 'الاختبارات', subtitle: 'اختبر معلوماتك', open: () => const QuizScreen()),
      (icon: Icons.image_rounded, title: 'الصور والخلفيات', subtitle: 'خلفيات بترخيص حر', open: () => const GalleryScreen()),
      (icon: Icons.history_edu_rounded, title: 'سير العلماء', subtitle: 'مقتطفات من سير أعلام النبلاء', open: () => const ScholarsScreen()),
      (icon: Icons.play_circle_fill_rounded, title: 'دروس الشيوخ', subtitle: 'دروس مسموعة', open: () => const SiteSheikhsScreen()),
      (icon: Icons.photo_library_rounded, title: 'معرض صور المساجد', subtitle: 'صور بترخيص حر', open: () => const MosquesScreen()),
      (icon: Icons.mic_rounded, title: 'سجّل تلاوتك', subtitle: 'سجّل بصوتك بمؤثرات، كله على جهازك', open: () => const RecordScreen()),
      (icon: Icons.gavel_rounded, title: 'فقه العبادات', subtitle: 'طهارة وصلاة وصيام وزكاة وحج بمصادرها', open: () => const FiqhScreen(title: 'فقه العبادات', needles: ['الطهارة', 'الصلاة', 'الصوم', 'الزكاة', 'الحج والعمرة', 'العبادات'])),
      (icon: Icons.movie_creation_rounded, title: 'صانع الفيديو', subtitle: 'آية على خلفية رشاد في فيديو رأسي', open: () => const SiteVideoMakerScreen()),
      (icon: Icons.psychology_rounded, title: 'تسميع الحفظ', subtitle: 'سمّع من حفظك والتطبيق يقارن', open: () => const TasmeeScreen()),
      (icon: Icons.flag_rounded, title: 'رحلة ختم القرآن', subtitle: 'خطة يومية حتى الختم', open: () => const KhatmScreen()),
      (icon: Icons.checklist_rounded, title: 'ورد يومي', subtitle: 'وردك الثابت كل يوم', open: () => const WirdScreen()),
      (icon: Icons.style_rounded, title: 'بطاقات يومية', subtitle: 'آية وحديث اليوم للمشاركة', open: () => const CardsScreen()),
      (icon: Icons.edit_note_rounded, title: 'مفكرتي', subtitle: 'ملاحظاتك على جهازك', open: () => const JournalScreen()),
      (icon: Icons.bookmark_rounded, title: 'رفّ كتبي', subtitle: 'الكتب التي اخترتها', open: () => const ShelfScreen()),
      (icon: Icons.radio_rounded, title: 'إذاعة القرآن الكريم', subtitle: 'بث مباشر من القاهرة', open: () => const SiteRadioScreen()),
      (icon: Icons.grid_view_rounded, title: 'جميع الأقسام', subtitle: 'كل ما في التطبيق في مكان واحد', open: () => const AllSectionsScreen()),
    ];

    final groupName = _tab == 0 ? null : _tabs[_tab];
    final shown = groupName == null ? entries : entries.where((e) => (_groups[groupName] ?? const []).contains(e.title)).toList();
    final feature = groupName == null
        ? entries.firstWhere((e) => e.title == 'مقتطفات للقراء المصريين', orElse: () => entries.first)
        : (shown.isEmpty ? null : shown.first);

    return Scaffold(
      backgroundColor: p.bg,
      body: SafeArea(
        bottom: false,
        child: ListView(
          padding: const EdgeInsets.only(bottom: 120),
          children: [
            Container(
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
              decoration: const BoxDecoration(
                gradient: MaabGradients.cardGreen,
                borderRadius: BorderRadius.vertical(bottom: Radius.circular(26)),
              ),
              child: Row(
                children: [
                  const Expanded(
                    child: Text(
                      'المكتبة',
                      style: TextStyle(
                        fontFamily: MaabFonts.ui,
                        fontSize: 22,
                        fontWeight: FontWeight.w700,
                        color: Colors.white,
                      ),
                    ),
                  ),
                  Icon(Icons.search_rounded, color: MaabColors.gold400, size: 22),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 14, 16, 0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Row(
                      children: [
                        for (var i = 0; i < _tabs.length; i++) ...[
                          if (i > 0) const SizedBox(width: 6),
                          MaabChip(
                            label: _tabs[i],
                            selected: _tab == i,
                            gold: true,
                            onTap: () => setState(() => _tab = i),
                          ),
                        ],
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),
                  if (feature != null)
                    MaabCard(
                      hero: true,
                      onTap: () => Navigator.of(context).push(
                          MaterialPageRoute(builder: (_) => feature.open())),
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                              groupName == null
                                  ? 'المجموعة المختارة · القرآن'
                                  : 'المجموعة المختارة · $groupName',
                              style: theme.textTheme.labelSmall?.copyWith(
                                  color: MaabColors.gold400, fontSize: 11)),
                          const SizedBox(height: 4),
                          Text(feature.title,
                              style: theme.textTheme.titleLarge
                                  ?.copyWith(color: p.onGreen, fontSize: 19)),
                          const SizedBox(height: 4),
                          Text(feature.subtitle,
                              style: theme.textTheme.bodySmall?.copyWith(
                                  color: p.onGreen.withValues(alpha: 0.78),
                                  fontSize: 11.5)),
                          const SizedBox(height: 12),
                          MaabGoldButton(
                            label: 'افتح القسم',
                            icon: Icons.play_arrow_rounded,
                            onTap: () => Navigator.of(context).push(
                                MaterialPageRoute(builder: (_) => feature.open())),
                          ),
                        ],
                      ),
                    ),
                  const SizedBox(height: 14),
                  GridView.builder(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    gridDelegate:
                        const SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: 2,
                      mainAxisSpacing: 10,
                      crossAxisSpacing: 10,
                      mainAxisExtent: 96,
                    ),
                    itemCount: shown.length,
                    itemBuilder: (context, i) => _LibTile(
                      icon: shown[i].icon,
                      title: shown[i].title,
                      onTap: () => Navigator.of(context).push(
                          MaterialPageRoute(builder: (_) => shown[i].open())),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// كارت قسم أبيض: أيقونة في دايرة نعناعية في الوسط فوق الاسم، زي شاشة المرجع.
class _LibTile extends StatelessWidget {
  const _LibTile({
    required this.icon,
    required this.title,
    required this.onTap,
  });

  final IconData icon;
  final String title;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final p = MaabTheme.paletteOf(context);
    return Material(
      color: p.surface,
      borderRadius: BorderRadius.circular(16),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                width: 34,
                height: 34,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: p.isDark ? MaabColors.green700 : const Color(0xFFDDEDE4),
                ),
                child: Icon(icon,
                    size: 20,
                    color: p.isDark ? MaabColors.gold400 : MaabColors.green600),
              ),
              const SizedBox(height: 5),
              Flexible(
                child: Text(
                title,
                maxLines: 2,
                textAlign: TextAlign.center,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontFamily: MaabFonts.ui,
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  height: 1.25,
                  color: p.text,
                ),
              ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------- PDF books

class BooksScreen extends StatefulWidget {
  const BooksScreen({super.key});
  @override
  State<BooksScreen> createState() => _BooksScreenState();
}

class _BooksScreenState extends State<BooksScreen> {
  final Map<String, double> _progress = {};
  final Map<String, bool> _downloaded = {};
  // مقابض التحميل الجاري عشان نقدر نلغيه، ومجموعة اللي المستخدم لغاه.
  final Map<String, http.Client> _clients = {};
  final Set<String> _cancel = {};
  String _bookCat = '';
  String _bookQ = '';
  Directory? _dir;

  @override
  void initState() {
    super.initState();
    _prepare();
  }

  Future<void> _prepare() async {
    final docs = await getApplicationDocumentsDirectory();
    final dir = Directory('${docs.path}/books');
    if (!await dir.exists()) await dir.create(recursive: true);
    _dir = dir;
    for (final b in ContentRepo.i.library) {
      _downloaded[b.id] = await File('${dir.path}/${b.id}.pdf').exists();
    }
    if (mounted) setState(() {});
  }

  void _cancelDownload(LibBook b) {
    _cancel.add(b.id);
    try {
      _clients[b.id]?.close();
    } catch (_) {}
    if (mounted) setState(() => _progress.remove(b.id));
  }

  Future<void> _download(LibBook b) async {
    if (_dir == null) return;
    _cancel.remove(b.id);
    setState(() => _progress[b.id] = 0);
    final file = File('${_dir!.path}/${b.id}.pdf');
    final tmp = File('${file.path}.part');
    final client = http.Client();
    _clients[b.id] = client;
    try {
      final res = await client
          .send(http.Request('GET', Uri.parse(b.pdf)))
          .timeout(const Duration(seconds: 25));
      if (res.statusCode != 200) throw 'HTTP ${res.statusCode}';
      final total = res.contentLength ?? 0;
      var received = 0;
      final sink = tmp.openWrite();
      await for (final chunk in res.stream.timeout(const Duration(seconds: 25))) {
        if (_cancel.contains(b.id)) throw 'cancel';
        sink.add(chunk);
        received += chunk.length;
        if (total > 0 && mounted) setState(() => _progress[b.id] = received / total);
      }
      await sink.close();
      await tmp.rename(file.path);
      if (!mounted) return;
      setState(() {
        _progress.remove(b.id);
        _downloaded[b.id] = true;
      });
    } catch (e) {
      try {
        if (await tmp.exists()) await tmp.delete();
      } catch (_) {}
      if (!mounted) return;
      setState(() => _progress.remove(b.id));
      if (_cancel.remove(b.id)) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('اتلغى التحميل')));
      } else {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('تعذر التحميل: $e — جرّب تاني')));
      }
    } finally {
      _clients.remove(b.id);
      client.close();
    }
  }

  List<LibBook> get _books {
    final q = _bookQ.trim();
    return ContentRepo.i.library.where((b) {
      if (_bookCat.isNotEmpty && b.c != _bookCat) return false;
      if (q.isEmpty) return true;
      return b.t.contains(q) || b.a.contains(q);
    }).toList();
  }

  Widget _booksHeader(BuildContext context, int shown) {
    final theme = Theme.of(context);
    final cats = <String>{for (final b in ContentRepo.i.library) if (b.c.isNotEmpty) b.c}.toList()..sort();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        MaabSearchField(
          hint: 'ابحث باسم الكتاب أو المؤلف',
          onChanged: (v) => setState(() => _bookQ = v.trim()),
        ),
        const SizedBox(height: 8),
        SizedBox(
          height: 42,
          child: ListView(
            scrollDirection: Axis.horizontal,
            children: [
              Padding(
                padding: const EdgeInsets.only(left: 8),
                child: ChoiceChip(
                  label: const Text('الكل'),
                  selected: _bookCat.isEmpty,
                  onSelected: (_) => setState(() => _bookCat = ''),
                ),
              ),
              ...cats.map(
                (c) => Padding(
                  padding: const EdgeInsets.only(left: 8),
                  child: ChoiceChip(
                    label: Text(c),
                    selected: _bookCat == c,
                    onSelected: (_) => setState(() => _bookCat = c),
                  ),
                ),
              ),
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(2, 8, 2, 2),
          child: Text('$shown كتابًا — التحميل مباشر وتقدر تقرأه جوه التطبيق', style: theme.textTheme.labelSmall),
        ),
      ],
    );
  }

  /// القراءة: من الملف المحفوظ لو موجود، وإلا بنجيب الملف في الذاكرة ونفتحه
  /// على طول — التنزيل على الجهاز بقى اختيار المستخدم لوحده.
  Future<void> _read(LibBook b) async {
    if (_downloaded[b.id] ?? false) return _open(b);
    return _readNow(b);
  }

  Future<void> _readNow(LibBook b) async {
    if (_progress.containsKey(b.id)) return;
    _cancel.remove(b.id);
    setState(() => _progress[b.id] = 0);
    final client = http.Client();
    _clients[b.id] = client;
    try {
      final res = await client
          .send(http.Request('GET', Uri.parse(b.pdf)))
          .timeout(const Duration(seconds: 25));
      if (res.statusCode != 200) throw 'HTTP ${res.statusCode}';
      final total = res.contentLength ?? 0;
      final buf = BytesBuilder(copy: false);
      var received = 0;
      await for (final chunk in res.stream.timeout(const Duration(seconds: 30))) {
        if (_cancel.contains(b.id)) throw 'cancel';
        buf.add(chunk);
        received += chunk.length;
        if (total > 0 && mounted) setState(() => _progress[b.id] = received / total);
      }
      final bytes = buf.takeBytes();
      if (!mounted) return;
      setState(() => _progress.remove(b.id));
      await Navigator.of(context).push(
        MaterialPageRoute(builder: (_) => PdfBookScreen(title: b.t, bytes: bytes)),
      );
    } catch (e) {
      if (!mounted) return;
      setState(() => _progress.remove(b.id));
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(_cancel.remove(b.id) ? 'اتلغى الفتح' : 'تعذر فتح الكتاب: $e — جرّب تاني')),
      );
    } finally {
      _clients.remove(b.id);
      client.close();
    }
  }

  Future<void> _open(LibBook b) async {
    if (_dir == null) return;
    await Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => PdfBookScreen(title: b.t, path: '${_dir!.path}/${b.id}.pdf'),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      appBar: MaabGreenAppBar(title: 'المكتبة الإسلامية'),
      body: ListView.separated(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 28),
        itemCount: _books.isEmpty ? 2 : _books.length + 1,
        separatorBuilder: (_, i) => const SizedBox(height: 10),
        itemBuilder: (context, i) {
          if (i == 0) return _booksHeader(context, _books.length);
          if (_books.isEmpty) {
            return const Padding(
              padding: EdgeInsets.only(top: 24),
              child: MaabStateView.empty(
                title: 'مفيش كتب في القسم ده',
                message: 'جرّب قسم تاني أو كلمة تانية في البحث.',
                icon: Symbols.library_books,
              ),
            );
          }
          final b = _books[i - 1];
          final p = _progress[b.id];
          final done = _downloaded[b.id] ?? false;
          return MaabCard(
            padding: const EdgeInsets.fromLTRB(14, 12, 12, 12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(b.t, style: theme.textTheme.titleMedium),
                const SizedBox(height: 2),
                Text('${b.a} · ${b.c} · ${b.mb} م.ب', style: theme.textTheme.labelSmall),
                const SizedBox(height: 10),
                Row(
                  children: [
                    if (p != null)
                      Expanded(
                        child: Row(
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  LinearProgressIndicator(value: p == 0 ? null : p),
                                  const SizedBox(height: 4),
                                  Text('جارٍ التحميل ${(p * 100).toStringAsFixed(0)}%', style: theme.textTheme.labelSmall),
                                ],
                              ),
                            ),
                            TextButton.icon(
                              onPressed: () => _cancelDownload(b),
                              icon: const Icon(Icons.close_rounded, size: 16),
                              label: const Text('إلغاء'),
                            ),
                          ],
                        ),
                      )
                    else ...[
                      Expanded(
                        child: FilledButton.tonalIcon(
                          onPressed: () => _read(b),
                          icon: const Icon(Icons.menu_book_rounded, size: 18),
                          label: const Text('قراءة'),
                        ),
                      ),
                      IconButton(
                        tooltip: done ? 'محفوظ على الجهاز' : 'تنزيل على الجهاز',
                        onPressed: done ? null : () => _download(b),
                        icon: Icon(
                          done ? Icons.download_done_rounded : Icons.download_rounded,
                          size: 20,
                        ),
                      ),
                    ],
                    IconButton(
                      tooltip: 'صفحة الكتاب',
                      onPressed: () => launchUrl(Uri.parse(b.src), mode: LaunchMode.externalApplication),
                      icon: const Icon(Icons.open_in_new_rounded, size: 18),
                    ),
                  ],
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}

class PdfBookScreen extends StatefulWidget {
  const PdfBookScreen({super.key, required this.title, this.path, this.bytes});
  final String title;
  final String? path;

  /// الكتاب محمّل في الذاكرة: القراءة مش محتاجة المستخدم ينزّل الملف الأول.
  final Uint8List? bytes;

  @override
  State<PdfBookScreen> createState() => _PdfBookScreenState();
}

class _PdfBookScreenState extends State<PdfBookScreen> {
  PdfControllerPinch? _controller;
  Object? _error;

  @override
  void initState() {
    super.initState();
    // PdfDocument.openFile بترجع Future، فالفشل بييجي بعد الإنشاء؛ لازم
    // نمسكه هنا وإلا الشاشة تفضل على التحميل للأبد.
    final doc = widget.bytes != null
        ? PdfDocument.openData(Future.value(widget.bytes!))
        : PdfDocument.openFile(widget.path!);
    doc.catchError((Object e, StackTrace s) {
      if (mounted) setState(() => _error = e);
      throw e;
    });
    _controller = PdfControllerPinch(document: doc);
  }

  @override
  void dispose() {
    _controller?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(widget.title)),
      body: _error != null
          ? Center(child: Text('تعذر فتح الكتاب: $_error'))
          : PdfViewPinch(controller: _controller!),
    );
  }
}

// ---------------------------------------------------------------- gallery

class GalleryScreen extends StatelessWidget {
  const GalleryScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final p = MaabTheme.paletteOf(context);
    final items = ContentRepo.i.photos;
    return Scaffold(
      appBar: MaabGreenAppBar(title: 'الصور والخلفيات'),
      body: GridView.builder(
        padding: const EdgeInsets.all(20),
        gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(crossAxisCount: 2, mainAxisSpacing: 10, crossAxisSpacing: 10),
        itemCount: items.length,
        itemBuilder: (context, i) {
          final item = items[i];
          final url = item['src'] as String;
          return ClipRRect(
            borderRadius: BorderRadius.circular(14),
            child: Stack(
              fit: StackFit.expand,
              children: [
                Image.network(
                  url,
                  fit: BoxFit.cover,
                  // شبكة صور مصغّرة: من غير سقف للفك كل صورة بتاخد ميجابايتات.
                  cacheWidth: 420,
                  loadingBuilder: (context, child, progress) => progress == null
                      ? child
                      : ColoredBox(
                          color: p.surface,
                          child: Center(child: CircularProgressIndicator(strokeWidth: 2)),
                        ),
                  errorBuilder: (context, error, stack) => ColoredBox(
                    color: p.surface,
                    child: Center(child: Icon(Icons.broken_image_rounded, color: p.muted)),
                  ),
                ),
                Positioned(
                  left: 6,
                  right: 6,
                  bottom: 6,
                  child: Text(
                    (item['g'] as String?) ?? '',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    // نص فوق صورة: كريمي ثابت مع ظل أخضر غامق ليُقرأ على أي صورة.
                    style: const TextStyle(fontSize: 11, color: MaabColors.onGreen, shadows: [Shadow(blurRadius: 6, color: MaabColors.green900)]),
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}

