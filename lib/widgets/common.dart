import 'dart:math';

import 'package:flutter/material.dart';

import '../core/strings.dart';
import '../theme/maab_theme.dart';
import '../theme/maab_widgets.dart';

class LogoBadge extends StatelessWidget {
  const LogoBadge({super.key, this.size = 48});
  final double size;

  @override
  Widget build(BuildContext context) {
    final p = MaabTheme.paletteOf(context);
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: MaabGradients.buttonGold,
        boxShadow: [
          BoxShadow(
            color: p.goldInk.withValues(alpha: 0.28),
            blurRadius: 18,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      padding: const EdgeInsets.all(2),
      child: Container(
        decoration: BoxDecoration(shape: BoxShape.circle, color: p.surface),
        padding: EdgeInsets.all(size * 0.16),
        child: FittedBox(
          fit: BoxFit.contain,
          child: Text(
            'مآب',
            style: TextStyle(
              fontFamily: MaabFonts.heading,
              fontWeight: FontWeight.w700,
              color: p.text,
            ),
          ),
        ),
      ),
    );
  }
}

class SectionHeader extends StatelessWidget {
  const SectionHeader({super.key, required this.title, this.trailing});
  final String title;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) => MaabSectionHeader(
        title: title,
        trailing: trailing,
      );
}

class GoldChip extends StatelessWidget {
  const GoldChip({super.key, required this.label, this.icon});
  final String label;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    final p = MaabTheme.paletteOf(context);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
      decoration: BoxDecoration(
        color: p.surfaceAlt,
        borderRadius: BorderRadius.circular(30),
        border: Border.all(color: p.goldInk.withValues(alpha: 0.35)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(icon, size: 12, color: p.goldInk),
            const SizedBox(width: 4),
          ],
          Text(
            label,
            style: Theme.of(context).textTheme.labelSmall?.copyWith(
                  color: p.goldInk,
                  fontWeight: FontWeight.w700,
                ),
          ),
        ],
      ),
    );
  }
}

/// Subtle Islamic geometric background (eight-point star lattice).
class PatternPainter extends CustomPainter {
  PatternPainter({required this.color});
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 0.9;
    const step = 64.0;
    var row = 0;
    for (double y = 0; y < size.height + step; y += step, row++) {
      final shift = row.isEven ? 0.0 : step / 2;
      for (double x = -step; x < size.width + step; x += step) {
        _star(canvas, paint, Offset(x + shift, y), step * 0.30);
      }
    }
  }

  void _star(Canvas canvas, Paint paint, Offset c, double r) {
    final path = Path();
    for (var i = 0; i < 8; i++) {
      final angle = i * pi / 4;
      final p = Offset(c.dx + r * cos(angle), c.dy + r * sin(angle));
      if (i == 0) {
        path.moveTo(p.dx, p.dy);
      } else {
        path.lineTo(p.dx, p.dy);
      }
    }
    path.close();
    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(covariant PatternPainter oldDelegate) => oldDelegate.color != color;
}

/// Bottom sheet used for sections that land in a later stage.
Future<void> showSoonSheet(BuildContext context, String title) {
  return showModalBottomSheet<void>(
    context: context,
    showDragHandle: true,
    builder: (ctx) => Padding(
      padding: const EdgeInsets.fromLTRB(22, 4, 22, 26),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: Theme.of(ctx).textTheme.headlineSmall),
          const SizedBox(height: 8),
          Text(ctx.tr('soonBody'), style: Theme.of(ctx).textTheme.bodyMedium),
          const SizedBox(height: 18),
          SizedBox(
            width: double.infinity,
            child: FilledButton(
              onPressed: () => Navigator.of(ctx).pop(),
              child: Text(ctx.tr('close')),
            ),
          ),
        ],
      ),
    ),
  );
}

