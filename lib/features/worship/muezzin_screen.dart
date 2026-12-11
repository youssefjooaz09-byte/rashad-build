import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/app_state.dart';
import '../../core/clock.dart';
import '../../core/format.dart';
import '../../core/reminders.dart';
import '../../data/adhan_library.dart';
import '../../data/hijri.dart';
import '../../data/muezzin_catalog.dart';
import '../../data/prayer_times.dart';
import '../../theme/maab_theme.dart';
import '../../theme/maab_widgets.dart';
import '../quran/player.dart';
import '../../widgets/adhan_limits.dart';
import 'place_picker.dart';
import 'prayer_screen.dart';
import 'prayer_settings_screen.dart';
import '../../theme/maab_states.dart';

const _sound = MethodChannel('maab/sound');

/// مستوى صوت المنبّه الحالي في الجهاز وزر لفتح إعدادات الصوت (لا مزلاج وهمي:
/// التطبيق لا يغيّر صوت النظام، يعرضه ويفتح إعداداته).
class AlarmVolumeCard extends StatefulWidget {
  const AlarmVolumeCard({super.key});
  @override
  State<AlarmVolumeCard> createState() => _AlarmVolumeCardState();
}

class _AlarmVolumeCardState extends State<AlarmVolumeCard>
    with WidgetsBindingObserver {
  int? _cur;
  int? _max;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _read();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState s) {
    if (s == AppLifecycleState.resumed) _read();
  }

  Future<void> _read() async {
    try {
      final r = await _sound.invokeMethod<List<Object?>>('alarmVolume');
      if (r != null && mounted) {
        setState(() {
          _cur = (r[0] as num).toInt();
          _max = (r[1] as num).toInt();
        });
      }
    } catch (_) {}
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final p = MaabTheme.paletteOf(context);
    final known = _cur != null && _max != null && _max! > 0;
    return MaabCard(
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('صوت الأذان', style: theme.textTheme.titleSmall),
          const SizedBox(height: 6),
          Text(
            known
                ? 'مستوى صوت المنبّه الآن: ${ar(_cur!)} من ${ar(_max!)}'
                : 'يتبع مستوى صوت المنبّه في جهازك',
            style: theme.textTheme.bodyMedium,
          ),
          if (known) ...[
            const SizedBox(height: 6),
            LinearProgressIndicator(
              value: _cur! / _max!,
              color: p.goldInk,
              minHeight: 6,
            ),
          ],
          const SizedBox(height: 8),
          OutlinedButton.icon(
            onPressed: () async {
              try {
                await _sound.invokeMethod<bool>('openSoundSettings');
              } catch (_) {}
            },
            icon: Icon(Icons.volume_up_rounded, color: p.goldInk),
            label: const Text('فتح إعدادات الصوت'),
          ),
          OutlinedButton.icon(
            onPressed: () async {
              try {
                await _sound.invokeMethod<bool>('openBatterySettings');
              } catch (_) {}
            },
            icon: Icon(Icons.battery_saver_rounded, color: p.goldInk),
            label: const Text('استثناء رشاد من توفير البطارية'),
          ),
        ],
      ),
    );
  }
}

String _adhanName(String id) => adhanById(id)?.name ?? 'تنبيه رشاد الافتراضي';

const _modeLabel = {
  'full': 'أذان كامل',
  'alert': 'تنبيه صوتي مختصر',
  'silent': 'إشعار بلا صوت',
};

/// الصفحة الرئيسية لقسم المؤذّن: الصلاة القادمة والعد التنازلي والمواقيت
/// والمؤذّن المختار لكل صلاة وحالة الأذان التلقائي.
class MuezzinScreen extends StatefulWidget {
  const MuezzinScreen({super.key});

  @override
  State<MuezzinScreen> createState() => _MuezzinScreenState();
}

class _MuezzinScreenState extends State<MuezzinScreen> {
  Timer? _tick;
  @override
  void initState() {
    super.initState();
    _tick = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted) setState(() {});
    });
  }

  @override
  void dispose() {
    _tick?.cancel();
    super.dispose();
  }

  String _left(Duration d) => clock(d);

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    final theme = Theme.of(context);
    final p = MaabTheme.paletteOf(context);
    final city = state.city;
    final now = appNow();
    final times = PrayerTimes.forDate(now, city);
    final next = PrayerTimes.nextFor(now, city);
    final remain = next.time.difference(now);
    final anyOn = kPrayers.any((p) => state.prayerOn(p.key));

    Widget nav(IconData icon, String label, Widget Function() page) => Expanded(
      child: OutlinedButton(
        style: OutlinedButton.styleFrom(
          padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 4),
        ),
        onPressed: () =>
            Navigator.of(context)
                .push(MaterialPageRoute<void>(builder: (_) => page())),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, color: p.goldInk),
            const SizedBox(height: 4),
            Text(
              label,
              style: theme.textTheme.labelMedium,
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );

    return Scaffold(
      appBar: MaabGreenAppBar(title: 'المؤذّن'),
      body: ListenableBuilder(
        listenable: state,
        builder: (context, _) => ListView(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 28),
          children: [
            MaabCard(
              hero: true,
              padding: const EdgeInsets.fromLTRB(18, 16, 18, 16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '${city.name} · ${city.country}',
                    style: theme.textTheme.titleMedium?.copyWith(
                      color: p.onGreen,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    '${arabicDate(now)} · ${HijriDate.fromGregorian(now).formatted}',
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: p.onGreen.withValues(alpha: 0.78),
                    ),
                  ),
                  const SizedBox(height: 12),
                  Text(
                    'الصلاة القادمة: ${next.name}',
                    style: theme.textTheme.titleMedium?.copyWith(
                      color: MaabColors.gold400,
                    ),
                  ),
                  Text(
                    _left(remain),
                    style: theme.textTheme.displaySmall?.copyWith(
                      color: p.onGreen,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  Text(
                    'الساعة ${clockText(next.time)}',
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: p.onGreen.withValues(alpha: 0.78),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            MaabCard(
              padding: const EdgeInsets.all(14),
              child: Row(
                children: [
                  Icon(
                    anyOn
                        ? Icons.notifications_active_rounded
                        : Icons.notifications_off_outlined,
                    color: anyOn ? p.text : p.muted,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      anyOn
                          ? 'الأذان التلقائي مفعّل لـ ${ar(kPrayers.where((p) => state.prayerOn(p.key)).length)} صلوات'
                          : 'الأذان التلقائي متوقف. فعّله لكل صلاة من «أذان كل صلاة».',
                      style: theme.textTheme.bodyMedium,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            for (final pr in kPrayers)
              Container(
                margin: const EdgeInsets.only(bottom: 8),
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 10,
                ),
                decoration: BoxDecoration(
                  color: pr.name == next.name ? p.surfaceAlt : p.surface,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(
                    color: pr.name == next.name ? p.gold : p.border,
                  ),
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(pr.name, style: theme.textTheme.titleMedium),
                          Text(
                            !state.prayerOn(pr.key)
                                ? 'متوقف'
                                : state.prayerMode(pr.key) == 'full'
                                ? _adhanName(state.prayerAdhanId(pr.key))
                                : _modeLabel[state.prayerMode(pr.key)]!,
                            style: theme.textTheme.labelSmall,
                          ),
                        ],
                      ),
                    ),
                    Text(
                      clockText(pr.timeOf(times)),
                      style: theme.textTheme.titleLarge?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
              ),
            const SizedBox(height: 12),
            // حالة التنبيهات: إذن الإشعارات والمنبّهات الدقيقة والبطارية.
            // كانت في شاشة «صوت الأذان» المنفصلة، وبقت هنا في نفس الشاشة.
            AdhanLimits(state: state),
            const SizedBox(height: 8),

            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    style: OutlinedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(
                        vertical: 12,
                        horizontal: 4,
                      ),
                    ),
                    onPressed: () async {
                      final picked = await pickPlace(context);
                      if (picked != null) {
                        await state.setCity(picked);
                        await Reminders.i.rescheduleAll(state);
                      }
                    },
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.location_on_rounded, color: p.goldInk),
                        const SizedBox(height: 4),
                        Text(
                          'إدارة الموقع',
                          style: theme.textTheme.labelMedium,
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                nav(
                  Icons.calculate_rounded,
                  'طريقة الحساب',
                  () => const PrayerSettingsScreen(),
                ),
                const SizedBox(width: 8),
                nav(
                  Icons.access_time_rounded,
                  'جدول المواقيت',
                  () => const PrayerScreen(),
                ),
              ],
            ),
            const SizedBox(height: 12),
            const AlarmVolumeCard(),
            const SizedBox(height: 12),
            // «أذان كل صلاة» بقت قسم جوه نفس الشاشة، مش شاشة منفصلة تتفتح.
            const MuezzinPrayersSection(),
          ],
        ),
      ),
    );
  }
}

/// إعدادات كل صلاة على حدة: تشغيل/إيقاف، المؤذّن، النمط، إشعار قبل الصلاة،
/// وللفجر منبّه استيقاظ مستقل.
class MuezzinPrayersSection extends StatelessWidget {
  const MuezzinPrayersSection({super.key});

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    final theme = Theme.of(context);
    // متغيّر الحلقة اسمه p في هذه الشاشة، فاللوحة هنا باسم pal.
    final pal = MaabTheme.paletteOf(context);
    Future<void> after() => Reminders.i.rescheduleAll(state);
    return ListenableBuilder(
      listenable: state,
      builder: (context, _) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
            for (final p in kPrayers) ...[
              MaabCard(
                padding: const EdgeInsets.fromLTRB(14, 6, 14, 12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    SwitchListTile(
                      contentPadding: EdgeInsets.zero,
                      title: Text(
                        'أذان ${p.name}',
                        style: theme.textTheme.titleMedium,
                      ),
                      value: state.prayerOn(p.key),
                      onChanged: (v) async {
                        await state.setPrayerOn(p.key, v);
                        if (v) await Reminders.i.requestPermissions();
                        await after();
                      },
                    ),
                    ListTile(
                      contentPadding: EdgeInsets.zero,
                      title: Text(
                        p.key == 'fajr'
                            ? 'تنبيه قبل الفجر'
                            : 'إشعار قبل الصلاة',
                      ),
                      subtitle: Text(
                        state.preMinutes(p.key) == 0
                            ? 'متوقف'
                            : (state.prayerOn(p.key)
                                  ? 'قبلها بـ ${ar(state.preMinutes(p.key))} دقيقة'
                                  : 'متوقف — أذان الصلاة مقفول'),
                      ),
                      trailing: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          IconButton(
                            icon: const Icon(
                              Icons.remove_circle_outline_rounded,
                            ),
                            onPressed: state.preMinutes(p.key) == 0
                                ? null
                                : () async {
                                    await state.setPreMinutes(
                                      p.key,
                                      state.preMinutes(p.key) - 5,
                                    );
                                    await after();
                                  },
                          ),
                          IconButton(
                            icon: const Icon(Icons.add_circle_outline_rounded),
                            onPressed: () async {
                              // أول مرة: ١٠ دقايق زي الافتراضي، ومعاها بنشغّل
                              // أذان الصلاة نفسه لأن الإشعار بيتعطّل لو مقفول.
                              final next = state.preMinutes(p.key) == 0
                                  ? AppState.kDefaultPreMinutes
                                  : state.preMinutes(p.key) + 5;
                              await state.setPreMinutes(p.key, next);
                              if (!state.prayerOn(p.key)) {
                                await state.setPrayerOn(p.key, true);
                                await Reminders.i.requestPermissions();
                              }
                              await after();
                            },
                          ),
                        ],
                      ),
                    ),
                    if (state.prayerOn(p.key)) ...[
                      Wrap(
                        spacing: 8,
                        children: [
                          for (final m in _modeLabel.entries)
                            ChoiceChip(
                              label: Text(m.value),
                              selected: state.prayerMode(p.key) == m.key,
                              onSelected: (_) async {
                                await state.setPrayerMode(p.key, m.key);
                                await after();
                              },
                            ),
                        ],
                      ),
                      if (state.prayerMode(p.key) == 'full')
                        ListTile(
                          contentPadding: EdgeInsets.zero,
                          title: const Text('المؤذّن'),
                          subtitle: Text(
                            _adhanName(state.prayerAdhanId(p.key)),
                          ),
                          trailing: const Icon(Icons.chevron_right_rounded),
                          onTap: () async {
                            final id = await Navigator.of(context).push<String>(
                              MaterialPageRoute(
                                builder: (_) =>
                                    MuezzinLibraryScreen(pickFor: p.key),
                              ),
                            );
                            if (id != null) {
                              await state.setPrayerAdhan(p.key, id);
                              await after();
                            }
                          },
                        ),
                      if (p.key == 'fajr') ...[
                        SwitchListTile(
                          contentPadding: EdgeInsets.zero,
                          title: const Text('تنبيه الاستيقاظ'),
                          subtitle: Text(
                            'منبّه مستقل قبل الفجر بـ ${ar(state.wakeMinutes)} دقيقة، منفصل عن الأذان',
                          ),
                          value: state.wakeOn,
                          onChanged: (v) async {
                            await state.setWake(on: v);
                            await after();
                          },
                        ),
                        if (state.wakeOn)
                          Slider(
                            min: 5,
                            max: 120,
                            divisions: 23,
                            value: state.wakeMinutes.clamp(5, 120).toDouble(),
                            label: ar(state.wakeMinutes),
                            onChanged: (v) => state.setWake(minutes: v.round()),
                            onChangeEnd: (_) => after(),
                          ),
                      ],
                      OutlinedButton.icon(
                        onPressed: () => Reminders.i.showPrayerNow(
                          name: p.name,
                          key: p.key,
                          state: state,
                        ),
                        icon: Icon(
                          Icons.notifications_active_rounded,
                          color: pal.goldInk,
                        ),
                        label: const Text('جرّب التنبيه الآن'),
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(height: 8),
            ],
            Text(
              'الصوت يتبع إعدادات صوت التنبيهات في جهازك. الأذان يُشغَّل كإشعار بصوت المنبّه، والتحكم في مستواه من أزرار الصوت ومن إعدادات الجهاز.',
              style: theme.textTheme.bodySmall,
            ),
        ],
      ),
    );
  }
}
/// مكتبة المؤذنين: بحث وتصنيف حسب الدولة والمسجد، معاينة صوتية، مفضلة، وتنزيل
/// للاستماع بدون إنترنت. الكتالوج البعيد يتجدد من الموقع دون تحديث التطبيق.
/// عند فتحها لاختيار أذان صلاة ([pickFor]) ترجع معرّف المؤذّن المختار.
class MuezzinLibraryScreen extends StatefulWidget {
  const MuezzinLibraryScreen({super.key, this.pickFor});
  final String? pickFor;

  @override
  State<MuezzinLibraryScreen> createState() => _MuezzinLibraryScreenState();
}

class _MuezzinLibraryScreenState extends State<MuezzinLibraryScreen> {
  final _cat = MuezzinCatalog.i;
  final _audio = AudioController.i;
  String _needle = '';
  String? _country;
  bool _favOnly = false;

  @override
  void initState() {
    super.initState();
    _cat.load().then((_) {
      if (mounted) setState(() {});
    });
  }

  AudioItem _item(MuezzinEntry e) => AudioItem(
    id: e.isBundled ? 'adhan:${e.id}' : e.url,
    title: e.name,
    subtitle: 'الأذان',
    url: e.url,
  );

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    final theme = Theme.of(context);
    final p = MaabTheme.paletteOf(context);
    final n = _needle.trim();
    final fav = state.favMuezzins;
    final list = [
      for (final e in _cat.all)
        if ((_country == null || e.country == _country) &&
            (!_favOnly || fav.contains(e.id)) &&
            (n.isEmpty ||
                e.name.contains(n) ||
                e.country.contains(n) ||
                e.mosque.contains(n)))
          e,
    ];
    if (_cat.all.isEmpty) {
      return Scaffold(
        appBar: AppBar(
          title: Text(
            widget.pickFor == null ? 'مكتبة المؤذنين' : 'اختر المؤذّن',
          ),
        ),
        body: const MaabStateView.empty(
          title: 'مكتبة المؤذنين فاضية',
          message: 'مفيش أصوات أذان متاحة دلوقتي. أول ما تتضاف هتظهر هنا.',
          icon: Icons.library_music_outlined,
        ),
      );
    }
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.pickFor == null ? 'مكتبة المؤذنين' : 'اختر المؤذّن'),
        actions: [
          IconButton(
            icon: Icon(
              _favOnly ? Icons.favorite_rounded : Icons.favorite_border_rounded,
              color: _favOnly ? p.goldInk : p.muted,
            ),
            onPressed: () => setState(() => _favOnly = !_favOnly),
          ),
        ],
      ),
      body: ListenableBuilder(
        listenable: Listenable.merge([state, _audio]),
        builder: (context, _) => Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 4),
              child: MaabSearchField(
                hint: 'ابحث بالاسم أو الدولة أو المسجد',
                onChanged: (v) => setState(() => _needle = v),
              ),
            ),
            if (_cat.failed && _cat.remote.isEmpty)
              MaabStateBanner(
                message:
                    'تعذّر تحميل قائمة المؤذنين من الموقع. اتأكد من الإنترنت.',
                onRetry: () async {
                  await _cat.load();
                  if (mounted) setState(() {});
                },
              ),
            SizedBox(
              height: 46,
              child: ListView(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 20),
                children: [
                  Padding(
                    padding: const EdgeInsets.all(4),
                    child: ChoiceChip(
                      label: const Text('الكل'),
                      selected: _country == null,
                      onSelected: (_) => setState(() => _country = null),
                    ),
                  ),
                  for (final c in _cat.countries)
                    Padding(
                      padding: const EdgeInsets.all(4),
                      child: ChoiceChip(
                        label: Text(c),
                        selected: _country == c,
                        onSelected: (_) => setState(() => _country = c),
                      ),
                    ),
                ],
              ),
            ),
            Expanded(
              child: list.isEmpty
                  ? const MaabStateView.empty(
                      title: 'مفيش مؤذن بالاسم ده',
                      message: 'جرّب اسم تاني أو اختار دولة تانية.',
                      icon: Symbols.search_off,
                    )
                  : ListView.builder(
                      padding: const EdgeInsets.fromLTRB(20, 4, 20, 100),
                      itemCount: list.length,
                      itemBuilder: (ctx, i) {
                        final e = list[i];
                        final it = _item(e);
                        final playing =
                            _audio.current?.id == it.id &&
                            _audio.player.playing;
                        final dl = _audio.downloading[it.id];
                        final done = _audio.downloaded.contains(it.id);
                        final sub = [
                          e.country,
                          if (e.mosque.isNotEmpty) e.mosque,
                        ].join(' · ');
                        return MaabCard(
                          padding: EdgeInsets.zero,
                          child: ListTile(
                            title: Text(e.name),
                            subtitle: Text(
                              '$sub${e.bytes != null ? ' · ${ar((e.bytes! / 1048576).toStringAsFixed(1))} م.ب' : ''}'
                              '\n${e.credit.isEmpty ? '' : '${e.credit} · '}${e.license}',
                              style: theme.textTheme.labelSmall,
                            ),
                            isThreeLine: true,
                            leading: IconButton(
                              icon: Icon(
                                playing
                                    ? Icons.stop_circle_rounded
                                    : Icons.play_circle_outline_rounded,
                                color: p.goldInk,
                                size: 32,
                              ),
                              onPressed: () =>
                                  playing ? _audio.stop() : _audio.playOne(it),
                            ),
                            trailing: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                IconButton(
                                  icon: Icon(
                                    fav.contains(e.id)
                                        ? Icons.favorite_rounded
                                        : Icons.favorite_border_rounded,
                                    color: fav.contains(e.id)
                                        ? p.goldInk
                                        : p.muted,
                                  ),
                                  onPressed: () => state.toggleFavMuezzin(e.id),
                                ),
                                if (!e.isBundled)
                                  dl != null
                                      ? SizedBox(
                                          width: 22,
                                          height: 22,
                                          child: CircularProgressIndicator(
                                            strokeWidth: 2.5,
                                            value: dl == 0 ? null : dl,
                                          ),
                                        )
                                      : IconButton(
                                          icon: Icon(
                                            done
                                                ? Icons.delete_outline_rounded
                                                : Icons.download_rounded,
                                          ),
                                          onPressed: () => done
                                              ? _audio.removeDownload(it)
                                              : _audio.download(it),
                                        ),
                              ],
                            ),
                            onTap: widget.pickFor == null
                                ? null
                                : () {
                                    if (!e.isBundled) {
                                      ScaffoldMessenger.of(context)
                                          .showSnackBar(
                                            const SnackBar(
                                              content: Text(
                                                'هذا المؤذّن للاستماع والتنزيل فقط الآن؛ صوت الأذان في الإشعار يلزم أن يكون مضمّنًا في التطبيق.',
                                              ),
                                            ),
                                          );
                                      return;
                                    }
                                    Navigator.of(context).pop(e.id);
                                  },
                          ),
                        );
                      },
                    ),
            ),
          ],
        ),
      ),
    );
  }
}
