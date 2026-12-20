// ignore_for_file: unused_field
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'dart:convert';
import 'dart:io';

import 'package:http/http.dart' as http;
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

import '../../core/format.dart';
import '../../data/models.dart';
import '../../data/quran_repo.dart';
import '../../data/reciters_repo.dart';
import '../../data/egypt_reciters.dart';
import '../../theme/maab_theme.dart';
import '../home/site_hero.dart';
import '../more/site_page.dart';

/// «صانع فيديو القرآن» بنفس صفحة الموقع: نفس الخيارات ونفس الكلمات.
/// التصدير بيتم على أندرويد بمُرمِّز الجهاز نفسه (MediaCodec + MediaMuxer)
/// عن طريق قناة rashad/videomaker — مفيش أي مكتبة خارجية.
class SiteVideoMakerScreen extends StatefulWidget {
  const SiteVideoMakerScreen({super.key});

  @override
  State<SiteVideoMakerScreen> createState() => _SiteVideoMakerScreenState();
}

class _SiteVideoMakerScreenState extends State<SiteVideoMakerScreen> {
  static const _channel = MethodChannel('rashad/videomaker');

  static const _sizes = <String, List<int>>{
    '9:16 ستوري / ريلز / تيك توك (540×960)': [540, 960],
    '9:16 جودة أعلى (720×1280)': [720, 1280],
    '9:16 فل إتش دي (1080×1920)': [1080, 1920],
    '9:18 شاشة موبايل طويلة (540×1080)': [540, 1080],
    '9:19.5 آيفون / أندرويد حديث (540×1170)': [540, 1170],
  };

  static const _fonts = <String>[
    '1. خط النسخ (أميري)',
    '2. خط الرقعة (عارف رقعة)',
    '6. الخط الكوفي (ريم كوفي)',
    '31. الرقعة الحديث (رقّاص)',
  ];

  static const _fx = <String>[
    'ظهور تدريجي (افتراضي)',
    'بدون حركة',
    'صعود من الأسفل',
    'نزول من الأعلى',
    'دخول من اليمين',
    'دخول من اليسار',
    'تكبير تدريجي',
    'تصغير تدريجي',
  ];

  int _surah = 1;
  int _from = 1;
  int _to = 7;
  String _size = _sizes.keys.first;
  String _font = _fonts.first;
  String _fxLabel = _fx.first;
  String _reciterKey = '';
  List<Map<String, dynamic>> _scenes = const [];
  int _sceneIdx = -1;
  double _opacity = 0.55;
  String _audioLabel = '— بدون صوت (صامت) —';
  String? _audioUrl;
  double _progress = 0;
  int _expectedUs = 0;
  String? _lastPath;
  String _text = '';
  bool _custom = false;
  bool _frame = true;
  double _fontScale = 1;
  int _colorIndex = 0;
  bool _busy = false;

  static const _colors = <String, int>{
    'أبيض': 0xFFFFFFFF,
    'ذهبي': 0xFFBFC8D3,
    'كريمي': 0xFFF5F7FA,
    'كحلي': 0xFF263D58,
  };

  @override
  void initState() {
    super.initState();
    _channel.setMethodCallHandler((call) async {
      if (call.method == 'progress' && mounted) {
        final m = (call.arguments as Map).cast<String, Object?>();
        setState(() {
          _progress = ((m['fraction'] as num?) ?? 0).toDouble();
          _expectedUs = ((m['totalUs'] as num?) ?? 0).toInt();
        });
      }
      return null;
    });
    RecitersRepo.i.load().then((_) {
      if (mounted) setState(() {});
    }).catchError((Object _) {});
    EgyptReciters.i.load().then((_) {
      if (mounted) setState(() {});
    }).catchError((Object _) {});
    final s = QuranRepo.i.surah(1);
    _from = 1;
    _to = s.ayahs.length;
    rootBundle.loadString('assets/data/nature.json').then((raw) {
      final list = (jsonDecode(raw) as List).cast<Map<String, dynamic>>();
      if (!mounted) return;
      setState(() => _scenes = list.where((e) => e['g'] == 'مناظر عامة').toList());
    }).catchError((Object _) {});
  }

  /// كل قارئ في التطبيق عنده ملف فعلي للسورة المختارة — غيره مش بيتعرض.
  /// (كده مفيش اختيار بينتج فيديو صامت من غير ما المستخدم يعرف.)
  /// شروط إعادة الاستخدام: مصادر mp3quran ترخيصها بيسمح بإعادة الاستخدام،
  /// وعناصر archive.org اللي عليها ترخيص معلن. الباقي (٨٧٢ عنصر من ٨٨٠
  /// في المدرسة المصرية مالهمش ترخيص معلن) بيفضل سماعه في التطبيق زي ما هو،
  /// لكنه مش بيدخل قائمة التصدير.
  static const Set<String> _licensedArchiveItems = <String>{
    '20230913_20230913_0208', // عبد الباسط عبد الصمد — Public Domain Mark
    '20230915_20230915_1734', // عبد الفتاح الشعشاعي — Public Domain Mark
    '20230915_20230915_1740', // محمود علي شميس — Public Domain Mark
    '20240312_20240312_0306', // محمد عبد الوهاب الطنطاوي — Public Domain Mark
    '2025-09-26_20250926', // محمد الهلباوي — CC BY-ND 4.0
    'Tilawat-Sheikh-Abdul-Azim-Zaher-From-Egypt-Radio-Studio-Part2', // زاهر — CC BY-NC-ND 4.0
    'Tilawat-Sheikh-Ahmed-Suleiman-Al-Saadani-From-Egypt-Radio-Studio-Part2', // السعدني — CC BY-NC-ND 4.0
    'httpsarchive.orgdetailsahmed_shaker638_20250226', // أحمد نعينع — Public Domain Mark
  };

  static bool _exportable(String url) {
    final uri = Uri.tryParse(url);
    if (uri == null) return false;
    if (uri.host.endsWith('mp3quran.net')) return true;
    if (uri.host.endsWith('archive.org')) {
      final seg = uri.pathSegments;
      return seg.length >= 2 &&
          seg[0] == 'download' &&
          _licensedArchiveItems.contains(seg[1]);
    }
    return false;
  }

  /// اسم السورة من غير تشكيل ولا همزات، وبنفس الحروف اللي بتتكتب بيها.
  static String _bare(String s) => s
      .replaceAll(RegExp(r'[\u064B-\u0652\u0670\u06D6-\u06ED\u0640]'), '')
      .replaceAll(RegExp('[أإآ]'), 'ا')
      .replaceAll('ى', 'ي')
      .replaceAll('ة', 'ه');

  /// رقم السورة اللي العنوان بيسمّيها بصيغة «سورة كذا». لو العنوان سمّى
  /// أكتر من سورة (تسجيل مجمّع زي «سورة المائدة … وما تيسر من سورة البقرة»)
  /// بيرجع ٠، فالتسجيلات المجمّعة مش بتدخل التصدير.
  static int _titleSurah(String title) {
    final cached = _titleSurahCache[title];
    if (cached != null) return cached;
    final b = _bare(title);
    var found = 0;
    for (var i = 0; i < EgyptTrack.surahList.length; i++) {
      final words = _bare(EgyptTrack.surahList[i])
          .split(RegExp(r'\s+'))
          .map(RegExp.escape)
          .join(r'\s+');
      final re =
          RegExp('(?:^|[^\\u0621-\\u064A]|و)سوره\\s+$words(?:[^\\u0621-\\u064A]|\$)');
      if (!re.hasMatch(b)) continue;
      if (found != 0 && found != i + 1) {
        _titleSurahCache[title] = 0;
        return 0;
      }
      found = i + 1;
    }
    _titleSurahCache[title] = found;
    return found;
  }

  static final Map<String, int> _titleSurahCache = <String, int>{};

  /// (المصادر، عدد تلاوات mp3quran، عدد تلاوات المدرسة المصرية المرخّصة)
  (List<(String, String)>, int, int) _audioSources() {
    final out = <(String, String)>[];
    var mp3 = 0;
    var eg = 0;
    for (final r in RecitersRepo.i.list) {
      if (!r.streamable || !r.hasSurah(_surah)) continue;
      final url = r.urlFor(_surah);
      if (!_exportable(url)) continue;
      final label = r.riwaya.isEmpty ? r.name : '${r.name} — ${r.riwaya}';
      out.add((label, url));
      mp3++;
    }
    for (final r in EgyptReciters.i.list) {
      for (final t in r.tracks) {
        if (t.surahNo != _surah || t.partial) continue;
        // لازم العنوان كمان يسمّي السورة نفسها: عناوين الأرشيف مليانة
        // تسجيلات مجمّعة وأسماء علماء زي «محمد» و«يونس» اللي هي أسماء سور،
        // فالاتنين لازم يتفقوا قبل ما المصدر يدخل التصدير.
        if (_titleSurah(t.title) != _surah) continue;
        if (!_exportable(t.url)) continue;
        final label = t.details.isEmpty
            ? '${r.name} — ${t.title}'
            : '${r.name} — ${t.details}';
        out.add((label, t.url));
        eg++;
      }
    }
    return (out, mp3, eg);
  }

  String get _body {
    if (_custom) return _text;
    final s = QuranRepo.i.surah(_surah);
    final a = _from.clamp(1, s.ayahs.length);
    final b = _to.clamp(a, s.ayahs.length);
    return [
      for (var i = a; i <= b; i++) '${s.ayahs[i - 1].text} ﴿${ar(i)}﴾',
    ].join(' ');
  }

  Future<void> _make() async {
    final body = _body.trim();
    if (body.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('اكتب النص أو اختر آيات أولًا.')),
      );
      return;
    }
    setState(() {
      _busy = true;
      _progress = 0;
      _lastPath = null;
    });
    final size = _sizes[_size]!;
    String? audioPath;
    if (_audioUrl != null) {
      try {
        audioPath = await _audioFile(_audioUrl!);
      } catch (e) {
        if (!mounted) return;
        setState(() => _busy = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('تعذّر تنزيل التلاوة: $e')),
        );
        return;
      }
    }
    String? scenePath;
    if (_sceneIdx >= 0 && _sceneIdx < _scenes.length) {
      try {
        scenePath = await _sceneFile(_scenes[_sceneIdx]);
      } on PlatformException catch (e) {
      if (!mounted) return;
      setState(() => _busy = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          duration: const Duration(seconds: 10),
          content: Text('فشل إنشاء الفيديو: ${e.message ?? e.code}'),
        ),
      );
    } catch (e) {
        if (!mounted) return;
        setState(() => _busy = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('تعذّر تنزيل صورة الخلفية: $e')),
        );
        return;
      }
    }
    try {
      final path = await _channel.invokeMethod<String>('make', {
        'width': size[0],
        'height': size[1],
        'text': body,
        'fontScale': _fontScale,
        'color': _colors.values.elementAt(_colorIndex),
        'goldFrame': _frame,
        'effect': _fx.indexOf(_fxLabel),
        'header': 'رشاد',
        'footer': '',
        'scene': scenePath,
        'opacity': _opacity,
        'audio': audioPath,
        'audioStartUs': 0,
        'credit': scenePath == null
            ? ''
            : '${_scenes[_sceneIdx]['title']} — ${_scenes[_sceneIdx]['by']} — '
                '${_scenes[_sceneIdx]['lic']} (Wikimedia Commons)',
      });
      if (!mounted) return;
      setState(() {
        _busy = false;
        _lastPath = path;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('تم حفظ الفيديو: $path')),
      );
    } on MissingPluginException {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('المُرمِّز مش متاح في النسخة دي من التطبيق بعد.'),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('تعذّر إنشاء الفيديو: $e')),
      );
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = MaabTheme.paletteOf(context);
    final surahs = QuranRepo.i.surahs;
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
                      const SiteCrumbs(current: 'صانع فيديو القرآن'),
                      const SiteSecTitle('صانع فيديو القرآن'),
                      const SiteNoticeCard(
                        'اختر مصدر الخلفية: صورة أو فيديو من جهازك (تملك حق '
                        'استخدامه)، اختر السورة والآيات والخط، ثم اضغط «إنشاء». '
                        'يتم كل شيء داخل جهازك ولا يُرفع ملفك لأي خادم.',
                      ),
                      const SiteGroupTitle('السورة والآيات'),
                      _surahPicker(p, surahs),
                      const SizedBox(height: 8),
                      Row(
                        children: [
                          Expanded(child: _numField(p, 'من آية', _from, (v) => _from = v)),
                          const SizedBox(width: 8),
                          Expanded(child: _numField(p, 'إلى آية', _to, (v) => _to = v)),
                        ],
                      ),
                      const SiteGroupTitle('النص'),
                      _switchRow(p, 'نص أكتبه بنفسي', _custom, (v) {
                        setState(() => _custom = v);
                      }),
                      if (_custom)
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                          decoration: BoxDecoration(
                            color: p.surface,
                            borderRadius: BorderRadius.circular(10),
                            border: Border.all(color: p.border),
                          ),
                          child: TextField(
                            maxLines: 4,
                            onChanged: (v) => _text = v,
                            style: TextStyle(
                              fontFamily: MaabFonts.ui,
                              fontSize: 14,
                              color: p.text,
                            ),
                            decoration: const InputDecoration(
                              isCollapsed: true,
                              filled: false,
                              border: InputBorder.none,
                            ),
                          ),
                        ),
                      const SiteGroupTitle('الخط واللون'),
                      _picker(p, _font, _fonts, (v) => setState(() => _font = v)),
                      const SizedBox(height: 8),
                      Wrap(
                        spacing: 6,
                        children: [
                          for (var i = 0; i < _colors.length; i++)
                            GestureDetector(
                              onTap: () => setState(() => _colorIndex = i),
                              child: Container(
                                height: 40,
                                padding: const EdgeInsets.symmetric(horizontal: 12),
                                alignment: Alignment.center,
                                decoration: BoxDecoration(
                                  color: _colorIndex == i
                                      ? (p.isDark
                                          ? const Color(0xFFBFC8D3)
                                          : const Color(0xFF263D58))
                                      : p.surface,
                                  borderRadius: BorderRadius.circular(12),
                                  border: Border.all(
                                    color: _colorIndex == i
                                        ? const Color(0xFFBFC8D3)
                                        : p.border,
                                  ),
                                ),
                                child: Text(
                                  _colors.keys.elementAt(i),
                                  style: TextStyle(
                                    fontFamily: MaabFonts.ui,
                                    fontSize: 13,
                                    color: _colorIndex == i
                                        ? (p.isDark
                                            ? const Color(0xFF101C2C)
                                            : Colors.white)
                                        : p.text,
                                  ),
                                ),
                              ),
                            ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      _sliderRow(p, 'حجم الخط', _fontScale, 0.7, 1.6,
                          (v) => setState(() => _fontScale = v)),
                      const SiteGroupTitle('الحركة'),
                      _picker(p, _fxLabel, _fx, (v) => setState(() => _fxLabel = v)),
                      _sceneSection(p),
                      _audioSection(p),
                      const SiteGroupTitle('المقاس'),
                      _picker(p, _size, _sizes.keys.toList(),
                          (v) => setState(() => _size = v)),
                      const SizedBox(height: 8),
                      _switchRow(p, 'الإطار الذهبي حول الفيديو', _frame,
                          (v) => setState(() => _frame = v)),
                      const SizedBox(height: 14),
                      GestureDetector(
                        onTap: _busy ? null : _make,
                        child: Container(
                          height: 52,
                          alignment: Alignment.center,
                          decoration: BoxDecoration(
                            color: p.isDark
                                ? const Color(0xFFBFC8D3)
                                : const Color(0xFF263D58),
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(color: const Color(0xFFBFC8D3)),
                          ),
                          child: Text(
                            _busy
                                ? 'بننشئ… ${(_progress * 100).round()}٪'
                                : 'إنشاء الفيديو',
                            style: TextStyle(
                              fontFamily: MaabFonts.heading,
                              fontSize: 16,
                              fontWeight: FontWeight.w700,
                              color: p.isDark
                                  ? const Color(0xFF101C2C)
                                  : Colors.white,
                            ),
                          ),
                        ),
                      ),
                      if (_busy) ...[
                        const SizedBox(height: 8),
                        ClipRRect(
                          borderRadius: BorderRadius.circular(6),
                          child: LinearProgressIndicator(
                            value: _progress == 0 ? null : _progress,
                            minHeight: 6,
                            backgroundColor: p.border,
                          ),
                        ),
                      ],
                      if (_lastPath != null) ...[
                        const SizedBox(height: 12),
                        Container(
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
                                'الفيديو محفوظ في:',
                                style: TextStyle(
                                    fontSize: 12.5, color: p.muted),
                              ),
                              const SizedBox(height: 4),
                              SelectableText(
                                _lastPath!,
                                textAlign: TextAlign.right,
                                style: TextStyle(
                                    fontSize: 11.5, color: p.text),
                              ),
                              const SizedBox(height: 8),
                              Align(
                                alignment: Alignment.centerLeft,
                                child: TextButton.icon(
                                  onPressed: () => SharePlus.instance.share(
                                    ShareParams(
                                      files: [XFile(_lastPath!)],
                                      text: 'فيديو من رشاد',
                                    ),
                                  ),
                                  icon: const Icon(Icons.ios_share, size: 18),
                                  label: const Text('مشاركة / فتح الملف'),
                                ),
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

  Widget _surahPicker(MaabPalette p, List<Surah> surahs) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 12),
        decoration: BoxDecoration(
          color: p.surface,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: p.border),
        ),
        child: DropdownButtonHideUnderline(
          child: DropdownButton<int>(
            value: _surah,
            isExpanded: true,
            dropdownColor: p.surface,
            style: TextStyle(
              fontFamily: MaabFonts.ui,
              fontSize: 13.33,
              color: p.text,
            ),
            items: [
              for (final s in surahs)
                DropdownMenuItem<int>(
                  value: s.n,
                  child: Text('${ar(s.n)}. ${s.name}'),
                ),
            ],
            onChanged: (v) {
              if (v == null) return;
              setState(() {
                _surah = v;
                _from = 1;
                _to = QuranRepo.i.surah(v).ayahs.length;
              });
            },
          ),
        ),
      );

  Widget _picker(MaabPalette p, String value, List<String> items,
          ValueChanged<String> onPick) =>
      Container(
        padding: const EdgeInsets.symmetric(horizontal: 12),
        decoration: BoxDecoration(
          color: p.surface,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: p.border),
        ),
        child: DropdownButtonHideUnderline(
          child: DropdownButton<String>(
            value: value,
            isExpanded: true,
            dropdownColor: p.surface,
            style: TextStyle(
              fontFamily: MaabFonts.ui,
              fontSize: 13.33,
              color: p.text,
            ),
            items: [
              for (final i in items)
                DropdownMenuItem<String>(value: i, child: Text(i)),
            ],
            onChanged: (v) {
              if (v != null) onPick(v);
            },
          ),
        ),
      );

  String _dur(int us) {
    final s = (us / 1000000).round();
    final m = s ~/ 60;
    final r = s % 60;
    return m == 0 ? '${ar(r)} ثانية' : '${ar(m)}:${r.toString().padLeft(2, '0')} دقيقة';
  }

  Future<String> _audioFile(String url) async {
    final dir = await getTemporaryDirectory();
    final name = 'audio_${url.hashCode}.mp3';
    final f = File('${dir.path}/$name');
    if (await f.exists() && await f.length() > 50000) return f.path;
    final r = await http.get(Uri.parse(url));
    if (r.statusCode != 200 || r.bodyBytes.length < 50000) {
      throw 'رمز ${r.statusCode}';
    }
    await f.writeAsBytes(r.bodyBytes);
    return f.path;
  }

  Widget _audioSection(MaabPalette p) {
    final (sources, mp3Count, egCount) = _audioSources();
    final labels = <String>['— بدون صوت (صامت) —', for (final s in sources) s.$1];
    if (!labels.contains(_audioLabel)) {
      _audioLabel = labels.first;
      _audioUrl = null;
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SiteGroupTitle('الصوت'),
        _picker(p, _audioLabel, labels, (v) async {
          final i = labels.indexOf(v);
          setState(() {
            _audioLabel = v;
            _audioUrl = i <= 0 ? null : sources[i - 1].$2;
            _expectedUs = 0;
          });
          if (_audioUrl == null) return;
          try {
            final path = await _audioFile(_audioUrl!);
            final us = await _channel.invokeMethod<int>('probe', {'path': path});
            if (!mounted) return;
            setState(() => _expectedUs = us ?? 0);
          } catch (_) {}
        }),
        const SizedBox(height: 6),
        Text(
          sources.isEmpty
              ? 'مفيش مصدر متاح للتصدير للسورة دي.'
              : '${ar(sources.length)} مصدرًا متاحًا للتصدير لسورة '
                  '${QuranRepo.i.surah(_surah).name}'
                  '${egCount == 0 ? ' (تلاوات mp3quran)' : ' (mp3quran ${ar(mp3Count)} · المدرسة المصرية ${ar(egCount)})'}',
          textAlign: TextAlign.right,
          style: TextStyle(fontSize: 11, color: p.muted),
        ),
        if (_expectedUs > 0) ...[
          const SizedBox(height: 4),
          Text(
            'المدة المتوقعة: ${_dur(_expectedUs)}'
            '${_expectedUs > 60000000 ? ' — دي تلاوة طويلة، الإنشاء هياخد وقت' : ''}',
            textAlign: TextAlign.right,
            style: TextStyle(
              fontSize: 11.5,
              color: _expectedUs > 60000000 ? const Color(0xFFB07A2A) : p.muted,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ],
    );
  }

  Future<String> _sceneFile(Map<String, dynamic> scene) async {
    final dir = await getTemporaryDirectory();
    final name = 'scene_${scene['n']}.jpg';
    final f = File('${dir.path}/$name');
    if (await f.exists() && await f.length() > 20000) return f.path;
    final r = await http.get(Uri.parse(scene['src'] as String));
    if (r.statusCode != 200 || r.bodyBytes.length < 20000) {
      throw 'رمز ${r.statusCode}';
    }
    await f.writeAsBytes(r.bodyBytes);
    return f.path;
  }

  Widget _sceneSection(MaabPalette p) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const SiteGroupTitle('الخلفية'),
          SizedBox(
            height: 96,
            child: ListView(
              scrollDirection: Axis.horizontal,
              children: [
                _sceneTile(p, -1, '— بدون —'),
                for (var i = 0; i < _scenes.length; i++)
                  _sceneTile(p, i, 'مناظر عامة ${ar(i + 1)}'),
              ],
            ),
          ),
          if (_sceneIdx >= 0 && _sceneIdx < _scenes.length)
            Padding(
              padding: const EdgeInsets.only(top: 6),
              child: Text(
                '${_scenes[_sceneIdx]['title']} — ${_scenes[_sceneIdx]['by']} — '
                '${_scenes[_sceneIdx]['lic']}',
                textAlign: TextAlign.right,
                style: TextStyle(fontSize: 11, color: p.muted, height: 1.5),
              ),
            ),
          const SizedBox(height: 8),
          _sliderRow(p, 'شفافية الخلفية', _opacity, 0, 1,
              (v) => setState(() => _opacity = v)),
        ],
      );

  Widget _sceneTile(MaabPalette p, int idx, String label) => Padding(
        padding: const EdgeInsets.only(left: 6),
        child: GestureDetector(
          onTap: () => setState(() => _sceneIdx = idx),
          child: Container(
            width: 104,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: _sceneIdx == idx ? const Color(0xFF263D58) : p.surface,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: _sceneIdx == idx ? const Color(0xFFBFC8D3) : p.border,
              ),
            ),
            child: Text(
              label,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontFamily: MaabFonts.ui,
                fontSize: 11.5,
                color: _sceneIdx == idx ? Colors.white : p.text,
              ),
            ),
          ),
        ),
      );

  Widget _numField(MaabPalette p, String hint, int value, ValueChanged<int> onSet) =>
      Container(
        padding: const EdgeInsets.symmetric(horizontal: 12),
        decoration: BoxDecoration(
          color: p.surface,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: p.border),
        ),
        child: TextFormField(
          initialValue: '$value',
          keyboardType: TextInputType.number,
          style: TextStyle(
            fontFamily: MaabFonts.ui,
            fontSize: 13.33,
            color: p.text,
          ),
          decoration: InputDecoration(
            isCollapsed: true,
            filled: false,
            border: InputBorder.none,
            enabledBorder: InputBorder.none,
            focusedBorder: InputBorder.none,
            contentPadding: const EdgeInsets.symmetric(vertical: 12),
            hintText: hint,
            hintStyle: TextStyle(color: p.muted),
          ),
          onChanged: (v) => onSet(int.tryParse(v) ?? value),
        ),
      );

  Widget _sliderRow(MaabPalette p, String label, double value, double min,
          double max, ValueChanged<double> onChanged) =>
      Container(
        margin: const EdgeInsets.only(bottom: 8),
        padding: const EdgeInsets.fromLTRB(14, 8, 14, 4),
        decoration: BoxDecoration(
          color: p.surface,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: p.border),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              label,
              style: TextStyle(
                fontFamily: MaabFonts.ui,
                fontSize: 13.5,
                color: p.text,
              ),
            ),
            Slider(
              value: value,
              min: min,
              max: max,
              activeColor: p.goldInk,
              onChanged: onChanged,
            ),
          ],
        ),
      );

  Widget _switchRow(MaabPalette p, String label, bool value,
          ValueChanged<bool> onChanged) =>
      Container(
        margin: const EdgeInsets.only(bottom: 8),
        padding: const EdgeInsets.symmetric(horizontal: 8),
        decoration: BoxDecoration(
          color: p.surface,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: p.border),
        ),
        child: Material(
          color: Colors.transparent,
          child: SwitchListTile(
            value: value,
            onChanged: (v) => setState(() => onChanged(v)),
            activeThumbColor: p.goldInk,
            title: Text(
              label,
              style: TextStyle(
                fontFamily: MaabFonts.ui,
                fontSize: 13.5,
                color: p.text,
              ),
            ),
          ),
        ),
      );
}
