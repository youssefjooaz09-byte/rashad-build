import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:youtube_player_iframe/youtube_player_iframe.dart';

import '../../core/format.dart';
import '../../theme/maab_theme.dart';
import '../../theme/maab_widgets.dart';
import '../home/site_hero.dart';
import '../more/site_page.dart';

/// «دروس الشيوخ» بنفس صفحة الموقع: دروس الشيخين (كل السلاسل) من قناتهما على
/// يوتيوب، وكل مقطع بيتعرض بمشغّل يوتيوب نفسه. المحتوى كامل: ٥٤ سلسلة
/// (١٤٨٣ مقطعًا) و٤٠٤٠ مقطعًا خارج السلاسل، و٢٤٣٠ درسًا مرئيًا آخر.
class SiteSheikhsScreen extends StatefulWidget {
  const SiteSheikhsScreen({super.key});

  @override
  State<SiteSheikhsScreen> createState() => _SiteSheikhsScreenState();
}

/// الستة المطلوبون بالاسم. مصطفى العدوي مالوش أي مقطع في بيانات الموقع،
/// فمفيش له بطاقة ولا دروس مخترعة.
const List<String> kAllowedSheikhs = [
  'الشيخ أمجد سمير',
  'الشيخ محمد الغليظ',
  'الشيخ سمير مصطفى',
  'الشيخ أبو إسحاق الحويني',
  'الشيخ الدكتور محمد حسان',
  'الشيخ مصطفى العدوي',
];

class _SiteSheikhsScreenState extends State<SiteSheikhsScreen> {
  List<Map<String, dynamic>> _sheikhs = const [];
  List<Map<String, dynamic>> _videos = const [];
  String _q = '';

  @override
  void initState() {
    super.initState();
    rootBundle.loadString('assets/data/sheikhs.json').then((raw) {
      final m = jsonDecode(raw) as Map<String, dynamic>;
      if (!mounted) return;
      setState(() {
        _sheikhs = m.values.cast<Map<String, dynamic>>().toList();
      });
    }).catchError((Object _) {});
    rootBundle.loadString('assets/data/sheikh_videos.json').then((raw) {
      final l = (jsonDecode(raw) as List).cast<Map<String, dynamic>>();
      if (!mounted) return;
      setState(() => _videos =
          l.where((v) => kAllowedSheikhs.contains('${v['a']}')).toList());
    }).catchError((Object _) {});
  }

  @override
  Widget build(BuildContext context) {
    final p = MaabTheme.paletteOf(context);
    final q = _q.trim();
    final list = q.isEmpty
        ? const <Map<String, dynamic>>[]
        : _videos
            .where((v) =>
                '${v['t']}'.contains(q) ||
                '${v['g']}'.contains(q) ||
                '${v['a']}'.contains(q))
            .take(200)
            .toList();
    return Scaffold(
      backgroundColor: p.bg,
      body: Stack(
      children: [
        const SitePageBackdrop(),
        ListView(
          padding: const EdgeInsets.fromLTRB(14, 8, 14, 28),
          children: [
            const SiteCrumbs(current: 'دروس الشيوخ'),
            const SiteSecTitle('دروس الشيوخ'),
            const SiteGroupTitle('دروس الشيخين (كل السلاسل)'),
            const SiteNoticeCard(
              'دروس الشيخ أبي إسحاق الحويني والشيخ الدكتور محمد حسان من '
              'قناتهما على يوتيوب، تُعرض بمشغّل يوتيوب نفسه. اختر سلسلة لعرض '
              'مقاطعها.',
            ),
            for (final s in _sheikhs) _sheikhCard(p, s),
            for (final name in kAllowedSheikhs)
              if (!_sheikhs.any((s) => s['name'] == name) &&
                  _videos.any((v) => v['a'] == name))
                _videoSheikhCard(p, name),
            const SizedBox(height: 8),
            const SiteGroupTitle('الدروس المرئية'),
            const SiteNoticeCard(
              'دروس مرئية للشيوخ الستة: أمجد سمير، محمد الغليظ، سمير مصطفى، '
              'أبو إسحاق الحويني، محمد حسان. ابحث بالعنوان أو باسم السلسلة أو '
              'الشيخ.',
            ),
            SiteSearchField(
              hint: 'ابحث في الدروس المرئية',
              onChanged: (v) => setState(() => _q = v),
            ),
            if (q.isNotEmpty)
              Padding(
                padding: const EdgeInsets.only(top: 6),
                child: Text(
                  '${ar(list.length)} نتيجة',
                  textAlign: TextAlign.right,
                  style: TextStyle(fontSize: 11.5, color: p.muted),
                ),
              ),
            for (final v in list) _videoRow(p, v),
          ],
        ),
      ],
      ),
    );
  }

  Widget _sheikhCard(MaabPalette p, Map<String, dynamic> s) {
    final series = (s['series'] as List).cast<Map<String, dynamic>>();
    final other = (s['other'] as List).length;
    final seriesVideos = series.fold<int>(0, (a, x) => a + (x['v'] as List).length);
    final total = seriesVideos + other;
    final cappedCount = series.where((x) => x['capped'] == true).length;
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: p.surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: p.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            '${s['name']}',
            textAlign: TextAlign.right,
            style: TextStyle(
              fontFamily: 'Amiri',
              fontSize: 17,
              fontWeight: FontWeight.w700,
              color: p.text,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            other > 0
                ? '${ar(series.length)} سلسلة (${ar(seriesVideos)} مقطع) · '
                    '${ar(other)} مقطع آخر · الإجمالي ${ar(total)}'
                : '${ar(series.length)} سلسلة · ${ar(seriesVideos)} مقطعًا'
                    '${cappedCount > 0 ? ' · ${ar(cappedCount)} سلاسل معروض منها أول ١٠٠ مقطع فقط (حدّ يوتيوب)' : ''}',
            textAlign: TextAlign.right,
            style: TextStyle(fontSize: 11.5, color: p.muted, height: 1.6),
          ),
          const SizedBox(height: 6),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: [
              for (final x in series)
                GestureDetector(
                  onTap: () => Navigator.of(context).push(MaterialPageRoute<void>(
                    builder: (_) => SiteSheikhSeriesScreen(
                      title: '${x['t']}',
                      videos: (x['v'] as List).cast<Map<String, dynamic>>(),
                    ),
                  )),
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
                    decoration: BoxDecoration(
                      color: p.surfaceAlt,
                      borderRadius: BorderRadius.circular(9),
                      border: Border.all(color: p.border),
                    ),
                    child: Text(
                      '${x['t']} (${x['capped'] == true ? '١٠٠+' : ar((x['v'] as List).length)})',
                      style: TextStyle(fontSize: 11.5, color: p.text),
                    ),
                  ),
                ),
              GestureDetector(
                onTap: () => Navigator.of(context).push(MaterialPageRoute<void>(
                  builder: (_) => SiteSheikhSeriesScreen(
                    title: 'فيديوهات أخرى — ${s['name']}',
                    videos: (s['other'] as List).cast<Map<String, dynamic>>(),
                  ),
                )),
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
                  decoration: BoxDecoration(
                    color: p.gold.withValues(alpha: 0.16),
                    borderRadius: BorderRadius.circular(9),
                    border: Border.all(color: p.gold),
                  ),
                  child: Text(
                    'فيديوهات أخرى (${ar(other)})',
                    style: TextStyle(fontSize: 11.5, color: p.goldInk),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  /// شيخ عنده مقاطع مفردة (مفيش سلاسل في بيانات الموقع).
  Widget _videoSheikhCard(MaabPalette p, String name) {
    final list = _videos.where((v) => v['a'] == name).toList();
    final groups = <String>{for (final v in list) '${v['g']}'}.length;
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: p.surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: p.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            name,
            textAlign: TextAlign.right,
            style: TextStyle(
                fontFamily: 'Amiri',
                fontSize: 17,
                fontWeight: FontWeight.w700,
                color: p.text),
          ),
          const SizedBox(height: 2),
          Text(
            '${ar(list.length)} مقطعًا في ${ar(groups)} سلسلة',
            textAlign: TextAlign.right,
            style: TextStyle(fontSize: 11.5, color: p.muted, height: 1.6),
          ),
          const SizedBox(height: 6),
          Align(
            alignment: Alignment.centerRight,
            child: GestureDetector(
              onTap: () => Navigator.of(context).push(MaterialPageRoute<void>(
                builder: (_) => SiteSheikhSeriesScreen(
                  title: name,
                  videos: list,
                ),
              )),
              child: Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
                decoration: BoxDecoration(
                  color: p.gold.withValues(alpha: 0.16),
                  borderRadius: BorderRadius.circular(9),
                  border: Border.all(color: p.gold),
                ),
                child: Text('كل المقاطع (${ar(list.length)})',
                    style: TextStyle(fontSize: 11.5, color: p.goldInk)),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _videoRow(MaabPalette p, Map<String, dynamic> v) => GestureDetector(
        onTap: () => Navigator.of(context).push(MaterialPageRoute<void>(
          builder: (_) => SiteSheikhVideoScreen(
            videoId: '${v['v']}',
            title: '${v['t']}',
          ),
        )),
        child: Container(
          margin: const EdgeInsets.only(bottom: 8),
          padding: const EdgeInsets.all(11),
          decoration: BoxDecoration(
            color: p.surface,
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: p.border),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                '${v['t']}',
                textAlign: TextAlign.right,
                style: TextStyle(
                    fontFamily: 'Amiri', fontSize: 14.5, color: p.text, height: 1.6),
              ),
              if ('${v['a']}'.isNotEmpty)
                Padding(
                  padding: const EdgeInsets.only(top: 3),
                  child: Text('${v['a']}',
                      textAlign: TextAlign.right,
                      style: TextStyle(fontSize: 11, color: p.muted)),
                ),
            ],
          ),
        ),
      );
}

/// كل مقاطع سلسلة واحدة.
class SiteSheikhSeriesScreen extends StatelessWidget {
  const SiteSheikhSeriesScreen(
      {super.key, required this.title, required this.videos});
  final String title;
  final List<Map<String, dynamic>> videos;

  @override
  Widget build(BuildContext context) {
    final p = MaabTheme.paletteOf(context);
    return Scaffold(
      appBar: MaabGreenAppBar(title: title),
      body: Stack(
        children: [
          const SitePageBackdrop(),
          ListView(
            padding: const EdgeInsets.fromLTRB(14, 10, 14, 24),
            children: [
              Text(
                '${ar(videos.length)} مقطع · تُعرض المقاطع من يوتيوب نفسه '
                '(مشغّل يوتيوب الرسمي) من قناة الشيخ.',
                textAlign: TextAlign.right,
                style: TextStyle(fontSize: 11.5, color: p.muted, height: 1.6),
              ),
              const SizedBox(height: 8),
              for (final v in videos)
                GestureDetector(
                  onTap: () => Navigator.of(context).push(MaterialPageRoute<void>(
                    builder: (_) => SiteSheikhVideoScreen(
                      videoId: '${v['v']}',
                      title: '${v['t']}',
                    ),
                  )),
                  child: Container(
                    margin: const EdgeInsets.only(bottom: 8),
                    padding: const EdgeInsets.all(11),
                    decoration: BoxDecoration(
                      color: p.surface,
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: p.border),
                    ),
                    child: Text(
                      '${v['t']}',
                      textAlign: TextAlign.right,
                      style: TextStyle(
                          fontFamily: 'Amiri',
                          fontSize: 14.5,
                          color: p.text,
                          height: 1.6),
                    ),
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

/// مشغّل مقطع واحد — مشغّل يوتيوب الرسمي.
class SiteSheikhVideoScreen extends StatefulWidget {
  const SiteSheikhVideoScreen(
      {super.key, required this.videoId, required this.title});
  final String videoId;
  final String title;

  @override
  State<SiteSheikhVideoScreen> createState() => _SiteSheikhVideoScreenState();
}

class _SiteSheikhVideoScreenState extends State<SiteSheikhVideoScreen> {
  late final YoutubePlayerController _c = YoutubePlayerController.fromVideoId(
    videoId: widget.videoId,
    autoPlay: true,
    params: const YoutubePlayerParams(
      showControls: true,
      showFullscreenButton: true,
      interfaceLanguage: 'ar',
      captionLanguage: 'ar',
      strictRelatedVideos: true,
    ),
  );

  @override
  void dispose() {
    _c.close();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final p = MaabTheme.paletteOf(context);
    return Scaffold(
      appBar: const MaabGreenAppBar(title: 'درس'),
      body: ListView(
        children: [
          YoutubePlayer(controller: _c),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 24),
            child: Text(
              widget.title,
              textAlign: TextAlign.right,
              style: TextStyle(
                  fontFamily: 'Amiri', fontSize: 16, color: p.text, height: 1.7),
            ),
          ),
        ],
      ),
    );
  }
}
