import 'dart:async';

import 'package:flutter/material.dart';

import '../../data/models.dart';
import '../../data/radio_sources.dart';
import '../../theme/maab_theme.dart';
import '../circles/circles_screens.dart' show openUrl;
import '../home/site_hero.dart';
import '../quran/player.dart';
import 'site_page.dart';

/// «إذاعة القرآن الكريم من القاهرة» بنفس صفحة الموقع: البث المباشر، زر
/// التشغيل، مؤقّت النوم، وروابط المصدر.
class SiteRadioScreen extends StatefulWidget {
  const SiteRadioScreen({super.key});

  @override
  State<SiteRadioScreen> createState() => _SiteRadioScreenState();
}

class _SiteRadioScreenState extends State<SiteRadioScreen> {
  static const _timers = <String, int>{
    'بدون': 0,
    '١٥ دقيقة': 15,
    '٣٠ دقيقة': 30,
    '٤٥ دقيقة': 45,
    'ساعة': 60,
    'ساعة ونصف': 90,
  };

  String _timer = 'بدون';
  Timer? _sleep;
  final _audio = AudioController.i;

  @override
  void initState() {
    super.initState();
    _audio.addListener(_onAudio);
  }

  @override
  void dispose() {
    _sleep?.cancel();
    _audio.removeListener(_onAudio);
    super.dispose();
  }

  void _onAudio() {
    if (mounted) setState(() {});
  }

  bool get _playing =>
      _audio.active && (_audio.player.playing || _audio.player.processingState.name == 'ready');

  Future<void> _toggle() async {
    if (_playing) {
      await _audio.stop();
      return;
    }
    final src = kRadioSources.first;
    await _audio.playOne(AudioItem(
      id: 'radio:${src.url}',
      title: 'إذاعة القرآن الكريم من القاهرة',
      subtitle: 'من الهيئة الوطنية للإعلام',
      url: src.url,
      live: true,
    ));
  }

  void _setTimer(String label) {
    _sleep?.cancel();
    setState(() => _timer = label);
    final mins = _timers[label] ?? 0;
    if (mins > 0) {
      _sleep = Timer(Duration(minutes: mins), () {
        _audio.stop();
        if (mounted) setState(() => _timer = 'بدون');
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = MaabTheme.paletteOf(context);
    return Scaffold(
      backgroundColor: p.bg,
      body: Stack(
        children: [
          const SitePageBackdrop(),
          SafeArea(
            bottom: false,
            child: ListView(
              padding: EdgeInsets.only(
                bottom: MediaQuery.of(context).padding.bottom +
                    MaabSize.navBar +
                    24,
              ),
              children: [
                const SiteHeader(),
                Padding(
                  padding: const EdgeInsets.fromLTRB(18, 18, 18, 0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      const SiteCrumbs(current: 'إذاعة القرآن الكريم من القاهرة'),
                      const SiteSecTitle('إذاعة القرآن الكريم من القاهرة'),
                      Container(
                        padding: const EdgeInsets.all(18),
                        decoration: BoxDecoration(
                          color: p.surface,
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(color: p.border),
                        ),
                        child: Column(
                          children: [
                            Text(
                              'بث مباشر',
                              style: TextStyle(
                                fontFamily: MaabFonts.heading,
                                fontSize: 13,
                                fontWeight: FontWeight.w700,
                                color: p.goldInk,
                              ),
                            ),
                            const SizedBox(height: 6),
                            Text(
                              'إذاعة القرآن الكريم من القاهرة',
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                fontFamily: MaabFonts.scripture,
                                fontSize: 24,
                                height: 1.7,
                                fontWeight: FontWeight.w700,
                                color: p.text,
                              ),
                            ),
                            Text(
                              'من الهيئة الوطنية للإعلام',
                              style: TextStyle(
                                fontFamily: MaabFonts.ui,
                                fontSize: 13.5,
                                color: p.muted,
                              ),
                            ),
                            const SizedBox(height: 16),
                            GestureDetector(
                              onTap: _toggle,
                              child: Container(
                                width: 96,
                                height: 96,
                                alignment: Alignment.center,
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  color: p.isDark
                                      ? const Color(0xFFC5A66A)
                                      : const Color(0xFF172B46),
                                  border: Border.all(
                                    color: const Color(0xFFC5A66A),
                                    width: 2,
                                  ),
                                ),
                                child: Icon(
                                  _playing
                                      ? Icons.stop_rounded
                                      : Icons.play_arrow_rounded,
                                  size: 48,
                                  color: p.isDark
                                      ? const Color(0xFF0E1A2B)
                                      : Colors.white,
                                ),
                              ),
                            ),
                            const SizedBox(height: 8),
                            Text(
                              _playing ? 'شغّال — اضغط للإيقاف' : 'اضغط للاستماع',
                              style: TextStyle(
                                fontFamily: MaabFonts.ui,
                                fontSize: 13,
                                color: p.muted,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 16),
                      Text(
                        'مؤقّت النوم',
                        style: TextStyle(
                          fontFamily: MaabFonts.heading,
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                          color: p.text,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Wrap(
                        spacing: 6,
                        runSpacing: 6,
                        children: [
                          for (final k in _timers.keys) _chip(p, k),
                        ],
                      ),
                      const SizedBox(height: 16),
                      _link(p, 'مشاركة الصفحة', () => openUrl(context,
                          'https://youssefjooaz09-byte.github.io/amal-liakhirtak/radio.html')),
                      _link(p, 'الموقع الرسمي للإذاعة',
                          () => openUrl(context, kRadioSources.first.url)),
                      _link(p, 'صفحة الإذاعة في ماسبيرو',
                          () => openUrl(context, 'https://www.maspero.eg/')),
                      const SizedBox(height: 12),
                      const SiteNoticeCard(
                        'البث يُشغَّل مباشرة من خادم الإذاعة الرسمية (الهيئة الوطنية '
                        'للإعلام، ماسبيرو). لا يُنسخ الصوت ولا يُعاد استضافته في هذا الموقع.',
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _chip(MaabPalette p, String label) {
    final active = _timer == label;
    return GestureDetector(
      onTap: () => _setTimer(label),
      child: Container(
        constraints: const BoxConstraints(minHeight: 44),
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 2),
        decoration: BoxDecoration(
          color: active
              ? (p.isDark ? const Color(0xFFC5A66A) : const Color(0xFF172B46))
              : p.surface,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
              color: active ? const Color(0xFFC5A66A) : p.border),
        ),
        child: Align(
          widthFactor: 1,
          heightFactor: 1,
          child: Text(
            label,
            style: TextStyle(
              fontFamily: MaabFonts.heading,
              fontSize: 13.12,
              fontWeight: FontWeight.w700,
              color: active
                  ? (p.isDark ? const Color(0xFF0E1A2B) : Colors.white)
                  : (p.isDark ? p.text : const Color(0xFF172B46)),
            ),
          ),
        ),
      ),
    );
  }

  Widget _link(MaabPalette p, String label, VoidCallback onTap) => Padding(
        padding: const EdgeInsets.only(bottom: 8),
        child: GestureDetector(
          onTap: onTap,
          child: Container(
            constraints: const BoxConstraints(minHeight: 44),
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            decoration: BoxDecoration(
              color: p.surface,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: p.border),
            ),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    label,
                    style: TextStyle(
                      fontFamily: MaabFonts.ui,
                      fontSize: 14.4,
                      color: p.text,
                    ),
                  ),
                ),
                Icon(Icons.chevron_left_rounded, size: 18, color: p.muted),
              ],
            ),
          ),
        ),
      );
}
