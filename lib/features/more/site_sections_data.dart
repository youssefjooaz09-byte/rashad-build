import 'package:flutter/material.dart';

import '../act/act_screens.dart';
import '../circles/circles_screens.dart';
import '../content/achievements_screen.dart';
import '../content/favourites_screen.dart';
import '../content/fiqh_screen.dart';
import '../content/glossary_screen.dart';
import '../content/names_screen.dart';
import '../content/new_muslim_screen.dart';
import '../content/sahaba_screen.dart';
import '../content/site_kids_screen.dart';
import '../content/site_report_screen.dart';
import '../content/sirah_screen.dart';
import '../content/video_maker.dart';
import '../content/site_video_maker_screen.dart';
import '../content/site_sheikhs_screen.dart';
import 'site_wallpaper_screen.dart';
import '../hadith/hadith_screen.dart';
import '../hadith/tafsir_screen.dart';
import '../library/library_screen.dart' show BooksScreen, GalleryScreen;
import '../media/ibtihalat_screen.dart';
import '../media/site_ibtihalat_screen.dart';
import '../media/majalis_screen.dart';
import '../media/stories_screen.dart';
import '../media/videos_screen.dart';
import '../qisas/qisas_kitab_screen.dart';
import '../quran/egypt_reciters_screen.dart';
import '../quran/quran_screen.dart';
import '../quran/reciters_screen.dart';
import '../quran/record_screen.dart';
import '../quran/tasmee_screen.dart';
import '../quiz/quiz_screen.dart';
import '../ramadan/ramadan_screen.dart';
import '../settings/reminders_screen.dart';
import '../settings/settings_screen.dart';
import '../settings/site_settings_screen.dart';
import '../settings/sources_screen.dart';
import '../worship/adhkar_screen.dart';
import '../worship/duas_screen.dart';
import '../worship/hijri_screen.dart';
import '../worship/site_hijri_screen.dart';
import '../worship/site_qibla_screen.dart';
import '../worship/site_salah_screen.dart';
import 'site_radio_screen.dart';
import '../worship/prayer_screen.dart';
import '../worship/qibla_screen.dart';
import 'more_screens.dart';

/// الأقسام زي ما هي مكتوبة في صفحة «جميع الأقسام» في الموقع: نفس الـ٨
/// مجموعات، ونفس الـ٤٦ قسمًا، بنفس الترتيب ونفس الكلمات ونفس الأيقونات
/// (الأيقونات نفس SVG الموقع محوّلة PNG).
///
/// [open] بيفتح شاشة التطبيق المقابلة. اللي [open] بتاعه null لسه مفيش له
/// شاشة في التطبيق — بيظهر في القايمة وبيقول إنه لسه تحت الإنشاء، ومش
/// بيتشال بالسكوت.
class SiteSection {
  const SiteSection({required this.label, required this.icon, this.open});

  final String label;
  final String icon;
  final Widget Function()? open;
}

class SiteSectionGroup {
  const SiteSectionGroup(this.title, this.items);

  final String title;
  final List<SiteSection> items;
}

SiteSection _s(String label, int icon, [Widget Function()? open]) => SiteSection(
      label: label,
      icon: 'assets/img/sec/sec${icon.toString().padLeft(2, '0')}.png',
      open: open,
    );

final List<SiteSectionGroup> siteSectionGroups = [
  SiteSectionGroup('القرآن الكريم', [
    _s('المصحف الشريف', 0, () => const QuranScreen()),
    _s('التفسير', 1, () => const TafsirScreen()),
    _s('القرّاء والتلاوات', 2, () => const RecitersScreen()),
    _s('سجّل تلاوتك', 3, () => const RecordScreen()),
    _s('تسميع الحفظ', 4, () => const TasmeeScreen()),
    _s('رحلة الختم', 5, () => const KhatmScreen()),
  ]),
  SiteSectionGroup('السنة النبوية', [
    _s('الأحاديث النبوية', 6, () => const HadithScreen()),
    _s('السيرة النبوية', 7, () => const SeerahScreen()),
    _s('الصحابة', 8, () => const SahabaScreen()),
    _s(
      'الفقه والعبادات',
      9,
      () => const FiqhScreen(
        title: 'فقه العبادات',
        needles: ['الطهارة', 'الصلاة', 'الصوم', 'الزكاة', 'الحج والعمرة', 'العبادات'],
      ),
    ),
  ]),
  SiteSectionGroup('مجالس العلم', [
    _s('مجالس العلم', 10, () => const MajalisScreen()),
    _s('دروس مرئية', 11, () => const VideosScreen()),
    _s('دروس الشيوخ', 12, () => const SiteSheikhsScreen()),
    _s('سير العلماء', 13, () => const ScholarsScreen()),
  ]),
  SiteSectionGroup('الصوتيات والإنشاد', [
    _s('إذاعة القرآن الكريم', 14, () => const SiteRadioScreen()),
    _s('مدرسة التلاوة المصرية القديمة', 15, () => const EgyptRecitersScreen()),
    _s('الابتهالات والمبتهلون', 16, () => const SiteIbtihalatScreen()),
  ]),
  SiteSectionGroup('الأنشطة الدينية', [
    _s('الأسئلة الدينية', 17, () => const QuizScreen()),
    _s('بطاقات يومية', 18, () => const CardsScreen()),
    _s('مفكرتي', 19, () => const JournalScreen()),
    _s('المفضلة', 20, () => const FavouritesScreen()),
    _s('مركز الأنشطة', 21, () => const AchievementsScreen()),
  ]),
  SiteSectionGroup('المكتبة الإسلامية', [
    _s('الكتب الإسلامية', 22, () => const BooksScreen()),
    _s('القصص والحكايات', 23, () => const StoriesScreen()),
    _s('الأنبياء', 24, () => const QisasKitabScreen()),
    _s('قاموس المصطلحات', 25, () => const GlossaryScreen()),
    _s('أسماء الله الحسنى', 26, () => const NamesScreen()),
    _s('ركن الأطفال', 27, () => const SiteKidsScreen()),
    _s('المسلم الجديد', 28, () => const NewMuslimScreen()),
  ]),
  SiteSectionGroup('العبادات والأذكار', [
    _s('الأذكار', 29, () => const AdhkarScreen()),
    _s('الأدعية', 30, () => const DuasScreen()),
    _s('ورد يومي', 31, () => const WirdScreen()),
    _s('مواقيت الصلاة', 32, () => const SiteSalahScreen()),
    _s('اتجاه القبلة', 33, () => const SiteQiblaScreen()),
    _s('التقويم الهجري', 34, () => const SiteHijriScreen()),
    _s('شهر رمضان المبارك', 35, () => const RamadanScreen()),
  ]),
  SiteSectionGroup('أدوات وإعدادات', [
    _s('معرض الصور', 36, () => const GalleryScreen()),
    _s('مركز الخلفيات', 37, () => const SiteWallpaperScreen()),
    _s('صانع الفيديو', 38, () => const SiteVideoMakerScreen()),
    _s('رفّ كتبي', 39, () => const ShelfScreen()),
    _s('المصادر', 40, () => const SourcesScreen()),
    _s('الإعدادات', 41, () => const SiteSettingsScreen()),
    _s('تواصل مع المطور', 42, () => const ContactScreen()),
    _s('إبلاغ عن خطأ', 43, () => const SiteReportScreen()),
    _s('شارك الموقع', 44, () => const ShareScreen()),
    _s('التذكير بالصلاة', 45, () => const RemindersScreen()),
  ]),
];

/// عدد الأقسام اللي لسه مفيش لها شاشة في التطبيق.
int get siteSectionsPending => [
      for (final g in siteSectionGroups)
        for (final s in g.items)
          if (s.open == null) s,
    ].length;
