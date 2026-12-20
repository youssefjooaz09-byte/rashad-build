import 'package:flutter/material.dart';

import '../../theme/maab_theme.dart';
import '../../theme/maab_widgets.dart';
import '../circles/circles_screens.dart' show openUrl;

/// شاشة «المصادر»: نص الإسناد اللي كان في «عن التطبيق»، منقول زي ما هو.
class SourcesScreen extends StatelessWidget {
  const SourcesScreen({super.key});

  static const String attribution =
      '• نص القرآن الكريم (الرسم العثماني) من مشروع تنزيل، tanzil.net، برخصة CC\u00a0BY\u00a03.0 (المشاع الإبداعي: نسبة المصنف لصاحبه)، وحقوق النص محفوظة لمشروع تنزيل.\n'
      '• علامات الضبط والوقف في المصحف: من بيانات موقع مآب.\n'
      '• التلاوات الكاملة: mp3quran.net، وتوقيتات الآيات من نفس المصدر.\n'
      '• تلاوات الأئمة: mp3quran.net.\n'
      '• تلاوات المدرسة المصرية القديمة: ملفات صوتية من أرشيف الإنترنت (archive.org)، والأصل منشور على islamweb.net.\n'
      '• تصدير الصوت في صانع الفيديو: تلاوات mp3quran، وعناصر archive.org اللي عليها ترخيص معلن فقط.\n'
      '• صوت الآية الواحدة: everyayah.com.\n'
      '• صور القراء: ويكيميديا كومنز، واسم المصوّر والرخصة في بيانات كل صورة.\n'
      '• نص «قصص الأنبياء»: للحافظ ابن كثير (ت ٧٧٤هـ)، منقول كما نُسخ في ويكي مصدر العربية دون أي تعديل من التطبيق سوى تحويل تنسيق الويكي إلى نص. النسخ جهد متطوعين وقد يحوي أخطاء كتابية، والكتاب يذكر الأسانيد وبعض الإسرائيليات وينبّه المؤلف أحيانًا على ضعفها، فليس كل ما فيه ثابتًا.\n'
      '   المصدر: ar.wikisource.org/wiki/قصص_الأنبياء_لابن_كثير (نسختا ٢٧٩٠٦٠ و٣٠٤٧٠٨) · رخصة الترميز CC\u00a0BY-SA\u00a04.0، والأصل من التراث المنشور.\n'
      '• الأحاديث والتفسير والأذكار والقصص: من محتوى موقع مآب.';

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final p = MaabTheme.paletteOf(context);
    return Scaffold(
      appBar: MaabGreenAppBar(title: 'المصادر'),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 16, 20, 28),
        children: [
          Text('المصادر والإسناد', style: theme.textTheme.titleMedium),
          const SizedBox(height: 8),
          Text(
            attribution,
            style: theme.textTheme.bodySmall?.copyWith(height: 1.9),
          ),
          const SizedBox(height: 16),
          OutlinedButton.icon(
            onPressed: () => openUrl(
              context,
              'https://tanzil.net',
              fail: 'تعذّر فتح الموقع',
            ),
            icon: const Icon(Icons.link_rounded, size: 18),
            label: const Text('مشروع تنزيل (tanzil.net)'),
          ),
          const SizedBox(height: 6),
          Text(
            'هذه المصادر جزء من التطبيق ورخصتها تتطلب ذكرها، وبتفضل معروضة هنا في كل إصدار.',
            style: theme.textTheme.labelSmall?.copyWith(color: p.goldInk),
          ),
        ],
      ),
    );
  }
}

