import 'package:flutter/material.dart';

import '../../data/models.dart';
import '../../data/reciters_repo.dart';
import '../../theme/app_theme.dart';
import '../../theme/maab_theme.dart';

Widget reciterAvatar(BuildContext context, Reciter r) {
  final p = MaabTheme.paletteOf(context);
  final photo = RecitersRepo.i.photos[r.key];
  final path = photo?['p'];
  final initial = Text(
    r.name.isEmpty ? '؟' : r.name.substring(0, 1),
    style: TextStyle(color: p.goldInk, fontFamily: AppTheme.quranFont, fontSize: 19),
  );
  final hasPhoto = path != null && path.isNotEmpty;
  return CircleAvatar(
    radius: 20,
    backgroundColor: p.goldInk.withValues(alpha: 0.16),
    // الحرف تحت الصورة دايمًا: لو الصورة لسه بتتحمّل أو فشلت، المونوجرام
    // بيبان مكانها بدل دايرة فاضية.
    child: Stack(
      alignment: Alignment.center,
      children: [
        initial,
        if (hasPhoto)
          Positioned.fill(
            child: ClipOval(
              child: Image.asset(
                path,
                fit: BoxFit.cover,
                errorBuilder: (_, __, ___) => const SizedBox.shrink(),
              ),
            ),
          ),
      ],
    ),
  );
}

Future<Reciter?> showReciterPicker(BuildContext context, {int? surahNumber, String? selectedKey}) {
  return showModalBottomSheet<Reciter>(
    context: context,
    showDragHandle: true,
    isScrollControlled: true,
    builder: (ctx) {
      final theme = Theme.of(ctx);
      final p = MaabTheme.paletteOf(ctx);
      final reciters = RecitersRepo.i.list;
      return DraggableScrollableSheet(
        expand: false,
        initialChildSize: 0.72,
        maxChildSize: 0.92,
        builder: (ctx, controller) => Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 8),
              child: Row(
                children: [
                  Expanded(child: Text('اختر القارئ', style: theme.textTheme.headlineSmall)),
                  Text('${reciters.length} قارئًا', style: theme.textTheme.bodySmall),
                ],
              ),
            ),
            Expanded(
              child: ListView.separated(
                controller: controller,
                padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
                itemCount: reciters.length,
                separatorBuilder: (_, i) => const Divider(height: 1),
                itemBuilder: (ctx, i) {
                  final r = reciters[i];
                  final ok = surahNumber == null ? r.streamable : (r.streamable && r.hasSurah(surahNumber));
                  final selected = r.key == selectedKey;
                  return ListTile(
                    enabled: ok,
                    onTap: ok ? () => Navigator.of(ctx).pop(r) : null,
                    leading: reciterAvatar(ctx, r),
                    title: Text(r.name, style: theme.textTheme.titleMedium),
                    subtitle: Text(
                      ok ? r.riwaya : '${r.riwaya} · ${surahNumber == null ? 'غير متاح' : 'غير متاحة لهذه السورة'}',
                      style: theme.textTheme.bodySmall,
                    ),
                    trailing: selected ? Icon(Icons.check_rounded, color: p.goldInk) : null,
                  );
                },
              ),
            ),
          ],
        ),
      );
    },
  );
}

