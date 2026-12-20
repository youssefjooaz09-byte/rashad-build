import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../theme/maab_theme.dart';

/// ألوان الموقع اللي مش في لوحة التطبيق.
/// --gold2 في الموقع بيتغيّر بين الوضعين: #9A7B3F في الفاتح، #DDC99D في الغامق.
Color siteGold2(MaabPalette p) =>
    p.isDark ? const Color(0xFFDCE3EB) : const Color(0xFF263D58);

/// خلفية .cs-item: rgba(255,255,255,.04) فوق الكارت في الغامق، وأبيض في الفاتح.
Color siteItemBg(MaabPalette p) => p.isDark
    ? Color.alphaBlend(Colors.white.withValues(alpha: 0.04), p.surface)
    : p.surface;

/// نفس نمط النجمة الثمانية الباهت اللي في خلفية صفحات الموقع.
class SiteStarPatternPainter extends CustomPainter {
  SiteStarPatternPainter(this.gold);

  final Color gold;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = gold.withValues(alpha: 0.07)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1;
    const step = 74.0;
    const r = 15.0;
    for (var y = -step; y < size.height + step; y += step) {
      for (var x = -step; x < size.width + step; x += step) {
        final cx = x + ((y ~/ step) % 2 == 0 ? 0 : step / 2);
        _star(canvas, paint, Offset(cx, y), r);
      }
    }
  }

  void _star(Canvas canvas, Paint paint, Offset c, double r) {
    final path = Path();
    for (var i = 0; i < 16; i++) {
      final a = (math.pi / 8) * i;
      final rr = i.isEven ? r : r * 0.46;
      final pt = Offset(c.dx + rr * math.cos(a), c.dy + rr * math.sin(a));
      if (i == 0) {
        path.moveTo(pt.dx, pt.dy);
      } else {
        path.lineTo(pt.dx, pt.dy);
      }
    }
    path.close();
    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(covariant SiteStarPatternPainter old) => old.gold != gold;
}

/// خلفية الصفحة: بتتحط جوه Stack كأول طفل.
class SitePageBackdrop extends StatelessWidget {
  const SitePageBackdrop({super.key});

  @override
  Widget build(BuildContext context) {
    final p = MaabTheme.paletteOf(context);
    return Positioned.fill(
      child: IgnorePointer(
        child: CustomPaint(painter: SiteStarPatternPainter(p.gold)),
      ),
    );
  }
}

/// .crumbs — «الرئيسية › اسم الصفحة»، 14.08px، خط 26.75.
class SiteCrumbs extends StatelessWidget {
  const SiteCrumbs({super.key, required this.current});

  final String current;

  @override
  Widget build(BuildContext context) {
    final p = MaabTheme.paletteOf(context);
    return Padding(
      padding: const EdgeInsets.only(top: 6),
      child: Text.rich(
        TextSpan(
          children: [
            TextSpan(text: 'الرئيسية', style: TextStyle(color: p.goldInk)),
            TextSpan(text: ' › $current', style: TextStyle(color: p.muted)),
          ],
        ),
        style: TextStyle(
          fontFamily: MaabFonts.ui,
          fontSize: 14.08,
          height: 26.752 / 14.08,
          color: p.muted,
        ),
      ),
    );
  }
}

/// h2.sec — عنوان الصفحة بخط Amiri 24px/45.6 مع خط باهت بيكمّل السطر.
class SiteSecTitle extends StatelessWidget {
  const SiteSecTitle(this.text, {super.key});

  final String text;

  @override
  Widget build(BuildContext context) {
    final p = MaabTheme.paletteOf(context);
    return Padding(
      padding: const EdgeInsets.only(top: 32, bottom: 12),
      child: Row(
        children: [
          Flexible(
            child: Text(
              text,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontFamily: MaabFonts.scripture,
                fontSize: 24,
                height: 45.6 / 24,
                fontWeight: FontWeight.w600,
                color: p.goldInk,
              ),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Container(
              height: 1,
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: AlignmentDirectional.centerStart,
                  end: AlignmentDirectional.centerEnd,
                  colors: [p.border, p.border.withValues(alpha: 0)],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// حقل بحث الموقع. في «جميع الأقسام» هو .as-search (نصف قطر ١٤، حشو ١٢/١٤،
/// خط ١٦)، وفي «القرّاء» هو .field (نصف قطر ١٠، حشو ٧/١٤، خط ١٣.٣).
class SiteSearchField extends StatelessWidget {
  const SiteSearchField({
    super.key,
    required this.hint,
    this.onChanged,
    this.controller,
    this.radius = 14,
    this.verticalPadding = 12,
    this.fontSize = 16,
    this.lineHeight = 1.9,
  });

  final String hint;
  final ValueChanged<String>? onChanged;
  final TextEditingController? controller;
  final double radius;
  final double verticalPadding;
  final double fontSize;
  final double lineHeight;

  @override
  Widget build(BuildContext context) {
    final p = MaabTheme.paletteOf(context);
    return Container(
      decoration: BoxDecoration(
        color: p.surface,
        borderRadius: BorderRadius.circular(radius),
        border: Border.all(color: p.border),
      ),
      padding: EdgeInsets.symmetric(horizontal: 14, vertical: verticalPadding),
      child: TextField(
        controller: controller,
        onChanged: onChanged,
        cursorColor: p.goldInk,
        style: TextStyle(
          fontFamily: MaabFonts.ui,
          fontSize: fontSize,
          height: lineHeight,
          color: p.text,
        ),
        decoration: InputDecoration(
          isDense: true,
          isCollapsed: true,
          filled: false,
          fillColor: Colors.transparent,
          border: InputBorder.none,
          enabledBorder: InputBorder.none,
          focusedBorder: InputBorder.none,
          contentPadding: EdgeInsets.zero,
          hintText: hint,
          hintStyle: TextStyle(
            fontFamily: MaabFonts.ui,
            fontSize: fontSize,
            height: lineHeight,
            color: p.muted,
          ),
        ),
      ),
    );
  }
}

/// .as-grp h3 — عنوان المجموعة في «جميع الأقسام»: Alexandria 16 ذهبي.
class SiteGroupTitle extends StatelessWidget {
  const SiteGroupTitle(this.text, {super.key});

  final String text;

  @override
  Widget build(BuildContext context) {
    final p = MaabTheme.paletteOf(context);
    return Padding(
      padding: const EdgeInsets.only(top: 14, bottom: 8),
      child: Text(
        text,
        style: TextStyle(
          fontFamily: MaabFonts.heading,
          fontSize: 16,
          height: 30.4 / 16,
          fontWeight: FontWeight.w700,
          color: siteGold2(p),
        ),
      ),
    );
  }
}

/// .cs-item + .as-star — بلاطة القسم: أيقونة ٢٢، نص ١٤.٤، ارتفاع ٤٤،
/// ونجمة المفضلة ٤٠×٤٠ على طرف السطر.
class SiteCsItem extends StatelessWidget {
  const SiteCsItem({
    super.key,
    required this.label,
    required this.icon,
    this.onTap,
    this.fav = false,
    this.onFav,
  });

  final String label;
  final String icon;
  final VoidCallback? onTap;
  final bool fav;
  final VoidCallback? onFav;

  @override
  Widget build(BuildContext context) {
    final p = MaabTheme.paletteOf(context);
    return Stack(
      children: [
        Container(
          decoration: BoxDecoration(
            color: siteItemBg(p),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: p.border),
          ),
          child: Material(
            color: Colors.transparent,
            borderRadius: BorderRadius.circular(12),
            child: InkWell(
              onTap: onTap,
              borderRadius: BorderRadius.circular(12),
              child: Container(
                constraints: const BoxConstraints(minHeight: 44),
                padding: EdgeInsetsDirectional.fromSTEB(
                  10,
                  10,
                  onFav == null ? 10 : 44,
                  10,
                ),
                child: Row(
                  children: [
                    Image.asset(
                      icon,
                      width: 22,
                      height: 22,
                      color: siteGold2(p),
                      colorBlendMode: BlendMode.srcIn,
                      filterQuality: FilterQuality.high,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        label,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontFamily: MaabFonts.ui,
                          fontSize: 14.4,
                          height: 27.36 / 14.4,
                          color: p.text,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
        if (onFav != null)
          PositionedDirectional(
            end: 4,
            top: 0,
            bottom: 0,
            child: SizedBox(
              width: 40,
              child: Center(
                child: InkResponse(
                  onTap: onFav,
                  radius: 20,
                  child: Icon(
                    fav ? Icons.star_rounded : Icons.star_border_rounded,
                    size: 21,
                    color: fav ? siteGold2(p) : p.muted,
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }
}

/// .notice — كارت المقدمة: خلفية الكارت، إطار ١px، نصف قطر ١٦، حشو ١٠/١٤،
/// نص 14.72px بسطر 27.97.
class SiteNoticeCard extends StatelessWidget {
  const SiteNoticeCard(this.text, {super.key});

  final String text;

  @override
  Widget build(BuildContext context) {
    final p = MaabTheme.paletteOf(context);
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: p.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: p.border),
      ),
      child: Text(
        text,
        style: TextStyle(
          fontFamily: MaabFonts.ui,
          fontSize: 14.72,
          height: 27.968 / 14.72,
          color: p.text,
        ),
      ),
    );
  }
}
