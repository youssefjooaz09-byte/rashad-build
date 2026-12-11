import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:path_provider/path_provider.dart';
import '../../theme/maab_states.dart';
import '../../theme/maab_widgets.dart';


/// كل اللي التطبيق بيحمّله على الجهاز، مجمّع بمجلداته، ومساحة كل واحد،
/// وزر مسح لكل قسم بعد تأكيد.
class StorageScreen extends StatefulWidget {
  const StorageScreen({super.key});

  @override
  State<StorageScreen> createState() => _StorageScreenState();
}

class _StorageSection {
  _StorageSection({
    required this.folder,
    required this.title,
    required this.hint,
    this.files = const [],
    this.bytes = 0,
  });

  final String folder;
  final String title;
  final String hint;
  final List<({String name, int bytes})> files;
  final int bytes;
}

class _StorageScreenState extends State<StorageScreen> {
  List<_StorageSection> _sections = const [];
  bool _loading = true;
  String? _error;
  Timer? _timer;

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  /// مساحة التطبيق، مع سقف ٦ ثواني عشان الشاشة ما تعلّقش لو التخزين ما ردّش.
  Future<Directory> _docsDir() {
    final done = Completer<Directory>();
    _timer?.cancel();
    _timer = Timer(const Duration(seconds: 6), () {
      if (!done.isCompleted) done.completeError(TimeoutException('storage'));
    });
    getApplicationDocumentsDirectory().then((d) {
      if (!done.isCompleted) done.complete(d);
    }, onError: (Object e, StackTrace st) {
      if (!done.isCompleted) done.completeError(e, st);
    });
    return done.future;
  }

  static const _specs = <({String folder, String title, String hint})>[
    (folder: 'books', title: 'الكتب المحمّلة', hint: 'كتب PDF اتحمّلت لما فتحتها، وتشتغل من غير نت.'),
    (folder: 'recordings', title: 'تسجيلاتك', hint: 'تلاوات سجّلتها بالميكروفون.'),
    (folder: 'audio_downloads', title: 'تلاوات محمّلة', hint: 'سور نزّلتها للسماع من غير إنترنت.'),
    (folder: 'ayah_audio', title: 'صوت الآيات', hint: 'ملفات آية-بآية محفوظة للتشغيل المتزامن (بحد أقصى ٣٥٠ م.ب).'),
    (folder: 'ayah_timing', title: 'توقيتات الآيات', hint: 'ملفات توقيت صغيرة محفوظة بعد أول تشغيل لكل سورة.'),
  ];

  @override
  void initState() {
    super.initState();
    _scan();
  }

  Future<void> _scan() async {
    if (mounted) setState(() { _loading = true; _error = null; });
    try {
      await _scanNow();
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = 'مش قادر أقرا مساحة التطبيق على الجهاز. جرّب تاني.';
      });
    }
  }

  Future<void> _scanNow() async {
    final docs = await _docsDir();
    final out = <_StorageSection>[];
    for (final spec in _specs) {
      final dir = Directory('${docs.path}/${spec.folder}');
      final files = <({String name, int bytes})>[];
      if (await dir.exists()) {
        await for (final f in dir.list()) {
          if (f is! File) continue;
          try {
            files.add((name: f.uri.pathSegments.last, bytes: await f.length()));
          } catch (_) {}
        }
      }
      files.sort((a, b) => b.bytes.compareTo(a.bytes));
      out.add(_StorageSection(
        folder: spec.folder,
        title: spec.title,
        hint: spec.hint,
        files: files,
        bytes: files.fold<int>(0, (a, b) => a + b.bytes),
      ));
    }
    if (!mounted) return;
    setState(() {
      _sections = out;
      _loading = false;
    });
  }

  int get _total => _sections.fold<int>(0, (a, s) => a + s.bytes);

  String _mb(int bytes) => '${(bytes / 1048576).toStringAsFixed(1)} م.ب';

  Future<void> _clear(_StorageSection section) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('مسح ${section.title}؟'),
        content: Text('هيتشال ${section.files.length} ملف بحجم ${_mb(section.bytes)}. '
            'لو محتاجهم تاني هتتحمّل من جديد لما تفتحها.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('إلغاء')),
          FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('امسح')),
        ],
      ),
    );
    if (ok != true) return;
    final docs = await _docsDir();
    final dir = Directory('${docs.path}/${section.folder}');
    if (await dir.exists()) {
      await for (final f in dir.list()) {
        if (f is File) {
          try {
            await f.delete();
          } catch (_) {}
        }
      }
    }
    await _scan();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      appBar: MaabGreenAppBar(title: 'التحميل والمساحة'),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _error != null
              ? MaabStateView.retry(
                  title: 'مش قادر أقرا مساحة التطبيق',
                  message: _error!,
                  onRetry: _scan,
                )
              : ListView(
              padding: const EdgeInsets.fromLTRB(20, 10, 20, 28),
              children: [
                MaabCard(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('المساحة المستخدمة: ${_mb(_total)}', style: theme.textTheme.titleMedium),
                      const SizedBox(height: 4),
                      Text(
                        'القرآن والتفسير والأحاديث والأذكار كلها جوه التطبيق أصلاً ومش محتاجة تحميل. '
                        'اللي تحت ده اللي اتسجّل على الجهاز بعد الاستخدام.',
                        style: theme.textTheme.labelSmall?.copyWith(height: 1.6),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
                for (final s in _sections) ...[
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(14, 12, 14, 10),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Expanded(
                                child: Text(s.title, style: theme.textTheme.titleMedium),
                              ),
                              Text(_mb(s.bytes), style: theme.textTheme.labelSmall),
                            ],
                          ),
                          const SizedBox(height: 4),
                          Text(s.hint, style: theme.textTheme.labelSmall?.copyWith(height: 1.6)),
                          if (s.files.isNotEmpty) ...[
                            const SizedBox(height: 6),
                            for (final f in s.files.take(6))
                              Padding(
                                padding: const EdgeInsets.symmetric(vertical: 2),
                                child: Row(
                                  children: [
                                    Expanded(
                                      child: Text(
                                        f.name,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: theme.textTheme.bodySmall,
                                      ),
                                    ),
                                    Text(_mb(f.bytes), style: theme.textTheme.labelSmall),
                                  ],
                                ),
                              ),
                            if (s.files.length > 6)
                              Padding(
                                padding: const EdgeInsets.only(top: 2),
                                child: Text('و${s.files.length - 6} ملف كمان',
                                    style: theme.textTheme.labelSmall),
                              ),
                            const SizedBox(height: 6),
                            OutlinedButton.icon(
                              onPressed: () => _clear(s),
                              icon: const Icon(Icons.delete_sweep_rounded, size: 18),
                              label: Text('امسح ${s.title}'),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 10),
                ],
              ],
            ),
    );
  }
}

