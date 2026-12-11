import 'package:flutter/material.dart';
import 'package:material_symbols_icons/symbols.dart';

import '../../core/app_state.dart';
import '../../core/clock.dart';
import '../../core/format.dart';
import '../../data/prayer_times.dart';
import '../../theme/maab_theme.dart';
import '../content/names_screen.dart';
import '../content/search_screen.dart';
import '../content/sirah_screen.dart' show SeerahScreen;
import '../hadith/hadith_screen.dart';
import '../library/library_screen.dart';
import '../more/all_sections_screen.dart';
import '../qisas/qisas_kitab_screen.dart';
import '../quran/quran_screen.dart';
import '../quiz/quiz_screen.dart';
import '../ramadan/ramadan_screen.dart';
import '../settings/reminders_screen.dart';
import '../worship/adhkar_screen.dart';
import '../worship/duas_screen.dart';
import '../worship/hijri_screen.dart';
import '../worship/prayer_screen.dart';
import '../worship/qibla_screen.dart';
import '../worship/tasbih_screen.dart';

String _hm(DateTime t) {
  final h12 = t.hour % 12 == 0 ? 12 : t.hour % 12;
  return '${ar(h12)}:${ar(t.minute.toString().padLeft(2, '0'))}';
}

/// لوحة الشاشة: نفس لوحة الثيم، فالوضعان بيتصرّفوا من مصدر واحد.
class _Pal {
  const _Pal(this.p);
  final MaabPalette p;

  bool get dark => p.isDark;
  Color get bg => p.bg;
  Color get card => p.surface;
  Color get line => p.border;
  Color get ink => p.text;
  Color get ink2 => p.text2;
  Color get muted => p.muted;
  Color get box =>
      p.isDark ? Colors.white.withValues(alpha: 0.10) : MaabColors.gold200;
  Color get boxInk => p.goldInk;
  Color get goldInk => p.goldInk;

  /// لون ثانوي ثابت فوق بطاقة الهيرو — الهيرو خضراء غامقة في الوضعين.
  Color get heroMuted => MaabPalette.dark.muted;
}

_Pal _palOf(BuildContext context) => _Pal(MaabTheme.paletteOf(context));

/// الأقسام — شاشة نظام التصميم الجديد (المرحلة الأولى).
///
/// ١٥ قسماً في شبكة مختلطة: أربع بطاقات كبيرة للأقسام اليومية، وإحدى عشرة
/// صغيرة للبقية، وفوقها شريط الصلاة القادمة وحقل البحث. كل الأرقام من بيانات
/// التطبيق نفسه، وكل قسم قديم لسه متاح من هنا أو من «المزيد».
class SectionsOverviewScreen extends StatelessWidget {
  const SectionsOverviewScreen({super.key});

  void _open(BuildContext context, Widget screen) {
    Navigator.of(context).push(MaterialPageRoute(builder: (_) => screen));
  }

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    final now = appNow();
    final next = PrayerTimes.nextFor(now, state.city);
    final pal = _palOf(context);

    final small = <_Item>[
      _Item(
        Symbols.mosque,
        'الصلاة والمواقيت',
        'المواقيت والأذان والتنبيهات',
        () => _open(context, const PrayerScreen()),
      ),
      _Item(
        Symbols.explore,
        'اتجاه القبلة',
        'بوصلة إلى الكعبة',
        () => _open(context, const QiblaScreen()),
      ),
      _Item(
        Symbols.library_books,
        'الحديث الشريف',
        'أحاديث اليوم والأبواب',
        () => _open(context, const HadithScreen()),
      ),
      _Item(
        Symbols.book_ribbon,
        'المكتبة الإسلامية',
        'كتب ومختارات للقراءة',
        () => _open(context, const LibraryScreen()),
      ),
      _Item(
        Symbols.history_edu,
        'السيرة النبوية',
        'مراحل السيرة بخط زمني',
        () => _open(context, const SeerahScreen()),
      ),
      _Item(
        Symbols.auto_stories,
        'قصص الأنبياء',
        'قصص الأنبياء لابن كثير كاملة',
        () => _open(context, const QisasKitabScreen()),
      ),
      _Item(
        Symbols.volunteer_activism,
        'الأدعية',
        'دعاء اليوم وأدعية مأثورة',
        () => _open(context, const DuasScreen()),
      ),
      _Item(
        Symbols.quiz,
        'المسابقات',
        'أسئلة وأجوبة ومسابقات',
        () => _open(context, const QuizScreen()),
      ),
      _Item(
        Symbols.calendar_month,
        'التقويم الهجري',
        'أشهر السنة والمناسبات',
        () => _open(context, const HijriScreen()),
      ),
      _Item(
        Symbols.fingerprint,
        'السبحة',
        'عدّ التسبيح وسلسلة الأيام',
        () => _open(context, const TasbihScreen()),
      ),
      _Item(
        Symbols.apps,
        'المزيد',
        'أقسام مختارة',
        () => _open(context, const AllSectionsScreen()),
      ),
    ];

    return Scaffold(
      backgroundColor: pal.bg,
      body: SafeArea(
        bottom: false,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(
            MaabSpace.lg,
            MaabSpace.xs,
            MaabSpace.lg,
            MaabSpace.xl,
          ),
          children: [
            _Header(
              pal: pal,
              onSearch: () => _open(context, const SearchScreen()),
              onAlerts: () => _open(context, const RemindersScreen()),
            ),
            const SizedBox(height: MaabSpace.sm),
            _PrayerPill(
              pal: pal,
              name: next.name,
              time: _hm(next.time),
              city: state.city.name,
              onTap: () => _open(context, const PrayerScreen()),
            ),
            const SizedBox(height: MaabSpace.md),
            _SearchField(
              pal: pal,
              onTap: () => _open(context, const SearchScreen()),
            ),
            const SizedBox(height: MaabSpace.lg),
            _LargeCard(
              pal: pal,
              icon: Symbols.menu_book,
              title: 'القرآن الكريم',
              subtitle: 'المصحف والتفسير والتجويد',
              hero: true,
              onTap: () => _open(context, const QuranScreen()),
            ),
            const SizedBox(height: MaabSpace.sm),
            _LargeCard(
              pal: pal,
              icon: Symbols.spa,
              title: 'الأذكار',
              subtitle: 'أذكار الصباح والمساء واليوم',
              onTap: () => _open(context, const AdhkarScreen()),
            ),
            const SizedBox(height: MaabSpace.sm),
            _LargeCard(
              pal: pal,
              icon: Symbols.auto_awesome,
              title: 'أسماء الله الحسنى',
              subtitle: 'التسعة والتسعون اسماً بمعانيها',
              onTap: () => _open(context, const NamesScreen()),
            ),
            const SizedBox(height: MaabSpace.sm),
            _LargeCard(
              pal: pal,
              icon: Symbols.nightlight,
              title: 'رمضان',
              subtitle: 'الإمساكية وختمة القرآن وأعمال الشهر',
              onTap: () => _open(context, const RamadanScreen()),
            ),
            const SizedBox(height: MaabSpace.md),
            _SmallGrid(pal: pal, items: small),
          ],
        ),
      ),
    );
  }
}

// ------------------------------------------------------------------ الترويسة

class _Header extends StatelessWidget {
  const _Header({
    required this.pal,
    required this.onSearch,
    required this.onAlerts,
  });
  final _Pal pal;
  final VoidCallback onSearch;
  final VoidCallback onAlerts;

  @override
  Widget build(BuildContext context) => Row(
        children: [
          Text('رشاد', style: MaabText.wordmark.copyWith(color: MaabTheme.paletteOf(context).goldInk)),
          const Spacer(),
          _IconButton(
            pal: pal,
            icon: Symbols.search,
            tooltip: 'ابحث',
            onTap: onSearch,
          ),
          const SizedBox(width: MaabSpace.xs),
          _IconButton(
            pal: pal,
            icon: Symbols.notifications,
            tooltip: 'التنبيهات',
            onTap: onAlerts,
          ),
        ],
      );
}

class _IconButton extends StatelessWidget {
  const _IconButton({
    required this.pal,
    required this.icon,
    required this.tooltip,
    required this.onTap,
  });
  final _Pal pal;
  final IconData icon;
  final String tooltip;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Tooltip(
        message: tooltip,
        child: InkWell(
          borderRadius: BorderRadius.circular(MaabRadius.iconButton),
          onTap: onTap,
          child: Container(
            width: MaabSize.iconButton,
            height: MaabSize.iconButton,
            decoration: BoxDecoration(
              color: pal.card,
              borderRadius: BorderRadius.circular(MaabRadius.iconButton),
              border: Border.all(color: pal.line),
            ),
            child: Icon(icon, size: 17, color: pal.goldInk),
          ),
        ),
      );
}

// --------------------------------------------------------- شريط الصلاة القادمة

class _PrayerPill extends StatelessWidget {
  const _PrayerPill({
    required this.pal,
    required this.name,
    required this.time,
    required this.city,
    required this.onTap,
  });
  final _Pal pal;
  final String name;
  final String time;
  final String city;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => InkWell(
        borderRadius: BorderRadius.circular(MaabRadius.pill),
        onTap: onTap,
        child: Container(
          height: 44,
          padding: const EdgeInsets.symmetric(horizontal: MaabSpace.md),
          decoration: BoxDecoration(
            color: pal.card,
            borderRadius: BorderRadius.circular(MaabRadius.pill),
            border: Border.all(color: pal.line),
          ),
          child: Row(
            children: [
              Icon(Symbols.mosque, size: 17, color: pal.goldInk),
              const SizedBox(width: MaabSpace.xs),
              Flexible(
                child: Text(
                  'الصلاة القادمة',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: MaabText.label.copyWith(color: pal.muted),
                ),
              ),
              const SizedBox(width: 6),
              Text(name, style: MaabText.smallTitle.copyWith(color: pal.ink)),
              const SizedBox(width: 6),
              Text(
                time,
                style: MaabText.smallTitle.copyWith(color: pal.goldInk),
              ),
              const Spacer(),
              Flexible(
                child: Text(
                  city,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: MaabText.label.copyWith(color: pal.muted),
                ),
              ),
              const SizedBox(width: 2),
              Icon(Symbols.chevron_right, size: 16, color: pal.muted),
            ],
          ),
        ),
      );
}

// ------------------------------------------------------------------ البحث

class _SearchField extends StatelessWidget {
  const _SearchField({required this.pal, required this.onTap});
  final _Pal pal;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => InkWell(
        borderRadius: BorderRadius.circular(MaabRadius.button),
        onTap: onTap,
        child: Container(
          height: 46,
          padding: const EdgeInsets.symmetric(horizontal: MaabSpace.sm),
          decoration: BoxDecoration(
            color: pal.card,
            borderRadius: BorderRadius.circular(MaabRadius.button),
            border: Border.all(color: pal.line),
          ),
          child: Row(
            children: [
              Icon(Symbols.search, size: 20, color: pal.goldInk),
              const SizedBox(width: MaabSpace.xs),
              Expanded(
                child: Text(
                  'ابحث في المصحف والأحاديث والأذكار',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: MaabText.body.copyWith(color: pal.muted),
                ),
              ),
            ],
          ),
        ),
      );
}

// ------------------------------------------------------------------ البطاقات

class _IconBox extends StatelessWidget {
  const _IconBox({
    required this.pal,
    required this.icon,
    required this.size,
    this.onGreen = false,
  });
  final _Pal pal;
  final IconData icon;
  final double size;
  final bool onGreen;

  @override
  Widget build(BuildContext context) => Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          color: onGreen ? Colors.white.withValues(alpha: 0.10) : pal.box,
          borderRadius: BorderRadius.circular(MaabRadius.sm),
        ),
        child: Icon(
          icon,
          size: size * 0.55,
          color: onGreen ? MaabColors.gold400 : pal.boxInk,
        ),
      );
}

class _LargeCard extends StatelessWidget {
  const _LargeCard({
    required this.pal,
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
    this.hero = false,
  });
  final _Pal pal;
  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;
  final bool hero;

  @override
  Widget build(BuildContext context) => InkWell(
        borderRadius: BorderRadius.circular(MaabRadius.card),
        onTap: onTap,
        child: Container(
          constraints: const BoxConstraints(minHeight: MaabSize.cardLargeHeight),
          padding: const EdgeInsets.all(MaabSpace.sm),
          decoration: BoxDecoration(
            color: hero ? null : pal.card,
            gradient: hero ? MaabGradients.cardGreen : null,
            borderRadius: BorderRadius.circular(MaabRadius.card),
            border: Border.all(
              color: hero
                  ? (pal.dark
                      ? MaabColors.gold500.withValues(alpha: 0.45)
                      : MaabColors.green600)
                  : pal.line,
            ),
            boxShadow: hero ? MaabShadow.cardGreen : MaabShadow.card,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  _IconBox(
                    pal: pal,
                    icon: icon,
                    size: MaabSize.iconLarge,
                    onGreen: hero,
                  ),
                  const Spacer(),
                  Icon(
                    Symbols.chevron_right,
                    size: 18,
                    color: hero
                        ? MaabColors.gold400.withValues(alpha: 0.8)
                        : pal.muted,
                  ),
                ],
              ),
              const SizedBox(height: MaabSpace.sm),
              Text(
                title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: MaabText.h1.copyWith(
                  height: 1.25,
                  color: hero ? MaabColors.onGreen : pal.ink,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                subtitle,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: MaabText.body.copyWith(
                  color: hero ? pal.heroMuted : pal.ink2,
                ),
              ),
            ],
          ),
        ),
      );
}

class _SmallGrid extends StatelessWidget {
  const _SmallGrid({required this.pal, required this.items});
  final _Pal pal;
  final List<_Item> items;

  @override
  Widget build(BuildContext context) {
    final rows = <Widget>[];
    for (var i = 0; i < items.length; i += 2) {
      final left = items[i];
      final right = i + 1 < items.length ? items[i + 1] : null;
      rows.add(
        Padding(
          padding: EdgeInsets.only(top: i == 0 ? 0 : MaabSize.cardGap),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(child: _SmallCard(pal: pal, item: left)),
              const SizedBox(width: MaabSize.cardGap),
              Expanded(
                child: right == null
                    ? const SizedBox.shrink()
                    : _SmallCard(pal: pal, item: right),
              ),
            ],
          ),
        ),
      );
    }
    return Column(children: rows);
  }
}

class _SmallCard extends StatelessWidget {
  const _SmallCard({required this.pal, required this.item});
  final _Pal pal;
  final _Item item;

  @override
  Widget build(BuildContext context) => InkWell(
        borderRadius: BorderRadius.circular(MaabRadius.card),
        onTap: item.open,
        child: Container(
          constraints: const BoxConstraints(minHeight: MaabSize.cardSmallHeight),
          padding: const EdgeInsets.all(MaabSpace.md),
          decoration: BoxDecoration(
            color: pal.card,
            borderRadius: BorderRadius.circular(MaabRadius.card),
            border: Border.all(color: pal.line),
            boxShadow: MaabShadow.card,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _IconBox(pal: pal, icon: item.icon, size: MaabSize.iconSmall),
              const SizedBox(height: MaabSpace.sm),
              Text(
                item.title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: MaabText.cardTitle.copyWith(color: pal.ink),
              ),
              const SizedBox(height: 2),
              Text(
                item.subtitle,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: MaabText.label.copyWith(color: pal.muted),
              ),
            ],
          ),
        ),
      );
}

class _Item {
  const _Item(this.icon, this.title, this.subtitle, this.open);
  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback open;
}

