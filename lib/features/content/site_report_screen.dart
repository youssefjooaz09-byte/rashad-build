import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../theme/maab_theme.dart';
import '../home/site_hero.dart';
import '../more/site_page.dart';

/// «إبلاغ عن خطأ» بنفس صفحة الموقع: نوع الخطأ، مكانه، التفاصيل، وزرار
/// «إرسال عبر واتساب» (رسالة جاهزة بتراجعها وتبعتـها بنفسك) و«نسخ الرسالة».
class SiteReportScreen extends StatefulWidget {
  const SiteReportScreen({super.key});

  @override
  State<SiteReportScreen> createState() => _SiteReportScreenState();
}

class _SiteReportScreenState extends State<SiteReportScreen> {
  static const _kinds = <String>[
    'آية قرآنية',
    'حديث',
    'ذكر أو دعاء',
    'معلومة أو نص آخر في الموقع',
    'مشكلة تقنية',
  ];
  static const _phone = '201101850134';

  String _kind = _kinds.first;
  final _where = TextEditingController();
  final _what = TextEditingController();

  @override
  void dispose() {
    _where.dispose();
    _what.dispose();
    super.dispose();
  }

  String get _message => 'إبلاغ عن خطأ في موقع «رشاد»\n'
      'النوع: $_kind\n'
      'الموضع: ${_where.text.trim().isEmpty ? '-' : _where.text.trim()}\n'
      'التفاصيل: ${_what.text.trim().isEmpty ? '-' : _what.text.trim()}\n'
      'الصفحة: report.html';

  Future<void> _copy() async {
    await Clipboard.setData(ClipboardData(text: _message));
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('تم نسخ الرسالة.')),
    );
  }

  @override
  Widget build(BuildContext context) {
    final p = MaabTheme.paletteOf(context);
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
                      const SiteCrumbs(current: 'إبلاغ عن خطأ'),
                      const SiteSecTitle('إبلاغ عن خطأ'),
                      const SiteNoticeCard(
                        'إن وجدت خطأ في آية أو حديث أو معلومة، اكتب التفاصيل ثم اضغط إرسال: '
                        'سيفتح تطبيق واتساب برسالة جاهزة تراجعها وترسلها بنفسك. '
                        'لا يُرسل شيء تلقائيًا ولا نحفظ بياناتك.',
                      ),
                      const SizedBox(height: 12),
                      _label(p, 'نوع الخطأ'),
                      _dropdown(p),
                      const SizedBox(height: 10),
                      _label(p, 'أين وجدت الخطأ؟ (سورة وآية، رقم الحديث، اسم الصفحة)'),
                      SiteSearchField(
                        hint: '',
                        controller: _where,
                        radius: 10,
                        verticalPadding: 7,
                        fontSize: 13.33,
                        lineHeight: 19 / 13.33,
                      ),
                      const SizedBox(height: 10),
                      _label(p, 'ما الخطأ؟ وما الصحيح مع المصدر إن أمكن'),
                      Container(
                        decoration: BoxDecoration(
                          color: p.surface,
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(color: p.border),
                        ),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 7,
                        ),
                        child: TextField(
                          controller: _what,
                          maxLines: 5,
                          cursorColor: p.goldInk,
                          style: TextStyle(
                            fontFamily: MaabFonts.ui,
                            fontSize: 13.33,
                            color: p.text,
                          ),
                          decoration: InputDecoration(
                            isCollapsed: true,
                            filled: false,
                            border: InputBorder.none,
                            contentPadding: EdgeInsets.zero,
                            hintText: '',
                            hintStyle: TextStyle(color: p.muted),
                          ),
                        ),
                      ),
                      const SizedBox(height: 14),
                      Row(
                        children: [
                          _btn(
                            p,
                            'إرسال عبر واتساب',
                            primary: true,
                            onTap: () => _openWhatsApp(),
                          ),
                          const SizedBox(width: 8),
                          _btn(p, 'نسخ الرسالة', onTap: _copy),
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
    );
  }

  Future<void> _openWhatsApp() async {
    final url = Uri.parse(
      'https://wa.me/$_phone?text=${Uri.encodeComponent(_message)}',
    );
    await Clipboard.setData(ClipboardData(text: _message));
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('الرسالة اتنسخت. الرابط: $url')),
    );
  }

  Widget _label(MaabPalette p, String text) => Padding(
        padding: const EdgeInsets.only(bottom: 6),
        child: Text(
          text,
          style: TextStyle(
            fontFamily: MaabFonts.ui,
            fontSize: 14.4,
            color: p.text,
          ),
        ),
      );

  Widget _dropdown(MaabPalette p) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 12),
        decoration: BoxDecoration(
          color: p.surface,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: p.border),
        ),
        child: DropdownButtonHideUnderline(
          child: DropdownButton<String>(
            value: _kind,
            isExpanded: true,
            dropdownColor: p.surface,
            style: TextStyle(
              fontFamily: MaabFonts.ui,
              fontSize: 13.33,
              color: p.text,
            ),
            items: [
              for (final k in _kinds)
                DropdownMenuItem<String>(value: k, child: Text(k)),
            ],
            onChanged: (v) => setState(() => _kind = v ?? _kind),
          ),
        ),
      );

  Widget _btn(
    MaabPalette p,
    String label, {
    bool primary = false,
    required VoidCallback onTap,
  }) =>
      GestureDetector(
        onTap: onTap,
        child: Container(
          constraints: const BoxConstraints(minHeight: 44),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
          decoration: BoxDecoration(
            color: primary
                ? (p.isDark ? const Color(0xFFBFC8D3) : const Color(0xFF263D58))
                : p.surface,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: primary ? const Color(0xFFBFC8D3) : p.border,
            ),
          ),
          child: Align(
            widthFactor: 1,
            heightFactor: 1,
            child: Text(
              label,
              style: TextStyle(
                fontFamily: MaabFonts.heading,
                fontSize: 14.7,
                fontWeight: FontWeight.w700,
                color: primary
                    ? (p.isDark ? const Color(0xFF101C2C) : Colors.white)
                    : (p.isDark ? p.text : const Color(0xFF263D58)),
              ),
            ),
          ),
        ),
      );
}
