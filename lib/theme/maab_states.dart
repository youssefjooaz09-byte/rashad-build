import 'package:flutter/material.dart';
import 'package:material_symbols_icons/symbols.dart';

import 'maab_theme.dart';
import 'maab_widgets.dart';

export 'package:material_symbols_icons/symbols.dart' show Symbols;

/// حالة موحّدة تتعرض في أي شاشة فيها قايمة أو بحث أو تحميل بيانات:
/// «مفيش بيانات»، «مفيش نتائج للبحث»، أو «حصل خطأ» — أيقونة + عنوان +
/// سطر توضيحي + زر اختياري (زي «حاول تاني»). كل الألوان من لوحة الوضع
/// الحالي، فمفيش لون متثبّت على وضع واحد.
class MaabStateView extends StatelessWidget {
  /// مفيش نتائج/بيانات (مش خطأ).
  const MaabStateView.empty({
    super.key,
    required this.title,
    this.message,
    this.icon = Symbols.inbox,
    this.action,
  }) : isError = false;

  /// حصل خطأ حقيقي (شبكة، تخزين، ملف تالف).
  const MaabStateView.error({
    super.key,
    this.title = 'حصل خطأ',
    this.message,
    this.icon = Symbols.error,
    this.action,
  }) : isError = true;

  /// خطأ + زر «حاول تاني» جاهز.
  MaabStateView.retry({
    super.key,
    this.title = 'حصل خطأ',
    this.message,
    this.icon = Symbols.error,
    required VoidCallback onRetry,
    String retryLabel = 'حاول تاني',
  })  : isError = true,
        action = MaabRetryButton(label: retryLabel, onTap: onRetry);

  final String title;
  final String? message;
  final IconData icon;
  final Widget? action;
  final bool isError;

  @override
  Widget build(BuildContext context) {
    final p = MaabTheme.paletteOf(context);
    final theme = Theme.of(context);
    final dark = p.brightness == Brightness.dark;
    final tint = isError
        ? p.bad
        : (dark ? MaabColors.gold400 : MaabColors.gold700);
    final bg = isError
        ? p.bad.withValues(alpha: 0.12)
        : (dark ? Colors.white.withValues(alpha: 0.08) : MaabColors.gold200);
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(MaabSpace.xl),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 64,
              height: 64,
              decoration: BoxDecoration(
                color: bg,
                borderRadius: BorderRadius.circular(20),
              ),
              child: Icon(icon, size: 30, color: tint),
            ),
            const SizedBox(height: MaabSpace.sm),
            Text(
              title,
              textAlign: TextAlign.center,
              style: theme.textTheme.titleMedium?.copyWith(color: p.text),
            ),
            if (message != null) ...[
              const SizedBox(height: MaabSpace.xxs),
              Text(
                message!,
                textAlign: TextAlign.center,
                style: theme.textTheme.labelSmall?.copyWith(
                  color: p.muted,
                  height: 1.6,
                ),
              ),
            ],
            if (action != null) ...[
              const SizedBox(height: MaabSpace.md),
              action!,
            ],
          ],
        ),
      ),
    );
  }
}

/// زر «حاول تاني» بنفس شكل زر النظام الذهبي.
class MaabRetryButton extends StatelessWidget {
  const MaabRetryButton({
    super.key,
    this.label = 'حاول تاني',
    required this.onTap,
    this.icon = Symbols.refresh,
  });

  final String label;
  final VoidCallback onTap;
  final IconData icon;

  @override
  Widget build(BuildContext context) =>
      MaabGoldButton(label: label, icon: icon, onTap: onTap);
}

/// نسخة مضغوطة (سطر واحد) للتحذير فوق محتوى موجود فعلًا: أيقونة + نص + زر.
/// مثال: «تعذّر تحميل قائمة المؤذنين» فوق الأصوات المضمّنة.
class MaabStateBanner extends StatelessWidget {
  const MaabStateBanner({
    super.key,
    required this.message,
    this.icon = Symbols.cloud_off,
    this.isError = true,
    this.onRetry,
    this.retryLabel = 'حاول تاني',
  });

  final String message;
  final IconData icon;
  final bool isError;
  final VoidCallback? onRetry;
  final String retryLabel;

  @override
  Widget build(BuildContext context) {
    final p = MaabTheme.paletteOf(context);
    final theme = Theme.of(context);
    final tint = isError ? p.bad : p.goldInk;
    return Container(
      margin: const EdgeInsets.fromLTRB(16, 4, 16, 4),
      padding: const EdgeInsets.fromLTRB(12, 8, 8, 8),
      decoration: BoxDecoration(
        color: tint.withValues(alpha: 0.10),
        borderRadius: BorderRadius.circular(MaabRadius.md),
        border: Border.all(color: tint.withValues(alpha: 0.35)),
      ),
      child: Row(
        children: [
          Icon(icon, size: 18, color: tint),
          const SizedBox(width: MaabSpace.xs),
          Expanded(
            child: Text(
              message,
              style: theme.textTheme.labelSmall?.copyWith(color: p.text2, height: 1.5),
            ),
          ),
          if (onRetry != null)
            // لون النصّ من اللوحة الأساسية: الذهبي على خلفية حمراء باهتة
            // بينزل لـ4.09:1 في الفاتح، والنصّ الأساسي بيعدّي في الوضعين.
            TextButton(
              onPressed: onRetry,
              style: TextButton.styleFrom(foregroundColor: p.text),
              child: Text(retryLabel),
            ),
        ],
      ),
    );
  }
}
