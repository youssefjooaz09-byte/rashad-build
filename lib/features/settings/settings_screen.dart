import 'package:flutter/material.dart';

import '../../core/app_state.dart';
import '../../core/backup.dart';
import '../../core/reminders.dart';
import '../../core/format.dart';
import '../../core/strings.dart';
import '../../core/updater.dart';
import '../../data/reciters_repo.dart';
import '../../theme/maab_theme.dart';
import '../../theme/maab_widgets.dart';
import '../../widgets/common.dart';
import '../content/achievements_screen.dart';
import '../content/favourites_screen.dart';
import '../content/search_screen.dart';
import '../more/all_sections_screen.dart';
import '../circles/circles_screens.dart' show openUrl;
import '../more/more_screens.dart';
import '../quran/reciter_picker.dart';
import '../quran/reciters_screen.dart';
import '../ramadan/ramadan_screen.dart';
import 'reminders_screen.dart';
import 'sources_screen.dart';
import 'storage_screen.dart';
import '../../theme/app_theme.dart';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    final theme = Theme.of(context);
    final p = MaabTheme.paletteOf(context);

    return Scaffold(
      appBar: MaabGreenAppBar(title: context.tr('settings.title')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 6, 20, 28),
        children: [
          const _ProfileHeader(),
          SectionHeader(title: context.tr('settings.theme')),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                children: [
                  SegmentedButton<String>(
                    segments: [
                      ButtonSegment(
                        value: 'light',
                        label: Text(context.tr('settings.light')),
                      ),
                      ButtonSegment(
                        value: 'dark',
                        label: Text(context.tr('settings.dark')),
                      ),
                      ButtonSegment(
                        value: 'system',
                        label: Text(context.tr('settings.system')),
                      ),
                    ],
                    selected: {state.themeKey},
                    onSelectionChanged: (s) => state.setTheme(s.first),
                    showSelectedIcon: false,
                    // من غير أيقونات وبنص أصغر: «حسب النظام» كان بينكسر على سطرين.
                    style: ButtonStyle(
                      textStyle: WidgetStatePropertyAll(
                        TextStyle(
                          fontFamily: AppTheme.uiFont,
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      padding: const WidgetStatePropertyAll(
                        EdgeInsets.symmetric(horizontal: 6, vertical: 10),
                      ),
                    ),
                  ),
                  const SizedBox(height: 8),
                  Align(
                    alignment: AlignmentDirectional.centerStart,
                    child: Text(
                      '«حسب النظام» معناها إن التطبيق يتبع وضع الموبايل (فاتح/ليلي) أوتوماتيك.',
                      style: theme.textTheme.labelSmall,
                    ),
                  ),
                ],
              ),
            ),
          ),
          SectionHeader(title: context.tr('settings.quranSize')),
          Card(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(14, 6, 14, 10),
              child: Row(
                children: [
                  Text('أ', style: theme.textTheme.bodySmall),
                  Expanded(
                    child: Slider(
                      value: state.quranScale,
                      min: 0.8,
                      max: 1.6,
                      divisions: 8,
                      onChanged: state.setQuranScale,
                    ),
                  ),
                  Text('أ', style: theme.textTheme.headlineSmall),
                ],
              ),
            ),
          ),
          SectionHeader(title: 'حجم خط الأذكار'),
          Card(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(14, 6, 14, 10),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Text('أ', style: theme.textTheme.bodySmall),
                      Expanded(
                        child: Slider(
                          value: state.adhkarScale,
                          min: 0.8,
                          max: 1.6,
                          divisions: 8,
                          onChanged: state.setAdhkarScale,
                        ),
                      ),
                      Text('أ', style: theme.textTheme.headlineSmall),
                    ],
                  ),
                  Padding(
                    padding: const EdgeInsets.only(bottom: 6),
                    child: Text(
                      'يكبّر نص الأذكار والأدعية، والاختيار محفوظ.',
                      style: theme.textTheme.labelSmall,
                    ),
                  ),
                ],
              ),
            ),
          ),
          SectionHeader(title: context.tr('settings.reciter')),
          const _ReciterCard(),
          Padding(
            padding: const EdgeInsets.fromLTRB(6, 6, 6, 0),
            child: Text(
              'ده القارئ اللي التطبيق يبدأ بيه التلاوة، وتقدر تغيّره في أي وقت من شاشة القرآن.',
              style: theme.textTheme.labelSmall,
            ),
          ),
          SectionHeader(title: 'الوقت الصامت'),
          Card(
            child: Column(
              children: [
                SwitchListTile(
                  value: state.quietOn,
                  onChanged: (v) async {
                    await state.setQuietOn(v);
                    await Reminders.i.rescheduleAll(state);
                  },
                  secondary: Icon(
                    Icons.do_not_disturb_on_rounded,
                    color: p.goldInk,
                  ),
                  title: const Text('وقت صامت للإشعارات'),
                  subtitle: const Text(
                    'في الوقت ده التطبيق مايشغلش تذكيرات الأذكار والورد والصلاة على النبي.',
                  ),
                ),
                if (state.quietOn) ...[
                  const Divider(height: 1),
                  ListTile(
                    leading: Icon(Icons.bedtime_rounded, color: p.goldInk),
                    title: const Text('من'),
                    trailing: Text(
                      state.quietFrom,
                      style: theme.textTheme.titleMedium,
                    ),
                    onTap: () async {
                      final picked = await _pickClock(context, state.quietFrom);
                      if (picked == null) return;
                      await state.setQuietFrom(picked);
                      await Reminders.i.rescheduleAll(state);
                    },
                  ),
                  ListTile(
                    leading: Icon(Icons.wb_twilight_rounded, color: p.goldInk),
                    title: const Text('إلى'),
                    trailing: Text(
                      state.quietTo,
                      style: theme.textTheme.titleMedium,
                    ),
                    onTap: () async {
                      final picked = await _pickClock(context, state.quietTo);
                      if (picked == null) return;
                      await state.setQuietTo(picked);
                      await Reminders.i.rescheduleAll(state);
                    },
                  ),
                  const Divider(height: 1),
                  SwitchListTile(
                    value: state.quietPrayer,
                    onChanged: (v) async {
                      await state.setQuietPrayer(v);
                      await Reminders.i.rescheduleAll(state);
                    },
                    secondary: Icon(Icons.mosque_rounded, color: p.goldInk),
                    title: const Text('إشعارات الصلاة تفضل شغالة'),
                    subtitle: const Text(
                      'لو قفلتها، تنبيه الصلاة كمان بيتكتم في الوقت الصامت.',
                    ),
                  ),
                ],
              ],
            ),
          ),
          SectionHeader(title: 'التشغيل والتحميل'),
          Card(
            child: Column(
              children: [
                ListTile(
                  leading: Icon(Icons.headphones_rounded, color: p.goldInk),
                  title: const Text('تشغيل الصوت في الخلفية'),
                  subtitle: const Text(
                    'التلاوة تفضل شغالة لو خرجت من التطبيق، وأزرار التشغيل في إشعار الميديا.',
                  ),
                ),
                const Divider(height: 1),
                ListTile(
                  leading: Icon(Icons.sd_storage_rounded, color: p.goldInk),
                  title: const Text('التحميل والمساحة'),
                  subtitle: const Text(
                    'الكتب المحمّلة على جهازك، حجمها، ومسحها لو احتجت مساحة.',
                  ),
                  trailing: const Icon(Icons.chevron_right_rounded),
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute(builder: (_) => const StorageScreen()),
                  ),
                ),
                const Divider(height: 1),
                ListTile(
                  leading: Icon(Icons.queue_music_rounded, color: p.goldInk),
                  title: const Text('قوائم التشغيل والتنزيلات'),
                  subtitle: const Text(
                    'قوائمك المحفوظة والملفات اللي نزّلتها على جهازك.',
                  ),
                  trailing: const Icon(Icons.chevron_right_rounded),
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (_) => const PlaylistsDownloadsScreen(),
                    ),
                  ),
                ),
              ],
            ),
          ),
          SectionHeader(title: 'نسخة احتياطية'),
          Card(
            child: Column(
              children: [
                ListTile(
                  leading: Icon(Icons.backup_rounded, color: p.goldInk),
                  title: const Text('تصدير نسخة احتياطية'),
                  subtitle: const Text(
                    'ملف صغير فيه المفضلة وموضع القراءة والختمة والأذكار والإعدادات.',
                  ),
                  onTap: () async {
                    try {
                      await Backup.shareFile(state);
                      if (context.mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text('النسخة جاهزة — اختار فين تحفظها'),
                          ),
                        );
                      }
                    } catch (e) {
                      if (context.mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(content: Text('تعذر التصدير: $e')),
                        );
                      }
                    }
                  },
                ),
                const Divider(height: 1),
                ListTile(
                  leading: Icon(Icons.restore_rounded, color: p.goldInk),
                  title: const Text('استرجاع من نسخة'),
                  subtitle: const Text(
                    'اختار ملف النسخة الاحتياطية وهيرجع كل حاجة زي ما كانت.',
                  ),
                  trailing: const Icon(Icons.folder_open_rounded),
                  onTap: () async {
                    try {
                      final n = await Backup.restoreFromPicker(state);
                      if (!context.mounted) return;
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text(
                            n == null ? 'اتلغى الاسترجاع' : 'اتسترجع $n إعداد',
                          ),
                        ),
                      );
                      await Reminders.i.rescheduleAll(state);
                    } catch (e) {
                      if (context.mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(content: Text('الملف مش نسخة صحيحة: $e')),
                        );
                      }
                    }
                  },
                ),
              ],
            ),
          ),
          SectionHeader(title: 'القسم اللي يفتح عليه التطبيق'),
          Card(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  DropdownButton<int>(
                    isExpanded: true,
                    value: state.startTab.clamp(0, 4),
                    items: const [
                      DropdownMenuItem(value: 0, child: Text('الرئيسية')),
                      DropdownMenuItem(value: 1, child: Text('القرآن')),
                      DropdownMenuItem(value: 2, child: Text('الأذكار')),
                      DropdownMenuItem(value: 3, child: Text('المكتبة')),
                      DropdownMenuItem(value: 4, child: Text('الإعدادات')),
                    ],
                    onChanged: (v) {
                      if (v != null) state.setStartTab(v);
                    },
                  ),
                  const SizedBox(height: 6),
                  Text(
                    'التطبيق يفتح على القسم ده كل مرة، وباقي التابات زي ما هي.',
                    style: theme.textTheme.labelSmall,
                  ),
                ],
              ),
            ),
          ),
          SectionHeader(title: 'المزيد'),
          Card(
            child: Column(
              children: [
                ListTile(
                  leading: Icon(
                    Icons.notifications_active_rounded,
                    color: p.goldInk,
                  ),
                  title: const Text('التذكيرات والإشعارات'),
                  subtitle: const Text(
                    'تنبيهات الصلاة بصوتها، الصلاة على النبي، أذكار وورد',
                  ),
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute(builder: (_) => const RemindersScreen()),
                  ),
                ),
                const Divider(height: 1),
                ListTile(
                  leading: Icon(Icons.search_rounded, color: p.goldInk),
                  title: const Text('بحث شامل'),
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute(builder: (_) => const SearchScreen()),
                  ),
                ),
                const Divider(height: 1),
                ListTile(
                  leading: Icon(Icons.bookmark_rounded, color: p.goldInk),
                  title: const Text('المفضلة'),
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute(builder: (_) => const FavouritesScreen()),
                  ),
                ),
                const Divider(height: 1),
                ListTile(
                  leading: Icon(Icons.emoji_events_rounded, color: p.goldInk),
                  title: const Text('الإنجازات'),
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (_) => const AchievementsScreen(),
                    ),
                  ),
                ),
                const Divider(height: 1),
                ListTile(
                  leading: Icon(Icons.nightlight_round, color: p.goldInk),
                  title: const Text('رمضان'),
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute(builder: (_) => const RamadanScreen()),
                  ),
                ),
                const Divider(height: 1),
                ListTile(
                  leading: Icon(Icons.grid_view_rounded, color: p.goldInk),
                  title: const Text('جميع الأقسام'),
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (_) => const AllSectionsScreen(),
                    ),
                  ),
                ),

                const Divider(height: 1),
                ListTile(
                  leading: Icon(Icons.menu_book_rounded, color: p.goldInk),
                  title: const Text('المصادر'),
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute(builder: (_) => const SourcesScreen()),
                  ),
                ),
                const Divider(height: 1),
                ListTile(
                  leading: Icon(Icons.chat_bubble_rounded, color: p.goldInk),
                  title: const Text('تواصل مع المطور'),
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute(builder: (_) => const ContactScreen()),
                  ),
                ),
                const Divider(height: 1),
                ListTile(
                  leading: Icon(Icons.share_rounded, color: p.goldInk),
                  title: const Text('شارك التطبيق'),
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute(builder: (_) => const ShareScreen()),
                  ),
                ),
              ],
            ),
          ),
          SectionHeader(title: context.tr('settings.about')),
          Card(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const LogoBadge(size: 46),
                      const SizedBox(width: 12),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('رشاد', style: theme.textTheme.headlineSmall),
                          FutureBuilder(
                            future: Updater.installed(),
                            builder: (context, snap) => Text(
                              snap.hasData
                                  ? 'الإصدار ${ar(snap.data!.name)} (${ar(snap.data!.code)})'
                                  : 'الإصدار',
                              style: theme.textTheme.bodySmall,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Align(
                    alignment: AlignmentDirectional.centerStart,
                    child: OutlinedButton.icon(
                      onPressed: () => _checkUpdates(context),
                      icon: const Icon(
                        Icons.system_update_alt_rounded,
                        size: 18,
                      ),
                      label: const Text('افحص التحديثات'),
                    ),
                  ),
                  const SizedBox(height: 14),
                  Text(
                    'تطبيق إسلامي مجاني بالكامل، يعمل على جهازك بدون حساب ولا إعلانات ولا اشتراكات.',
                    style: theme.textTheme.bodyMedium,
                  ),
                  const SizedBox(height: 10),
                  Text(
                    'خط المصحف: Uthmanic Hafs من مجمع الملك فهد لطباعة المصحف الشريف (KFGQPC)، ومتاح للاستخدام مجانًا.',
                    style: theme.textTheme.bodySmall,
                  ),
                  const SizedBox(height: 10),
                  const SizedBox(height: 14),
                  const SizedBox(height: 8),
                  OutlinedButton.icon(
                    onPressed: () =>
                        openUrl(context, kSiteUrl, fail: 'تعذّر فتح الموقع'),
                    icon: const Icon(Icons.public_rounded, size: 18),
                    label: const Text('زور موقع رشاد'),
                  ),
                  const SizedBox(height: 8),
                  OutlinedButton.icon(
                    onPressed: () => openUrl(
                      context,
                      kPrivacyUrl,
                      fail: 'تعذّر فتح صفحة الخصوصية',
                    ),
                    icon: const Icon(Icons.privacy_tip_rounded, size: 18),
                    label: const Text('سياسة الخصوصية'),
                  ),
                  const SizedBox(height: 14),
                  Text(
                    'هذا العمل صنع لوجه الله وابتغاء مرضاته ولا تنسونا من صالح دعائكم',
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: p.goldInk,
                      fontFamily: 'Amiri',
                      fontSize: 14,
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

  /// فحص يدوي: المستخدم بيدوس بنفسه فبيشوف نتيجة واضحة بدل ما يستنى الفحص
  /// التلقائي. النتيجة هنا ما بتتسجّلش كـ«اتسأل عن النسخة»، عشان التنبيه
  /// التلقائي يفضل شغال لو دوس «لاحقًا».
  Future<void> _checkUpdates(BuildContext context) async {
    final messenger = ScaffoldMessenger.of(context);
    final r = await Updater.checkNow();
    if (!context.mounted) return;
    switch (r.result) {
      case UpdateCheckResult.newer:
        await showMaabUpdatePrompt(context, r.info!);
      case UpdateCheckResult.upToDate:
        messenger.showSnackBar(
          const SnackBar(content: Text('أنت على أحدث نسخة من رشاد')),
        );
      case UpdateCheckResult.failed:
        messenger.showSnackBar(
          const SnackBar(
            content: Text(
              'مش قادر أوصل للسيرفر دلوقتي — اتأكد من الإنترنت وجرّب تاني',
            ),
          ),
        );
    }
  }

  Future<String?> _pickClock(BuildContext context, String current) async {
    final parts = current.split(':');
    final initial = TimeOfDay(
      hour: int.tryParse(parts.first) ?? 22,
      minute: parts.length > 1 ? int.tryParse(parts.last) ?? 0 : 0,
    );
    final picked = await showTimePicker(context: context, initialTime: initial);
    if (picked == null) return null;
    return '${picked.hour.toString().padLeft(2, '0')}:${picked.minute.toString().padLeft(2, '0')}';
  }
}

/// كارت «القارئ الافتراضي»: بيحمّل قايمة القرّاء لوحده، عشان ما يظهرش فاضي
/// لو المستخدم فتح الإعدادات قبل شاشة القرآن.
class _ReciterCard extends StatefulWidget {
  const _ReciterCard();

  @override
  State<_ReciterCard> createState() => _ReciterCardState();
}

class _ReciterCardState extends State<_ReciterCard> {
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    RecitersRepo.i.load().whenComplete(() {
      if (mounted) setState(() => _loading = false);
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final p = MaabTheme.paletteOf(context);
    final state = AppScope.of(context);
    final reciter = RecitersRepo.i.byKey(state.reciterKey);
    final name = reciter.name.isNotEmpty
        ? reciter.name
        : (_loading ? 'بيتم التحميل…' : 'ياسر الدوسري');
    final sub = reciter.riwaya.isNotEmpty
        ? reciter.riwaya
        : 'اضغط لتغيير القارئ الافتراضي';
    return Card(
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
        leading: CircleAvatar(
          backgroundColor: p.gold.withValues(alpha: 0.10),
          child: Text(
            name.substring(0, 1),
            style: theme.textTheme.titleMedium?.copyWith(color: p.goldInk),
          ),
        ),
        title: Text(name, style: theme.textTheme.titleMedium),
        subtitle: Text(sub, style: theme.textTheme.bodySmall),
        trailing: const Icon(Icons.chevron_right_rounded),
        onTap: () async {
          final picked = await showReciterPicker(
            context,
            selectedKey: state.reciterKey,
          );
          if (picked != null) await state.setReciter(picked.key);
        },
      ),
    );
  }
}

/// هيدر «حسابي»: صورة دائرية بالاسم، وتحتها وصف قصير.
class _ProfileHeader extends StatelessWidget {
  const _ProfileHeader();

  @override
  Widget build(BuildContext context) {
    final p = MaabTheme.paletteOf(context);
    final tt = Theme.of(context).textTheme;
    return MaabCard(
      padding: const EdgeInsets.fromLTRB(14, 14, 14, 14),
      child: Row(
        children: [
          Container(
            width: 52,
            height: 52,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: p.gold.withValues(alpha: 0.14),
              border: Border.all(color: p.gold.withValues(alpha: 0.5)),
            ),
            child: Icon(Icons.person_rounded, color: p.goldInk, size: 26),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'رشاد',
                  style: tt.titleLarge?.copyWith(
                    fontFamily: MaabFonts.brand,
                    color: p.text,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  'دليلك اليومي — إعداداتك وتفضيلاتك',
                  style: tt.labelSmall?.copyWith(color: p.muted),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
