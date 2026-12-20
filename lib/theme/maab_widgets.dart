import 'dart:async';

import 'package:flutter/material.dart';

import '../core/format.dart';
import 'package:url_launcher/url_launcher.dart';

import '../core/updater.dart';
import 'maab_theme.dart';

/// مكوّنات نظام التصميم المشتركة. كل لون بيرجع للوحة الوضع الحالي
/// ([MaabPalette])، فمفيش لون متثبّت على وضع واحد هنا.
///
/// المرجع: القسم ٤ و٥ من مرجع التصميم (الشبكة والمكوّنات).

/// مربّع أيقونة 36 بزاوية 12: خلفية ذهبية باهتة في الفاتح، وذهبي شفّاف على الأخضر الغامق.
class MaabIconBox extends StatelessWidget {
  const MaabIconBox({
    super.key,
    required this.icon,
    this.size = 36,
    this.onGreen = false,
    this.iconSize,
  });

  final IconData icon;
  final double size;
  final bool onGreen;
  final double? iconSize;

  @override
  Widget build(BuildContext context) {
    final p = MaabTheme.paletteOf(context);
    final box = onGreen
        ? Colors.white.withValues(alpha: 0.10)
        : (p.isDark
              ? Colors.white.withValues(alpha: 0.10)
              : MaabColors.gold200);
    final ink = onGreen || p.isDark ? MaabColors.gold400 : MaabColors.gold700;
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: box,
        borderRadius: BorderRadius.circular(size * 0.33),
      ),
      child: Icon(icon, size: iconSize ?? size * 0.52, color: ink),
    );
  }
}

/// بطاقة النظام: سطح + حدّ 1px + زاوية 22. `hero: true` بتبقى البطاقة الخضراء الغامقة
/// البارزة (واحدة كحد أقصى في الشاشة حسب قاعدة التصميم).
class MaabCard extends StatelessWidget {
  const MaabCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(MaabSpace.md),
    this.hero = false,
    this.onTap,
    this.margin = EdgeInsets.zero,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final bool hero;
  final VoidCallback? onTap;
  final EdgeInsetsGeometry margin;

  @override
  Widget build(BuildContext context) {
    final p = MaabTheme.paletteOf(context);
    final shape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(MaabRadius.card),
      side: BorderSide(color: hero ? Colors.transparent : p.border),
    );
    final body = Padding(padding: padding, child: child);
    return Padding(
      padding: margin,
      child: Material(
        color: hero ? Colors.transparent : p.surface,
        shape: shape,
        clipBehavior: Clip.antiAlias,
        child: Ink(
          decoration: hero
              ? BoxDecoration(
                  gradient: MaabGradients.cardGreen)
              : null,
          child: onTap == null ? body : InkWell(onTap: onTap, child: body),
        ),
      ),
    );
  }
}

/// عنوان قسم: شرطة ذهبية 4×18 + عنوان 19/600.
class MaabSectionHeader extends StatelessWidget {
  const MaabSectionHeader({
    super.key,
    required this.title,
    this.trailing,
    this.onSeeAll,
    this.seeAllLabel = 'عرض الكل',
    this.padding = const EdgeInsets.fromLTRB(4, 14, 4, 6),
  });

  final String title;
  final Widget? trailing;

  /// «عرض الكل» الذهبي على شمال العنوان.
  final VoidCallback? onSeeAll;
  final String seeAllLabel;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    final p = MaabTheme.paletteOf(context);
    return Padding(
      padding: padding,
      child: Row(
        children: [
          Container(
            width: 18,
            height: 3,
            decoration: BoxDecoration(
              color: p.gold,
              borderRadius: BorderRadius.circular(2),
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              title,
              style: Theme.of(context).textTheme.titleLarge?.copyWith(
                    fontSize: 17,
                    fontWeight: FontWeight.w600,
                    color: p.text,
                  ),
            ),
          ),
          if (onSeeAll != null)
            InkWell(
              borderRadius: BorderRadius.circular(8),
              onTap: onSeeAll,
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
                child: Text(
                  seeAllLabel,
                  style: TextStyle(
                    fontFamily: MaabFonts.ui,
                    fontSize: 12.5,
                    fontWeight: FontWeight.w600,
                    color: p.goldInk,
                  ),
                ),
              ),
            ),
          if (trailing != null) trailing!,
        ],
      ),
    );
  }
}

/// النجمة الثمانية: مربّعان متقاطعان — زخرفة أو قرص رقم.
class MaabStar extends StatelessWidget {
  const MaabStar({
    super.key,
    required this.size,
    this.color,
    this.child,
    this.strokeOnly = false,
  });

  final double size;
  final Color? color;
  final Widget? child;
  final bool strokeOnly;

  /// نسبة المربّع الداخلي الآمن من عرض الخانة. النجمة مربّعان متساويان
  /// (واحد بزاوية ٤٥°) مرسومان داخل الخانة، فالمربّع الداخلي الأكبر اللي
  /// رجاله جوّه النجمة = ٠٫٥ العرض، وبناخد ٠٫٤٦ لهامش.
  static const innerRatio = 0.46;

  /// مسار النجمة الثمانية على مقاس الخانة — بيستخدمه الرسّام والاختبار.
  static Path path(Size size) {
    final w = size.width;
    final s = w / 1.4142135624; // ضلع المربّع المرسوم داخل الدائرة
    final a = Rect.fromCenter(
      center: Offset(w / 2, w / 2),
      width: s,
      height: s,
    );
    final square = Path()..addRect(a);
    final diamond = Path()
      ..addPolygon(<Offset>[
        Offset(w / 2, 0),
        Offset(w, w / 2),
        Offset(w / 2, w),
        Offset(0, w / 2),
      ], true);
    return Path.combine(PathOperation.union, square, diamond);
  }

  @override
  Widget build(BuildContext context) {
    final p = MaabTheme.paletteOf(context);
    final c = color ?? (p.isDark ? MaabColors.gold400 : MaabColors.gold700);
    return SizedBox(
      width: size,
      height: size,
      child: CustomPaint(
        painter: _StarPainter(
          color: strokeOnly ? c.withValues(alpha: 0.9) : c,
          fill: !strokeOnly,
        ),
        child: Center(child: child),
      ),
    );
  }
}

class _StarPainter extends CustomPainter {
  const _StarPainter({required this.color, required this.fill});
  final Color color;
  final bool fill;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..style = fill ? PaintingStyle.fill : PaintingStyle.stroke
      ..strokeWidth = 1.1
      ..strokeJoin = StrokeJoin.round;
    canvas.drawPath(MaabStar.path(size), paint);
  }

  @override
  bool shouldRepaint(_StarPainter old) =>
      old.color != color || old.fill != fill;
}

/// غلاف بقوس المحراب: زاوية أعلى 30 وأسفل 6.
class MaabArch extends StatelessWidget {
  const MaabArch({
    super.key,
    required this.child,
    this.color,
    this.padding = const EdgeInsets.all(MaabSpace.sm),
  });

  final Widget child;
  final Color? color;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    final p = MaabTheme.paletteOf(context);
    return Container(
      padding: padding,
      decoration: BoxDecoration(
        color: color ?? p.surfaceAlt,
        borderRadius: const BorderRadius.only(
          topLeft: Radius.circular(30),
          topRight: Radius.circular(30),
          bottomLeft: Radius.circular(6),
          bottomRight: Radius.circular(6),
        ),
        border: Border.all(color: p.border),
      ),
      child: child,
    );
  }
}

/// شريحة تصفية 32: النشِطة خضراء غامقة.
class MaabChip extends StatelessWidget {
  const MaabChip({
    super.key,
    required this.label,
    this.selected = false,
    this.onTap,
    this.gold = false,
  });

  final String label;
  final bool selected;
  final VoidCallback? onTap;
  final bool gold;

  @override
  Widget build(BuildContext context) {
    final p = MaabTheme.paletteOf(context);
    // الشيب الذهبي غير المختار في الوضع الغامق بيقعد على green800 مش على
    // surfaceAlt: الذهبي #F0D57A على #0B7760 كان ٣.٧٩:١ (أقل من ٤.٥)،
    // وعلى #06392B بيبقى ٨.٩١:١. الفرع المختار زي ما هو (onGreen على green700
    // = ٤.٩٢:١).
    final bg = selected
        ? (p.isDark ? MaabColors.green700 : MaabColors.green800)
        : (gold ? (p.isDark ? MaabColors.green800 : p.surfaceAlt) : p.surface);
    final fg = selected ? MaabColors.onGreen : (gold ? p.goldInk : p.text2);
    return Material(
      color: bg,
      shape: StadiumBorder(side: BorderSide(color: p.border)),
      child: InkWell(
        customBorder: const StadiumBorder(),
        onTap: onTap,
        child: Container(
          constraints: const BoxConstraints(minHeight: 40),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          alignment: Alignment.center,
          child: Text(
            label,
            style: Theme.of(context).textTheme.labelSmall
                ?.copyWith(fontSize: 12, color: fg),
          ),
        ),
      ),
    );
  }
}

/// الزر الذهبي: ٤٨ ارتفاع (أكبر من ٤٤ للمس)، زاوية 14، نصّ 14/600.
class MaabGoldButton extends StatelessWidget {
  const MaabGoldButton({
    super.key,
    required this.label,
    this.icon,
    this.onTap,
    this.expand = false,
  });

  final String label;
  final IconData? icon;
  final VoidCallback? onTap;
  final bool expand;

  @override
  Widget build(BuildContext context) {
    final button = Material(
      color: Colors.transparent,
      borderRadius: BorderRadius.circular(MaabRadius.button),
      child: Ink(
        decoration: BoxDecoration(
          gradient: MaabGradients.buttonGold,
          borderRadius: BorderRadius.circular(MaabRadius.button),
          boxShadow: MaabShadow.goldButton,
        ),
        child: InkWell(
          borderRadius: BorderRadius.circular(MaabRadius.button),
          onTap: onTap,
          child: SizedBox(
            height: MaabSize.buttonHeight,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Row(
                mainAxisSize: expand ? MainAxisSize.max : MainAxisSize.min,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  if (icon != null) ...[
                    Icon(icon, size: 17, color: MaabColors.green900),
                    const SizedBox(width: 6),
                  ],
                  Text(
                    label,
                    style: const TextStyle(
                      fontFamily: MaabFonts.ui,
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                      color: MaabColors.green900,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
    return button;
  }
}

/// حقل بحث 46 بزاوية 14، الأيقونة يمين في RTL، وعلامة × بتفضّي النص.
///
/// [onChanged] بيتنادى بعد توقف الكتابة ٣٠٠ مللي (debounce)، فالبحث ما بيشتغلش
/// مع كل حرف. المسح بيتنادى فورًا عشان النتايج ترجع زي ما كانت.
class MaabSearchField extends StatefulWidget {
  const MaabSearchField({
    super.key,
    required this.hint,
    this.controller,
    this.onChanged,
    this.onTap,
    this.readOnly = false,
  });

  final String hint;
  final TextEditingController? controller;
  final ValueChanged<String>? onChanged;
  final VoidCallback? onTap;
  final bool readOnly;

  @override
  State<MaabSearchField> createState() => _MaabSearchFieldState();
}

class _MaabSearchFieldState extends State<MaabSearchField> {
  static const _debounce = Duration(milliseconds: 300);

  TextEditingController? _own;
  Timer? _timer;

  TextEditingController get _controller =>
      widget.controller ?? (_own ??= TextEditingController());

  @override
  void initState() {
    super.initState();
    _controller.addListener(_onTextChanged);
  }

  @override
  void didUpdateWidget(covariant MaabSearchField old) {
    super.didUpdateWidget(old);
    if (old.controller != widget.controller) {
      old.controller?.removeListener(_onTextChanged);
      _controller.addListener(_onTextChanged);
    }
  }

  /// بس عشان علامة المسح تظهر وتختفي مع النص.
  void _onTextChanged() {
    if (mounted) setState(() {});
  }

  void _changed(String v) {
    _timer?.cancel();
    final cb = widget.onChanged;
    if (cb == null) return;
    _timer = Timer(_debounce, () => cb(v));
  }

  void _clear() {
    _timer?.cancel();
    _controller.clear();
    widget.onChanged?.call('');
  }

  @override
  void dispose() {
    _timer?.cancel();
    _controller.removeListener(_onTextChanged);
    _own?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final p = MaabTheme.paletteOf(context);
    final hasText = _controller.text.isNotEmpty;
    return SizedBox(
      height: 46,
      child: TextField(
        controller: _controller,
        onChanged: _changed,
        onTap: widget.onTap,
        readOnly: widget.readOnly,
        style: Theme.of(context).textTheme.bodyMedium?.copyWith(color: p.text),
        decoration: InputDecoration(
          hintText: widget.hint,
          isDense: true,
          contentPadding: const EdgeInsets.symmetric(horizontal: 14),
          prefixIcon: Icon(
            Icons.search_rounded,
            size: 20,
            color: p.isDark ? MaabColors.gold400 : MaabColors.gold700,
          ),
          suffixIcon: hasText && !widget.readOnly
              ? IconButton(
                  tooltip: 'مسح',
                  onPressed: _clear,
                  icon: Icon(
                    Icons.close_rounded,
                    size: 19,
                    color: p.muted,
                  ),
                )
              : null,
          fillColor: p.surfaceAlt,
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(MaabRadius.button),
            borderSide: BorderSide(color: p.border),
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(MaabRadius.button),
            borderSide: BorderSide(color: p.border),
          ),
        ),
      ),
    );
  }
}

class MaabRing extends StatelessWidget {
  const MaabRing({
    super.key,
    required this.value,
    required this.size,
    this.child,
    this.strokeWidth = 6,
  });

  final double value;
  final double size;
  final Widget? child;
  final double strokeWidth;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size,
      height: size,
      child: Stack(
        alignment: Alignment.center,
        children: [
          SizedBox.expand(
            child: CircularProgressIndicator(
              value: value.clamp(0.0, 1.0),
              strokeWidth: strokeWidth,
              strokeCap: StrokeCap.round,
              backgroundColor: MaabColors.gold500.withValues(alpha: 0.22),
              valueColor: const AlwaysStoppedAnimation(MaabColors.gold500),
            ),
          ),
          if (child != null) child!,
        ],
      ),
    );
  }
}

/// شريط تقدّم 6 بزاوية 99 وتدرّج ذهبي.
class MaabProgressBar extends StatelessWidget {
  const MaabProgressBar({super.key, required this.value, this.height = 6});

  final double value;
  final double height;

  @override
  Widget build(BuildContext context) {
    final p = MaabTheme.paletteOf(context);
    return ClipRRect(
      borderRadius: BorderRadius.circular(99),
      child: Stack(
        children: [
          Container(height: height, color: p.border),
          FractionallySizedBox(
            widthFactor: value.clamp(0.0, 1.0),
            child: Container(
              height: height,
              decoration: const BoxDecoration(gradient: MaabGradients.progress),
            ),
          ),
        ],
      ),
    );
  }
}

// ------------------------------------------------- الشريط السفلي والإطار الذهبي
/// عنصر واحد في الشريط السفلي.
class MaabNavItem {
  const MaabNavItem({
    required this.icon,
    required this.label,
    this.selected = false,
    this.onTap,
    this.asset,
    this.emoji,
  });

  /// أيقونة الموقع نفسها (PNG محوّل من SVG الأصلي) لو موجودة.
  final String? asset;

  /// الموقع بيستخدم إيموجي في تاب واحد (🎧 التلاوات) — بنستخدمه زي ما هو.
  final String? emoji;

  final IconData icon;
  final String label;
  final bool selected;
  final VoidCallback? onTap;
}

/// الشريط السفلي العائم: كبسولة بحدّ ذهبي رفيع وظل خفيف، والعنصر المختار
/// بيبقى ذهبي وفوقه شرطة ذهبية قصيرة زي شاشات المرجع.
class MaabNavBar extends StatelessWidget {
  const MaabNavBar({super.key, required this.items, this.floating = false});

  final List<MaabNavItem> items;

  /// محفوظ للتوافق — الشريط بقى زي الموقع: عريض ولازق في الأرض.
  final bool floating;

  @override
  Widget build(BuildContext context) {
    final p = MaabTheme.paletteOf(context);
    // قياسات #bnav من الموقع: ارتفاع ٥٨، خلفية بيضا، حدّ علوي ذهبي ١px،
    // ظل 0 -4 16، أيقونة ٣٠، ليبل ١١.٥٢.
    return Container(
      decoration: BoxDecoration(
        color: p.isDark ? const Color(0xFF263D58) : Colors.white,
        border: const Border(top: BorderSide(color: Color(0xFFBFC8D3))),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF263D58)
                .withValues(alpha: p.isDark ? 0.35 : 0.10),
            blurRadius: 16,
            offset: const Offset(0, -4),
          ),
        ],
      ),
      child: SafeArea(
        top: false,
        child: SizedBox(
          height: 58,
          child: Row(
            children: [
              for (final it in items) Expanded(child: _Cell(item: it)),
            ],
          ),
        ),
      ),
    );
  }
}

class _Cell extends StatelessWidget {
  const _Cell({required this.item});

  final MaabNavItem item;

  @override
  Widget build(BuildContext context) {
    final p = MaabTheme.paletteOf(context);
    final ink = p.isDark ? const Color(0xFFF5F7FA) : const Color(0xFF263D58);
    return InkWell(
      onTap: item.onTap,
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          if (item.emoji != null)
            Text(item.emoji!, style: const TextStyle(fontSize: 24, height: 1))
          else if (item.asset != null)
            Image.asset(
              item.asset!,
              width: 30,
              height: 30,
              filterQuality: FilterQuality.high,
              color: ink,
              colorBlendMode: BlendMode.srcIn,
            )
          else
            Icon(item.icon, size: 30, color: ink),
          const SizedBox(height: 1),
          Text(
            item.label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontFamily: MaabFonts.ui,
              fontSize: 11.52,
              height: 1.1,
              fontWeight: FontWeight.w400,
              color: ink,
            ),
          ),
          // .on — خطّ ذهبي تحت الليبل زي الموقع
          AnimatedContainer(
            duration: const Duration(milliseconds: 180),
            height: 2,
            width: item.selected ? 22 : 0,
            margin: const EdgeInsets.only(top: 3),
            decoration: BoxDecoration(
              color: p.gold,
              borderRadius: BorderRadius.circular(2),
            ),
          ),
        ],
      ),
    );
  }
}

/// إطار ذهبي مزخرف: خطّان ذهبيان وأربع زخارف صغيرة في الأركان، بيتلفّ حول
/// صفحة المصحف أو أي بطاقة محتوى عايزينها بشكل مخطوطة.
class MaabGoldFrame extends StatelessWidget {
  const MaabGoldFrame({
    super.key,
    required this.child,
    this.color,
    this.padding = const EdgeInsets.all(8),
    this.fill,
  });

  final Widget child;
  final Color? color;
  final EdgeInsets padding;
  final Color? fill;

  @override
  Widget build(BuildContext context) {
    final p = MaabTheme.paletteOf(context);
    final gold = color ?? p.gold;
    return Container(
      decoration: BoxDecoration(
        color: fill ?? (p.isDark ? p.surfaceAlt : p.surface),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: gold.withValues(alpha: 0.55), width: 1),
      ),
      padding: const EdgeInsets.all(3),
      child: Container(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: gold.withValues(alpha: 0.9), width: 1.4),
        ),
        padding: padding,
        child: Stack(
          clipBehavior: Clip.none,
          children: [
            child,
            for (final a in const [
              Alignment.topRight,
              Alignment.topLeft,
              Alignment.bottomRight,
              Alignment.bottomLeft,
            ])
              Align(
                alignment: a,
                child: Transform.rotate(
                  angle: 0.785,
                  child: Container(
                    width: 7,
                    height: 7,
                    decoration: BoxDecoration(
                      color: fill ?? (p.isDark ? p.surfaceAlt : p.surface),
                      border: Border.all(color: gold, width: 1.2),
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

/// ترويسة خضراء موحّدة لكل الشاشات: خلفية خضراء متدرّجة، عنوان أبيض، وأيقونات
/// بيضاء، وحواف سفلية دائرية وشريط ذهبي رفيع — نفس لغة شاشات المرجع.
class MaabGreenAppBar extends StatelessWidget implements PreferredSizeWidget {
  const MaabGreenAppBar({
    super.key,
    required this.title,
    this.subtitle,
    this.actions,
    this.bottom,
    this.leading,
  });

  final String title;

  /// سطر صغير تحت العنوان. بيزوّد ارتفاع الشريط ١٨ نقطة لما يكون موجود.
  final String? subtitle;
  final List<Widget>? actions;
  final PreferredSizeWidget? bottom;
  final Widget? leading;

  @override
  Size get preferredSize => Size.fromHeight(
      60 + (subtitle == null ? 0 : 18) + (bottom?.preferredSize.height ?? 0));

  /// تبويبات جوّه الشريط الأخضر: أي TabBar بيتلفّ بثيم أبيض على أخضر،
  /// فمافيش شاشة تقدر ترجع للون نصّ غامق على أخضر بالغلط.
  PreferredSizeWidget? _styledBottom(BuildContext context) {
    final b = bottom;
    if (b == null) return null;
    if (b is! TabBar) return b;
    final base = Theme.of(context);
    return PreferredSize(
      // ٨ بكسل زيادة تحت: المؤشّر الذهبي كان بيقع على حرف الشريط المستدير
      // وبينزل على الخلفية الكريمي.
      preferredSize: Size.fromHeight(b.preferredSize.height + 8),
      child: Padding(
        padding: const EdgeInsets.only(bottom: 8),
        child: Theme(
        data: base.copyWith(
          tabBarTheme: base.tabBarTheme.copyWith(
            labelColor: Colors.white,
            unselectedLabelColor: Colors.white.withValues(alpha: 0.88),
            indicatorColor: MaabColors.gold400,
            dividerColor: Colors.transparent,
          ),
        ),
          child: b,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return AppBar(
      backgroundColor: MaabColors.green700,
      foregroundColor: Colors.white,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      scrolledUnderElevation: 0,
      centerTitle: false,
      // مسافة حقيقية من الحرف في RTL + سطر واحد بثلاث نقط بدل ما العنوان
      // يتقص من نص الكلمة على ٣٦٠–٣٩٠ نقطة.
      titleSpacing: 12,
      leading: leading,
      automaticallyImplyLeading: true,
      iconTheme: const IconThemeData(color: Colors.white),
      actionsIconTheme: const IconThemeData(color: Colors.white),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(bottom: Radius.circular(22)),
      ),
      title: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            title,
            maxLines: 1,
            softWrap: false,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              fontFamily: MaabFonts.ui,
              fontSize: 19,
              fontWeight: FontWeight.w700,
              color: Colors.white,
            ),
          ),
          if (subtitle != null)
            Text(
              subtitle!,
              maxLines: 1,
              softWrap: false,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontFamily: MaabFonts.ui,
                fontSize: 11.5,
                fontWeight: FontWeight.w500,
                color: Colors.white.withValues(alpha: 0.82),
              ),
            ),
        ],
      ),
      actions: actions,
      bottom: _styledBottom(context),
    );
  }
}

/// دائرة نعناعية خلف أيقونة الصف — نفس شكل بطاقات الأقسام.
class MaabDisc extends StatelessWidget {
  const MaabDisc(this.icon, {super.key, this.size = 38, this.iconSize = 20});
  final IconData icon;
  final double size;
  final double iconSize;

  @override
  Widget build(BuildContext context) {
    final p = MaabTheme.paletteOf(context);
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: p.isDark ? MaabColors.green700 : const Color(0xFFDDEDE4),
      ),
      child: Icon(
        icon,
        size: iconSize,
        color: p.isDark ? MaabColors.gold400 : MaabColors.green600,
      ),
    );
  }
}

/// سهم ذهبي في آخر الصف.
class MaabChevron extends StatelessWidget {
  const MaabChevron({super.key, this.size = 18});
  final double size;

  @override
  Widget build(BuildContext context) {
    return Icon(
      Icons.chevron_right_rounded,
      size: size,
      color: MaabTheme.paletteOf(context).goldInk,
    );
  }
}

/// تنبيه التحديث: بيسأل المستخدم مرة واحدة لكل نسخة، والتنزيل بيفتح الرابط
/// الثابت [kApkUrl] في المتصفح.
/// يفتح رابط التحميل ويرجّع true لو الرابط اتفتح فعلًا.
Future<bool> _openDownload(String url) async {
  try {
    return await launchUrl(
      Uri.parse(url),
      mode: LaunchMode.externalApplication,
    );
  } catch (_) {
    return false;
  }
}

Future<void> showMaabUpdatePrompt(BuildContext context, UpdateInfo info) async {
  final installed = await Updater.installed();
  if (!context.mounted) return;
  return showDialog<void>(
    context: context,
    builder: (dialogContext) => MaabUpdatePrompt(
      info: info,
      currentVersion: installed.name,
      onDownload: () async {
        Navigator.of(dialogContext).pop();
        final ok = await _openDownload(
          info.url.isEmpty ? kApkUrl : info.url,
        );
        if (ok || !context.mounted) return;
        // الرابط فشل: رسالة واضحة بدل ما يفضل المستخدم مستني حاجة مش جاية.
        ScaffoldMessenger.maybeOf(context)?.showSnackBar(
          const SnackBar(
            content: Text('مقدرناش نفتح رابط التحميل. جرّب تاني بعد شوية.'),
          ),
        );
      },
      onLater: () {
        // مقفول للجلسة دي بس؛ الفتحة الجاية التنبيه يرجع تاني.
        Updater.dismissedThisRun = true;
        Navigator.of(dialogContext).pop();
      },
    ),
  );
}

class MaabUpdatePrompt extends StatelessWidget {
  const MaabUpdatePrompt({
    super.key,
    required this.info,
    required this.onDownload,
    required this.onLater,
    this.currentVersion = '',
  });

  final UpdateInfo info;
  final VoidCallback onDownload;
  final VoidCallback onLater;

  /// النسخة المثبّتة على الجهاز (فاضية لو مش معروف).
  final String currentVersion;

  @override
  Widget build(BuildContext context) {
    final p = MaabTheme.paletteOf(context);
    return AlertDialog(
      backgroundColor: p.surface,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      icon: Icon(Icons.system_update_rounded, color: p.goldInk, size: 28),
      title: const Text('نسخة جديدة من مآب', textAlign: TextAlign.center),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (currentVersion.isNotEmpty) ...[
            _UpdateLine(label: 'النسخة الحالية', value: currentVersion),
            const SizedBox(height: 6),
          ],
          _UpdateLine(label: 'النسخة الجديدة', value: info.version),
          if (info.sizeBytes > 0) ...[
            const SizedBox(height: 6),
            _UpdateLine(
              label: 'حجم الملف',
              value: '${ar((info.sizeBytes / (1024 * 1024)).round())} ميجا',
            ),
          ],
          if (info.notes.trim().isNotEmpty) ...[
            const SizedBox(height: 10),
            Text(
              'الجديد في النسخة',
              style: TextStyle(
                fontFamily: MaabFonts.ui,
                fontSize: 12.5,
                fontWeight: FontWeight.w600,
                color: p.goldInk,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              info.notes.trim(),
              style: Theme.of(context)
                  .textTheme
                  .bodySmall
                  ?.copyWith(color: p.text2, height: 1.6),
            ),
          ],
        ],
      ),
      actionsAlignment: MainAxisAlignment.center,
      actions: [
        TextButton(onPressed: onLater, child: const Text('لاحقاً')),
        FilledButton(onPressed: onDownload, child: const Text('تحديث الآن')),
      ],
    );
  }
}

/// سطر «عنوان: قيمة» في تنبيه التحديث.
class _UpdateLine extends StatelessWidget {
  const _UpdateLine({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final p = MaabTheme.paletteOf(context);
    return Row(
      children: [
        Text(
          '$label: ',
          style: TextStyle(
            fontFamily: MaabFonts.ui,
            fontSize: 12.5,
            color: p.muted,
          ),
        ),
        Expanded(
          child: Text(
            value,
            textDirection: TextDirection.rtl,
            style: TextStyle(
              fontFamily: MaabFonts.ui,
              fontSize: 13,
              fontWeight: FontWeight.w600,
              color: p.text,
            ),
          ),
        ),
      ],
    );
  }
}
