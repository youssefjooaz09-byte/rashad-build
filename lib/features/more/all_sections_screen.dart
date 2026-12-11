import 'package:flutter/material.dart';

import '../../theme/maab_theme.dart';
import '../act/act_screens.dart';
import '../circles/circles_screens.dart';
import '../content/glossary_screen.dart';
import '../content/names_screen.dart';
import '../content/topics_screen.dart';
import '../content/video_maker.dart';
import '../hadith/hadith_screen.dart';
import '../hadith/tafsir_screen.dart';
import '../library/library_screen.dart' show BooksScreen;
import '../media/majalis_screen.dart';
import '../media/stories_screen.dart';
import '../media/ibtihalat_screen.dart';
import '../worship/muezzin_screen.dart';
import '../settings/settings_screen.dart';
import '../media/videos_screen.dart';
import '../content/fatwa_screen.dart';
import '../content/fiqh_screen.dart';
import '../content/sirah_screen.dart';
import '../content/sahaba_screen.dart';
import '../qisas/qisas_kitab_screen.dart';
import '../content/new_muslim_screen.dart';
import '../quiz/quiz_screen.dart';
import '../quran/quran_screen.dart';
import '../quran/reciters_screen.dart';
import '../quran/record_screen.dart';
import '../quran/tasmee_screen.dart';
import '../ramadan/ramadan_screen.dart';
import '../settings/reminders_screen.dart';
import '../worship/adhkar_screen.dart';
import '../worship/duas_screen.dart';
import '../worship/hijri_screen.dart';
import '../content/search_screen.dart';
import '../worship/prayer_screen.dart';
import '../worship/qibla_screen.dart';
import '../worship/tasbih_screen.dart';
import 'more_screens.dart';
import '../tajweed/tajweed_screen.dart';

/// كل أقسام التطبيق في مكان واحد، متقسّمة ٧ مجموعات مرتّبة حسب استخدام
/// المستخدم اليومي — عشان ما يتلغبطش: القرآن أولًا، وبعدين العبادات اليومية،
/// وبعدين العلم والقصص، والمكتبة والتطبيق في الآخر.
///
/// كل قسم موجود مرة واحدة بس هنا (٤٩ قسمًا + رابط موقع رشاد تحت).
/// عناوين «فقه العبادات/الأسرة/المعاملات/الطب» بتتكرر جوه كود الشاشة نفسها
/// لأنها عنوان البلاطة وعنوان شاشة الفقه معًا — مش قسمين.
class AllSectionsScreen extends StatelessWidget {
  const AllSectionsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final p = MaabTheme.paletteOf(context);
    final groups =
        <
          (
            String,
            List<({IconData icon, String title, Widget Function() open})>,
          )
        >[
          (
            'القرآن الكريم',
            [
              (
                icon: Icons.menu_book_rounded,
                title: 'المصحف الشريف',
                open: () => const QuranScreen(),
              ),
              (
                icon: Icons.auto_stories_rounded,
                title: 'التفسير الميسر',
                open: () => const TafsirScreen(),
              ),
              (
                icon: Icons.history_edu_rounded,
                title: 'رحلة ختم القرآن',
                open: () => const KhatmScreen(),
              ),
              (
                icon: Icons.mic_rounded,
                title: 'سجّل تلاوتك',
                open: () => const RecordScreen(),
              ),
              (
                icon: Icons.psychology_rounded,
                title: 'تسميع الحفظ',
                open: () => const TasmeeScreen(),
              ),
              (
                icon: Icons.play_circle_outline_rounded,
                title: 'صانع الفيديو',
                open: () => const VideoMakerScreen(),
              ),
              (
                icon: Icons.checklist_rounded,
                title: 'ورد يومي',
                open: () => const WirdScreen(),
              ),
              (
                icon: Icons.spellcheck_rounded,
                title: 'أحكام التجويد',
                open: () => const TajweedScreen(),
              ),
            ],
          ),
          (
            'العبادات اليومية',
            [
              (
                icon: Icons.mosque_rounded,
                title: 'مواقيت الصلاة',
                open: () => const PrayerScreen(),
              ),
              (
                icon: Icons.mosque_rounded,
                title: 'المؤذّن',
                open: () => const MuezzinScreen(),
              ),
              (
                icon: Icons.explore_rounded,
                title: 'اتجاه القبلة',
                open: () => const QiblaScreen(),
              ),
              (
                icon: Icons.self_improvement_rounded,
                title: 'الأذكار',
                open: () => const AdhkarScreen(),
              ),
              (
                icon: Icons.volunteer_activism_rounded,
                title: 'الأدعية',
                open: () => const DuasScreen(),
              ),
              (
                icon: Icons.circle_rounded,
                title: 'المسبحة',
                open: () => const TasbihScreen(),
              ),
              (
                icon: Icons.calendar_month_rounded,
                title: 'التقويم الهجري',
                open: () => const HijriScreen(),
              ),
              (
                icon: Icons.nightlight_round,
                title: 'شهر رمضان',
                open: () => const RamadanScreen(),
              ),
              (
                icon: Icons.notifications_active_rounded,
                title: 'التذكيرات',
                open: () => const RemindersScreen(),
              ),
            ],
          ),
          (
            'الحديث والسنة',
            [
              (
                icon: Icons.library_books_rounded,
                title: 'الأحاديث النبوية',
                open: () => const HadithScreen(),
              ),
              (
                icon: Icons.history_edu_rounded,
                title: 'سير العلماء',
                open: () => const ScholarsScreen(),
              ),
              (
                icon: Icons.spa_rounded,
                title: 'أسماء الله الحسنى',
                open: () => const NamesScreen(),
              ),
            ],
          ),
          (
            'العلم والدروس',
            [
              (
                icon: Icons.co_present_rounded,
                title: 'مجالس العلم',
                open: () => const MajalisScreen(),
              ),
              (
                icon: Icons.ondemand_video_rounded,
                title: 'الدروس المرئية',
                open: () => const VideosScreen(),
              ),
              (
                icon: Icons.play_circle_fill_rounded,
                title: 'دروس الشيوخ',
                open: () => const LessonsScreen(),
              ),
              (
                icon: Icons.radio_rounded,
                title: 'إذاعة القرآن الكريم',
                open: () => const RadioScreen(),
              ),
              (
                icon: Icons.record_voice_over_rounded,
                title: 'القراء',
                open: () => const RecitersScreen(),
              ),
              (
                icon: Icons.question_answer_rounded,
                title: 'أسئلة وأجوبة',
                open: () => const FatwaScreen(),
              ),
              (
                icon: Icons.quiz_rounded,
                title: 'اختبار المعلومات',
                open: () => const QuizScreen(),
              ),
            ],
          ),
          (
            'القصص والسيرة',
            [
              (
                icon: Icons.auto_awesome_rounded,
                title: 'قصص الأنبياء لابن كثير',
                open: () => const QisasKitabScreen(),
              ),
              (
                icon: Icons.groups_rounded,
                title: 'الصحابة',
                open: () => const SahabaScreen(),
              ),
              (
                icon: Icons.mosque_rounded,
                title: 'السيرة النبوية',
                open: () => const SeerahScreen(),
              ),
              (
                icon: Icons.waving_hand_rounded,
                title: 'المسلم الجديد',
                open: () => const NewMuslimScreen(),
              ),
              (
                icon: Icons.campaign_rounded,
                title: 'الابتهالات',
                open: () => const IbtihalatScreen(),
              ),
              (
                icon: Icons.record_voice_over_rounded,
                title: 'قصص وعبر',
                open: () => const StoriesScreen(),
              ),
              (
                icon: Icons.menu_book_outlined,
                title: 'قاموس المصطلحات',
                open: () => const GlossaryScreen(),
              ),
              (
                icon: Icons.gavel_rounded,
                title: 'الفقه والأخلاق',
                open: () => const TopicsScreen(),
              ),
              (
                icon: Icons.bookmark_rounded,
                title: 'رفّ كتبي',
                open: () => const ShelfScreen(),
              ),
              (
                icon: Icons.gavel_rounded,
                title: 'فقه العبادات',
                open: () => const FiqhScreen(
                  title: 'فقه العبادات',
                  needles: [
                    'الطهارة',
                    'الصلاة',
                    'الصوم',
                    'الزكاة',
                    'الحج والعمرة',
                    'العبادات',
                  ],
                  intro: 'أبواب الطهارة والصلاة والصيام والزكاة والحج، كل باب بأسئلته وأجوبتها من المصادر المذكورة تحت كل جواب.',
                ),
              ),
              (
                icon: Icons.family_restroom_rounded,
                title: 'فقه الأسرة',
                open: () => const FiqhScreen(
                  title: 'فقه الأسرة',
                  needles: [
                    'النكاح',
                    'الطلاق',
                    'الأسرة',
                    'الرضاع',
                    'العدة',
                    'النفقات',
                    'فقه المرأة',
                    'الحيض',
                  ],
                  intro: 'أحكام الزواج والطلاق والنفقة والعدة، من فتاوى المصادر المعتمدة.',
                ),
              ),
              (
                icon: Icons.handshake_rounded,
                title: 'المعاملات',
                open: () => const FiqhScreen(
                  title: 'المعاملات',
                  needles: [
                    'البيع',
                    'الهبة',
                    'الوقف',
                    'الكسب',
                    'النذور',
                    'الانتفاع',
                  ],
                  intro: 'أحكام البيع والكسب والوقف والهبة والنذور.',
                ),
              ),
              (
                icon: Icons.health_and_safety_rounded,
                title: 'الطب والآداب',
                open: () => const FiqhScreen(
                  title: 'الطب والآداب',
                  needles: [
                    'الطب والتداوي',
                    'آداب وأخلاق',
                    'اللباس',
                    'الزينة',
                    'الذبائح',
                    'الاحتفالات',
                  ],
                  intro: 'أحكام التداوي والآداب واللباس والزينة والذبائح.',
                ),
              ),
            ],
          ),
          (
            'المكتبة والوسائط',
            [
              (
                icon: Icons.local_library_rounded,
                title: 'الكتب الإسلامية',
                open: () => const BooksScreen(),
              ),
              (
                icon: Icons.photo_library_rounded,
                title: 'معرض صور المساجد',
                open: () => const MosquesScreen(),
              ),
              (
                icon: Icons.style_rounded,
                title: 'بطاقات يومية',
                open: () => const CardsScreen(),
              ),
              (
                icon: Icons.edit_note_rounded,
                title: 'مفكرتي',
                open: () => const JournalScreen(),
              ),
            ],
          ),
          (
            'التطبيق',
            [
              (
                icon: Icons.chat_bubble_rounded,
                title: 'تواصل مع المطور',
                open: () => const ContactScreen(),
              ),
              (
                icon: Icons.share_rounded,
                title: 'شارك التطبيق',
                open: () => const ShareScreen(),
              ),
              (
                icon: Icons.settings_rounded,
                title: 'الإعدادات',
                open: () => const SettingsScreen(),
              ),
            ],
          ),
        ];

    return Scaffold(
      backgroundColor: p.bg,
      body: Column(
        children: [
          const _SectionsHeader(),
          Expanded(
            child: Builder(
              builder: (context) {
                // بنفرد الأقسام لصفوف (عنوان مجموعة أو بلاطتين) وبنبنيها
                // بـListView.builder: الشاشة فيها ٤٩ قسمًا، وقبل كده كانت
                // بتتبني كلها مرة واحدة قبل ما تظهر.
                final rows =
                    <
                      ({
                        String? group,
                        ({IconData icon, String title, Widget Function() open})?
                        a,
                        ({IconData icon, String title, Widget Function() open})?
                        b,
                      })
                    >[];
                for (final g in groups) {
                  rows.add((group: g.$1, a: null, b: null));
                  final entries = g.$2;
                  for (var i = 0; i < entries.length; i += 2) {
                    rows.add((
                      group: null,
                      a: entries[i],
                      b: i + 1 < entries.length ? entries[i + 1] : null,
                    ));
                  }
                  rows.add((
                    group: '',
                    a: null,
                    b: null,
                  )); // مسافة بين المجموعات
                }
                Widget tile(
                  ({IconData icon, String title, Widget Function() open}) e,
                ) => _SectionTile(
                  icon: e.icon,
                  title: e.title,
                  onTap: () =>
                      Navigator.of(context)
                          .push(MaterialPageRoute(builder: (_) => e.open())),
                );
                return ListView.builder(
                  padding: const EdgeInsets.fromLTRB(16, 14, 16, 28),
                  itemCount: rows.length + 1,
                  itemBuilder: (context, i) {
                    if (i == rows.length) {
                      return _SectionTile(
                        icon: Icons.public_rounded,
                        title: 'زور موقع رشاد',
                        onTap: () => openUrl(
                          context,
                          kSiteUrl,
                          fail: 'تعذّر فتح الموقع',
                        ),
                      );
                    }
                    final r = rows[i];
                    if (r.group == '') return const SizedBox(height: 16);
                    if (r.group != null) {
                      return Padding(
                        padding: const EdgeInsets.only(bottom: 10),
                        child: _GroupPill(title: r.group!),
                      );
                    }
                    return Padding(
                      padding: const EdgeInsets.only(bottom: 10),
                      child: Row(
                        children: [
                          Expanded(child: tile(r.a!)),
                          const SizedBox(width: 10),
                          Expanded(
                            child: r.b == null ? const SizedBox() : tile(r.b!),
                          ),
                        ],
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
}

/// هيدر أخضر بعنوان الشاشة وزر بحث.
class _SectionsHeader extends StatelessWidget {
  const _SectionsHeader();

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        gradient: MaabGradients.cardGreen,
        borderRadius: BorderRadius.vertical(bottom: Radius.circular(26)),
      ),
      child: SafeArea(
        bottom: false,
        child: SizedBox(
          height: 68,
          child: Row(
            children: [
              // رجوع على اليمين (البداية في RTL)، والبحث على الشمال —
              // نفس ترتيب AppBar: leading ثم actions.
              IconButton(
                onPressed: () => Navigator.of(context).maybePop(),
                icon: const Icon(
                  Icons.arrow_back_rounded,
                  color: MaabColors.onGreen,
                ),
                tooltip: 'رجوع',
              ),
              const Expanded(
                child: Text(
                  'جميع الأقسام',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontFamily: MaabFonts.ui,
                    fontSize: 24,
                    fontWeight: FontWeight.w700,
                    color: MaabColors.onGreen,
                  ),
                ),
              ),
              IconButton(
                onPressed: () => Navigator.of(
                  context,
                ).push(MaterialPageRoute(builder: (_) => const SearchScreen())),
                icon: const Icon(
                  Icons.search_rounded,
                  color: MaabColors.onGreen,
                ),
                tooltip: 'بحث',
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// عنوان مجموعة بشكل حبّة خضراء بحدّ ذهبي.
class _GroupPill extends StatelessWidget {
  const _GroupPill({required this.title});

  final String title;

  @override
  Widget build(BuildContext context) {
    final icon = _groupIcon(title);
    return Container(
      height: 50,
      padding: const EdgeInsets.symmetric(horizontal: 9),
      decoration: BoxDecoration(
        gradient: MaabGradients.cardGreen,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: MaabColors.gold400, width: 1.6),
      ),
      child: Row(
        children: [
          Expanded(
            child: Text(
              title,
              textAlign: TextAlign.start,
              style: const TextStyle(
                fontFamily: MaabFonts.ui,
                fontSize: 17,
                fontWeight: FontWeight.w700,
                color: MaabColors.onGreen,
              ),
            ),
          ),
          Container(
            width: 32,
            height: 32,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(9),
              border: Border.all(
                color: MaabColors.gold400.withValues(alpha: 0.9),
              ),
            ),
            child: Icon(icon, size: 19, color: MaabColors.gold400),
          ),
        ],
      ),
    );
  }

  static IconData _groupIcon(String title) {
    if (title.contains('القرآن')) return Icons.menu_book_rounded;
    if (title.contains('العبادات')) return Icons.self_improvement_rounded;
    if (title.contains('الحديث')) return Icons.auto_stories_rounded;
    if (title.contains('المعرفة') || title.contains('السيرة')) {
      return Icons.explore_rounded;
    }
    if (title.contains('الأدوات') || title.contains('المزيد')) {
      return Icons.grid_view_rounded;
    }
    return Icons.star_rounded;
  }
}

/// كارت قسم أبيض بأيقونة داخل دايرة نعناعية.
class _SectionTile extends StatelessWidget {
  const _SectionTile({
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
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 32,
                height: 32,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: p.isDark
                      ? MaabColors.green700
                      : const Color(0xFFDDEDE4),
                ),
                child: Icon(
                  icon,
                  size: 18,
                  color: p.isDark ? MaabColors.gold400 : MaabColors.green600,
                ),
              ),
              const SizedBox(height: 3),
              Flexible(
                child: Text(
                  title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontFamily: MaabFonts.ui,
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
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

/// شريط سفلي بأربع وجهات زي شاشة المرجع: الرئيسية، المفضلة، الأقسام، الإعدادات.

