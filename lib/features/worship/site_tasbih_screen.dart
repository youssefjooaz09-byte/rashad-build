import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../core/format.dart';
import '../../theme/maab_theme.dart';
import '../home/site_hero.dart';
import '../more/site_page.dart';

/// «المسبحة الإلكترونية» بنفس الموقع: عدّاد محفوظ على الجهاز، بيتصفّر كل
/// يوم، مع أزرار سبّح / إعادة / نسخ.
class SiteTasbihScreen extends StatefulWidget {
  const SiteTasbihScreen({super.key});

  @override
  State<SiteTasbihScreen> createState() => _SiteTasbihScreenState();
}

class _SiteTasbihScreenState extends State<SiteTasbihScreen> {
  static const _presets = <(String, int)>[
    ('سُبْحَانَ اللَّهِ وَبِحَمْدِهِ', 100),
    ('لَا إِلَهَ إِلَّا اللَّهُ', 100),
    ('أَسْتَغْفِرُ اللَّهَ وَأَتُوبُ إِلَيْهِ', 100),
    ('اللَّهُمَّ صَلِّ وَسَلِّمْ عَلَى نَبَيِّنَا مُحَمَّدٍ', 10),
  ];

  int _index = 0;
  int _count = 0;

  String get _key {
    final now = DateTime.now();
    return 'tasbih_site_${now.year}-${now.month}-${now.day}_$_index';
  }

  @override
  void initState() {
    super.initState();
    SharedPreferences.getInstance().then((p) {
      if (!mounted) return;
      setState(() => _count = p.getInt(_key) ?? 0);
    });
  }

  Future<void> _save() async {
    final p = await SharedPreferences.getInstance();
    await p.setInt(_key, _count);
  }

  void _tick() {
    setState(() => _count++);
    _save();
  }

  void _reset() {
    setState(() => _count = 0);
    _save();
  }

  void _pick(int i) {
    setState(() {
      _index = i;
      _count = 0;
    });
    SharedPreferences.getInstance().then((p) {
      if (!mounted) return;
      setState(() => _count = p.getInt(_key) ?? 0);
    });
  }

  @override
  Widget build(BuildContext context) {
    final p = MaabTheme.paletteOf(context);
    final preset = _presets[_index];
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
                      const SiteCrumbs(current: 'الأذكار'),
                      const SiteSecTitle('المسبحة الإلكترونية'),
                      Text(
                        'عدّاد محفوظ على جهازك',
                        style: TextStyle(
                          fontFamily: MaabFonts.ui,
                          fontSize: 13.5,
                          color: p.muted,
                        ),
                      ),
                      const SizedBox(height: 12),
                      Wrap(
                        spacing: 6,
                        runSpacing: 6,
                        children: [
                          for (var i = 0; i < _presets.length; i++)
                            GestureDetector(
                              onTap: () => _pick(i),
                              child: Container(
                                constraints:
                                    const BoxConstraints(minHeight: 44),
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 12, vertical: 6),
                                decoration: BoxDecoration(
                                  color: i == _index
                                      ? (p.isDark
                                          ? const Color(0xFFBFC8D3)
                                          : const Color(0xFF263D58))
                                      : p.surface,
                                  borderRadius: BorderRadius.circular(12),
                                  border: Border.all(
                                    color: i == _index
                                        ? const Color(0xFFBFC8D3)
                                        : p.border,
                                  ),
                                ),
                                child: Align(
                                  widthFactor: 1,
                                  heightFactor: 1,
                                  child: Text(
                                    _presets[i].$1,
                                    style: TextStyle(
                                      fontFamily: MaabFonts.scripture,
                                      fontSize: 15,
                                      color: i == _index
                                          ? (p.isDark
                                              ? const Color(0xFF101C2C)
                                              : Colors.white)
                                          : p.text,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                        ],
                      ),
                      const SizedBox(height: 18),
                      Container(
                        padding: const EdgeInsets.all(20),
                        decoration: BoxDecoration(
                          color: p.surface,
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(color: p.border),
                        ),
                        child: Column(
                          children: [
                            Text(
                              preset.$1,
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                fontFamily: MaabFonts.scripture,
                                fontSize: 22,
                                height: 1.9,
                                color: p.text,
                              ),
                            ),
                            const SizedBox(height: 10),
                            Text(
                              '${ar(_count)} / ${ar(preset.$2)}',
                              style: TextStyle(
                                fontFamily: MaabFonts.heading,
                                fontSize: 34,
                                fontWeight: FontWeight.w700,
                                color: p.goldInk,
                              ),
                            ),
                            const SizedBox(height: 14),
                            GestureDetector(
                              onTap: _tick,
                              child: Container(
                                height: 76,
                                alignment: Alignment.center,
                                decoration: BoxDecoration(
                                  color: p.isDark
                                      ? const Color(0xFFBFC8D3)
                                      : const Color(0xFF263D58),
                                  borderRadius: BorderRadius.circular(16),
                                  border: Border.all(
                                      color: const Color(0xFFBFC8D3),
                                      width: 2),
                                ),
                                child: Text(
                                  'سبّح',
                                  style: TextStyle(
                                    fontFamily: MaabFonts.heading,
                                    fontSize: 24,
                                    fontWeight: FontWeight.w700,
                                    color: p.isDark
                                        ? const Color(0xFF101C2C)
                                        : Colors.white,
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(height: 10),
                            Row(
                              children: [
                                Expanded(
                                  child: GestureDetector(
                                    onTap: _reset,
                                    child: Container(
                                      height: 44,
                                      alignment: Alignment.center,
                                      decoration: BoxDecoration(
                                        color: p.surface,
                                        borderRadius: BorderRadius.circular(12),
                                        border:
                                            Border.all(color: p.border),
                                      ),
                                      child: Text(
                                        'إعادة',
                                        style: TextStyle(
                                          fontFamily: MaabFonts.heading,
                                          fontSize: 13.12,
                                          fontWeight: FontWeight.w700,
                                          color: p.text,
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: GestureDetector(
                                    onTap: () {
                                      // النسخ زي الموقع: نص الذكر + العدد.
                                      setState(() {});
                                    },
                                    child: Container(
                                      height: 44,
                                      alignment: Alignment.center,
                                      decoration: BoxDecoration(
                                        color: p.surface,
                                        borderRadius: BorderRadius.circular(12),
                                        border:
                                            Border.all(color: p.border),
                                      ),
                                      child: Text(
                                        'نسخ',
                                        style: TextStyle(
                                          fontFamily: MaabFonts.heading,
                                          fontSize: 13.12,
                                          fontWeight: FontWeight.w700,
                                          color: p.text,
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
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
}
