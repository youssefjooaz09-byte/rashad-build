import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../theme/maab_theme.dart';

/// هيدر الرئيسية — نسخة من `header.top` في الموقع (css/style.css).
///
/// الصف الأول: زرّ القائمة ☰ + شعار «مآب» (نفس صورة الموقع). الصف التاني:
/// مربّع البحث بنصّه الحرفي + زرّ الوضع الليلي. زرّ EN متعمّد إنه ما ينقلش
/// (قرار المالك: عيوب الموقع ما تتنقلش).
class SiteHeader extends StatelessWidget {
  const SiteHeader({super.key});

  @override
  Widget build(BuildContext context) {
    final p = MaabTheme.paletteOf(context);
    return Container(
      decoration: BoxDecoration(
        color: p.surface,
        border: Border(bottom: BorderSide(color: p.border)),
      ),
      padding: const EdgeInsets.fromLTRB(18, 10, 18, 10),
      child: Column(
        children: [
          Row(
            children: [
              // الشعار النصّي «مآب» بدل صورة site_logo.png لأن الصورة كانت
              // محتوية الاسم القديم مرسومًا جوّاها (مش قابل للبحث في الكود).
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.nightlight_round, size: 18, color: p.gold),
                  const SizedBox(width: 7),
                  Text(
                    'مآب',
                    style: TextStyle(
                      fontFamily: MaabFonts.heading,
                      fontSize: 26,
                      height: 1,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 0,
                      color: p.isDark ? p.goldInk : p.text,
                    ),
                  ),
                ],
              ),
              const Spacer(),
              _RoundButton(
                onTap: () => Scaffold.maybeOf(context)?.openDrawer(),
                child: Icon(Icons.menu, size: 20, color: p.text),
              ),
            ],
          ),
          const SizedBox(height: 20),
          Row(
            children: [
              Expanded(
                child: Container(
                  height: 46,
                  padding: const EdgeInsets.symmetric(horizontal: 14),
                  decoration: BoxDecoration(
                    color: p.surface,
                    borderRadius: BorderRadius.circular(999),
                    border: Border.all(color: p.border),
                  ),
                  child: Row(
                    children: [
                      Icon(Icons.search, size: 19, color: p.gold),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          'ابحث عن قسم أو سورة أو آية…',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontFamily: MaabFonts.ui,
                            fontSize: 14,
                            color: p.muted,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(width: 8),
              _RoundButton(
                onTap: () {},
                child: Icon(Icons.dark_mode_outlined, size: 18, color: p.text),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _RoundButton extends StatelessWidget {
  const _RoundButton({required this.child, this.onTap});

  final Widget child;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final p = MaabTheme.paletteOf(context);
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(10),
        child: Container(
          width: 40,
          height: 40,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: p.border),
          ),
          child: child,
        ),
      ),
    );
  }
}

/// الهيرو — نسخة من `section.rhero` في الموقع (css/redesign.css).
///
/// القيم من الـCSS نفسه: خلفية متدرّجة، نقش النجمة الذهبي، هالة ذهبية، هلال
/// الموقع كصورة (اتحوّل من SVG الموقع نفسه)، ثم الشرائح والنصّ والأزرار.
/// على الموبايل (max-width:860px) الأعمدة بتبقى عمود واحد بترتيب: الهلال ثم
/// النصّ، والحشو 34/18/70.
class SiteHero extends StatelessWidget {
  const SiteHero({super.key});

  @override
  Widget build(BuildContext context) {
    final p = MaabTheme.paletteOf(context);
    final dark = p.isDark;
    final w = MediaQuery.sizeOf(context).width;

    return Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: dark
              ? const [Color(0xFF263D58), Color(0xFF101C2C)]
              : const [Color(0xFFF8F3E9), Color(0xFFF5F7FA), Color(0xFFEFE8DA)],
          stops: dark ? null : const [0, 0.6, 1],
        ),
      ),
      child: Stack(
        children: [
          // .halo — هالة ذهبية على يمين/شمال الحاوية (radial closest-side)
          Positioned(
            top: 0,
            bottom: 0,
            left: -w * 0.06,
            width: w * 0.56,
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: RadialGradient(
                  colors: [
                    (dark ? const Color(0xFFBFC8D3) : const Color(0xFFF7E2B0))
                        .withValues(alpha: dark ? 0.25 : 0.95),
                    (dark ? const Color(0xFFBFC8D3) : const Color(0xFFF7E2B0))
                        .withValues(alpha: 0),
                  ],
                ),
              ),
            ),
          ),
          // .orn — نقش النجمة الذهبي الخفيف
          Positioned.fill(
            child: IgnorePointer(
              child: CustomPaint(painter: _OrnPainter(p.gold, dark: dark)),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(18, 28, 18, 40),
            child: Column(
              children: [
                // .vis — هلال الموقع نفسه

                // .pill
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 7,
                  ),
                  decoration: BoxDecoration(
                    color: dark
                        ? Colors.white.withValues(alpha: 0.08)
                        : Colors.white,
                    borderRadius: BorderRadius.circular(999),
                    boxShadow: const [
                      BoxShadow(
                        color: Color(0x122B4317),
                        blurRadius: 14,
                        offset: Offset(0, 4),
                      ),
                    ],
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(
                        width: 7,
                        height: 7,
                        decoration: const BoxDecoration(
                          color: Color(0xFFBFC8D3),
                          shape: BoxShape.circle,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Flexible(
                        child: Text(
                        "MA'AB · منصة إسلامية مجانية",
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontFamily: MaabFonts.ui,
                          fontSize: 11.2,
                          fontWeight: FontWeight.w600,
                          letterSpacing: 11.2 * 0.10,
                          color: dark
                              ? const Color(0xFFDCE3EB)
                              : const Color(0xFF243B59),
                        ),
                      ),
                      ),
                    ],
                  ),
                ),
                // .ar
                Padding(
                  padding: const EdgeInsets.only(top: 10),
                  child: Text(
                    'مآب',
                    style: const TextStyle(
                      fontFamily: 'Amiri',
                      fontSize: 67.2,
                      height: 1.1,
                      fontWeight: FontWeight.w400,
                    ).copyWith(
                      color: dark
                          ? const Color(0xFFF5F7FA)
                          : const Color(0xFF263D58),
                    ),
                  ),
                ),
                // .ar2 — تدرّج ذهبي على النصّ + skewX(-6deg)
                Transform(
                  alignment: Alignment.center,
                  transform: Matrix4.skewX(-6 * math.pi / 180),
                  child: ShaderMask(
                    blendMode: BlendMode.srcIn,
                    shaderCallback: (r) => const LinearGradient(
                      begin: Alignment.centerRight,
                      end: Alignment.centerLeft,
                      colors: [
                        Color(0xFFD9B96F),
                        Color(0xFFBFC8D3),
                        Color(0xFF8E6C2C),
                      ],
                      stops: [0, 0.45, 1],
                    ).createShader(r),
                    child: const Text(
                      'نورٌ يهدي القلوب',
                      style: TextStyle(
                        fontFamily: 'Amiri',
                        fontSize: 41.6,
                        height: 1.3,
                        fontStyle: FontStyle.italic,
                        color: Colors.white,
                      ),
                    ),
                  ),
                ),
                // .sub
                ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 330),
                  child: Padding(
                    padding: const EdgeInsets.only(top: 10, bottom: 18),
                    child: Text(
                      'القرآن الكريم والتفسير والأحاديث والأذكار والتلاوات في مكان واحد، بمصادر موثقة.',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontFamily: MaabFonts.ui,
                        fontSize: 17.6,
                        height: 1.8,
                        color: dark
                            ? const Color(0xFF8296A9)
                            : const Color(0xFF6A7480),
                      ),
                    ),
                  ),
                ),
                // .acts
                Wrap(
                  alignment: WrapAlignment.center,
                  spacing: 12,
                  runSpacing: 10,
                  children: [
                    _HeroButton(
                      label: 'ابدأ القراءة',
                      primary: true,
                      onTap: () {},
                    ),
                    _HeroButton(
                      label: 'استكشف الأقسام',
                      primary: false,
                      onTap: () {},
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                _HeroButton(
                  label: 'نزّل التطبيق',
                  primary: false,
                  onTap: () => launchUrl(
                    Uri.parse('https://youssefjooaz09-byte.github.io/basair/'),
                    mode: LaunchMode.externalApplication,
                  ),
                ),
                const SizedBox(height: 18),
                // .scr — مؤشّر التمرير زي الموقع
                Column(
                  children: [
                    Text(
                      'SCROLL',
                      style: TextStyle(
                        fontFamily: MaabFonts.ui,
                        fontSize: 9.92,
                        letterSpacing: 9.92 * 0.35,
                        color: const Color(0xFF8B919A),
                      ),
                    ),
                    const SizedBox(height: 6),
                    Container(
                      width: 1,
                      height: 30,
                      decoration: const BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          colors: [Color(0xFFBFC8D3), Color(0x00C5A66A)],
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
    );
  }
}

class _HeroButton extends StatelessWidget {
  const _HeroButton({
    required this.label,
    required this.primary,
    this.onTap,
  });

  final String label;
  final bool primary;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final p = MaabTheme.paletteOf(context);
    final dark = p.isDark;
    final bg = primary
        ? (dark ? const Color(0xFFBFC8D3) : const Color(0xFF263D58))
        : Colors.transparent;
    final fg = primary
        ? (dark ? const Color(0xFF101C2C) : Colors.white)
        : (dark ? const Color(0xFFDCE3EB) : const Color(0xFF263D58));

    return Material(
      color: bg,
      borderRadius: BorderRadius.circular(14),
      elevation: 0,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: Container(
          constraints: const BoxConstraints(minHeight: 48),
          padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 14),
          alignment: Alignment.center,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            border: primary
                ? null
                : Border.all(color: const Color(0xFFBFC8D3).withValues(alpha: 0.7)),
          ),
          child: Text(
            label,
            style: TextStyle(
              fontFamily: MaabFonts.ui,
              fontSize: 15.7,
              fontWeight: FontWeight.w600,
              color: fg,
            ),
          ),
        ),
      ),
    );
  }
}

/// نقش النجمة الثمانية — نفس مسار الـSVG اللي في `.rhero .orn`
/// (`M70 8l15 36 …` بمقاس 140×140) مع تدرّج شفافية يخفّ على الشمال.
class _OrnPainter extends CustomPainter {
  _OrnPainter(this.gold, {required this.dark});

  final Color gold;
  final bool dark;

  static final Path _star = _buildStar();

  static Path _buildStar() {
    const pts = <List<double>>[
      [70, 8], [85, 44], [121, 29], [106, 65], [142, 80], [106, 95],
      [121, 131], [85, 116], [70, 152], [55, 116], [19, 131], [34, 95],
      [-2, 80], [34, 65], [19, 29], [55, 44],
    ];
    final path = Path()..moveTo(pts.first[0], pts.first[1]);
    for (final pt in pts.skip(1)) {
      path.lineTo(pt[0], pt[1]);
    }
    return path..close();
  }

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1
      ..color = gold.withValues(alpha: dark ? 0.09 : 0.06);
    const tile = 140.0;
    for (var y = -60.0; y < size.height + 60; y += tile) {
      for (var x = -60.0; x < size.width + 60; x += tile) {
        canvas.save();
        canvas.translate(x, y);
        canvas.drawPath(_star, paint);
        canvas.restore();
      }
    }
  }

  @override
  bool shouldRepaint(covariant _OrnPainter old) =>
      old.gold != gold || old.dark != dark;
}
