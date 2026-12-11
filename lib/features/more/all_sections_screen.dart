import 'package:flutter/material.dart';

import 'site_all_sections.dart';

/// «جميع الأقسام» بقت صفحة الموقع نفسها (site_all_sections.dart). الشاشة
/// القديمة (٧ مجموعات، بلاطات دائرية) اتشالت لصالح التصميم المطابق.
class AllSectionsScreen extends StatelessWidget {
  const AllSectionsScreen({super.key});

  @override
  Widget build(BuildContext context) => const SiteAllSections();
}
