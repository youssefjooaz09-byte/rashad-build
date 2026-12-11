import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../theme/maab_theme.dart';
import '../home/site_hero.dart';
import 'site_page.dart';
import 'site_sections_data.dart';

/// «جميع الأقسام» بنفس تصميم صفحة الموقع: العنوان، حقل البحث، عنوان ذهبي
/// لكل مجموعة، وبلاطات بإطار خفيف ونجمة مفضلة على طرف السطر.
class SiteAllSections extends StatefulWidget {
  const SiteAllSections({super.key});

  @override
  State<SiteAllSections> createState() => _SiteAllSectionsState();
}

class _SiteAllSectionsState extends State<SiteAllSections> {
  static const _favKey = 'site_sec_favs';

  String _q = '';
  Set<String> _fav = {};

  @override
  void initState() {
    super.initState();
    SharedPreferences.getInstance().then((p) {
      if (!mounted) return;
      setState(() => _fav = (p.getStringList(_favKey) ?? const []).toSet());
    });
  }

  Future<void> _toggleFav(String label) async {
    setState(() => _fav.contains(label) ? _fav.remove(label) : _fav.add(label));
    final p = await SharedPreferences.getInstance();
    await p.setStringList(_favKey, _fav.toList());
  }

  void _open(SiteSection s) {
    final open = s.open;
    if (open == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('«${s.label}» لسه تحت الإنشاء — جاي في خطوة قادمة.')),
      );
      return;
    }
    Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => open()));
  }

  @override
  Widget build(BuildContext context) {
    final p = MaabTheme.paletteOf(context);
    final q = _q.trim();
    final groups = [
      for (final g in siteSectionGroups)
        if (q.isEmpty || g.items.any((s) => s.label.contains(q)))
          (
            g.title,
            [
              for (final s in g.items)
                if (q.isEmpty || s.label.contains(q)) s,
            ],
          ),
    ];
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
                const SiteCrumbs(current: 'جميع الأقسام'),
                const SiteSecTitle('جميع الأقسام'),
                Padding(
                  padding: const EdgeInsets.only(top: 6, bottom: 12),
                  child: SiteSearchField(
                    hint: 'ابحث عن قسم…',
                    onChanged: (v) => setState(() => _q = v),
                  ),
                ),
                for (final g in groups) ...[
                  SiteGroupTitle(g.$1),
                  for (var i = 0; i < g.$2.length; i += 2)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(child: _item(p, g.$2[i])),
                          const SizedBox(width: 8),
                          Expanded(
                            child: i + 1 < g.$2.length
                                ? _item(p, g.$2[i + 1])
                                : const SizedBox(),
                          ),
                        ],
                      ),
                    ),
                    ],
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

  Widget _item(MaabPalette p, SiteSection s) => SiteCsItem(
        label: s.label,
        icon: s.icon,
        fav: _fav.contains(s.label),
        onFav: () => _toggleFav(s.label),
        onTap: () => _open(s),
      );
}
