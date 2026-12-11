import 'dart:async';

import 'package:flutter/material.dart';
import 'package:speech_to_text/speech_to_text.dart';

import '../../core/app_state.dart';
import '../../core/format.dart';
import '../../core/tasmee.dart';
import '../../data/quran_repo.dart';
import '../../theme/maab_theme.dart';
import '../../theme/maab_widgets.dart';
import '../../theme/app_theme.dart';

/// تسميع الحفظ: the app reads the ayah with the user, hides it, listens while
/// the user recites from memory, and compares what was heard with the real
/// words. The score is kept per ayah so a page of weak ayahs is visible.
class TasmeeScreen extends StatefulWidget {
  const TasmeeScreen({super.key});

  @override
  State<TasmeeScreen> createState() => _TasmeeScreenState();
}

class _TasmeeScreenState extends State<TasmeeScreen> {
  final SpeechToText _speech = SpeechToText();
  int _surah = 1;
  int _ayah = 1;
  bool _showText = true;
  bool _listening = false;
  bool _ready = false;
  String _heard = '';
  RecitationScore? _score;
  String? _message;

  @override
  void initState() {
    super.initState();
    _initSpeech();
  }

  Future<void> _initSpeech() async {
    try {
      final ok = await _speech.initialize(
        onError: (e) {
          if (!mounted) return;
          setState(() {
            _listening = false;
            _message = _arabicError(e.errorMsg);
          });
        },
        onStatus: (s) {
          if (!mounted) return;
          if (s == 'done' || s == 'notListening') setState(() => _listening = false);
        },
      );
      if (mounted) setState(() => _ready = ok);
    } catch (_) {
      if (mounted) setState(() => _ready = false);
    }
  }

  /// رسالة عربية بدل كود الخطأ الإنجليزي اللي بييجي من البلجن.
  static String _arabicError(String code) {
    final c = code.toLowerCase();
    if (c.contains('network')) {
      return 'التعرّف على الكلام محتاج إنترنت على الجهاز ده. تقدر تسمّع لنفسك وتعلّم يدوي من تحت.';
    }
    if (c.contains('permission') || c.contains('audio') || c.contains('busy')) {
      return 'الميكروفون مش متاح. اتأكد من صلاحية الميكروفون وجرّب تاني.';
    }
    if (c.contains('no_match') || c.contains('speech_timeout') || c.contains('nomatch')) {
      return 'مسِعتش كلام واضح — قرّب الميكروفون وسمّع تاني.';
    }
    return 'التعرّف على الكلام وقف ($code). جرّب تاني أو علّم يدوي من تحت.';
  }

  String get _key => '$_surah:$_ayah';

  String get _expected => QuranRepo.i.surah(_surah).ayahs[_ayah - 1].text;

  Future<void> _listen() async {
    if (!_ready) {
      await _initSpeech();
      if (!_ready) {
        if (mounted) setState(() => _message = 'التعرّف على الكلام مش متاح على الجهاز ده. تقدر تسمّع لنفسك وتعلّم Ayah يدويًا.');
        return;
      }
    }
    setState(() {
      _heard = '';
      _score = null;
      _showText = false;
      _listening = true;
      _message = 'اتكلم الآن…';
    });
    // ar_EG الأول، وبعدها ar_SA، وبعدها لغة الجهاز: مش كل جهاز عنده الأولانية.
    final locales = <String>['ar_EG', 'ar_SA'];
    Object? lastError;
    for (final locale in locales) {
      try {
        await _speech.listen(
          localeId: locale,
          listenFor: const Duration(seconds: 45),
          pauseFor: const Duration(seconds: 4),
          onResult: (r) {
            if (!mounted) return;
            setState(() => _heard = r.recognizedWords);
            if (r.finalResult) _finish();
          },
        );
        return;
      } catch (e) {
        lastError = e;
      }
    }
    if (mounted) {
      setState(() {
        _listening = false;
        _message = 'التعرّف على الكلام مش متاح على الجهاز ده. تقدر تسمّع لنفسك وتعلّم يدوي من تحت.';
      });
    }
    debugPrint('tasmee listen failed: $lastError');
  }

  Future<void> _stop() async {
    await _speech.stop();
    if (mounted) setState(() => _listening = false);
    _finish();
  }

  Future<void> _finish() async {
    if (mounted) setState(() => _listening = false);
    if (_heard.trim().isEmpty) {
      if (mounted) setState(() => _message = 'مسِعتش حاجة — جرّب تاني في مكان أهدى.');
      return;
    }
    final score = scoreRecitation(_expected, _heard);
    final state = AppScope.of(context);
    await state.recordTasmee(_key, score.percent);
    if (mounted) {
      setState(() {
        _score = score;
        _message = null;
        _showText = true;
      });
    }
  }

  Future<void> _markManually({required bool correct}) async {
    final state = AppScope.of(context);
    await state.recordTasmee(_key, correct ? 100 : 0);
    if (mounted) setState(() => _message = correct ? 'اتسجلت: تمام' : 'اتسجلت: محتاجة مراجعة');
  }

  @override
  void dispose() {
    _speech.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final p = MaabTheme.paletteOf(context);
    final state = AppScope.of(context);
    final surah = QuranRepo.i.surah(_surah);
    final best = state.tasmeeScore(_key);

    return Scaffold(
      appBar: MaabGreenAppBar(title: 'تسميع الحفظ'),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 28),
        children: [
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(color: p.surfaceAlt, borderRadius: BorderRadius.circular(14)),
            child: Text(
              'اقرأ الآية مرة، وبعدها التطبيق يخفيها ويسمعك وانت بتسمّع من حفظك، ويقارن اللي اتسمع بكلام الآية ويقولك نسبة الصح.',
              style: theme.textTheme.labelSmall?.copyWith(height: 1.7),
            ),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: DropdownButtonFormField<int>(
                  initialValue: _surah,
                  decoration: const InputDecoration(labelText: 'السورة'),
                  items: [
                    for (final s in QuranRepo.i.surahs)
                      DropdownMenuItem(
                        value: s.n,
                        child: Text(s.shortName, style: const TextStyle(fontFamily: AppTheme.quranFont, height: 1.9)),
                      ),
                  ],
                  onChanged: (v) => setState(() {
                    _surah = v ?? _surah;
                    _ayah = 1;
                    _score = null;
                    _heard = '';
                  }),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: DropdownButtonFormField<int>(
                  initialValue: _ayah,
                  decoration: const InputDecoration(labelText: 'الآية'),
                  items: [
                    for (var i = 1; i <= surah.ayahs.length; i++) DropdownMenuItem(value: i, child: Text(ar(i))),
                  ],
                  onChanged: (v) => setState(() {
                    _ayah = v ?? _ayah;
                    _score = null;
                    _heard = '';
                  }),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(color: p.surface, borderRadius: BorderRadius.circular(16)),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Text('${surah.shortName} · آية ${ar(_ayah)}', style: theme.textTheme.labelSmall?.copyWith(fontFamily: AppTheme.quranFont, height: 1.9)),
                    const Spacer(),
                    if (best != null)
                      Text('أفضل نتيجة: ${ar(best)}٪', style: theme.textTheme.labelSmall?.copyWith(color: p.goldInk)),
                  ],
                ),
                const SizedBox(height: 10),
                if (_showText)
                  Text(
                    '$_expected ﴿${ar(_ayah)}﴾',
                    style: theme.textTheme.bodyLarge?.copyWith(fontFamily: 'Amiri', fontSize: 22, height: 2.1),
                  )
                else
                  Center(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      child: Text(
                        _listening ? 'الآية مخفية — سمّع من حفظك' : 'الآية مخفية',
                        style: theme.textTheme.labelSmall?.copyWith(color: p.goldInk),
                      ),
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: FilledButton.icon(
                  onPressed: _listening ? _stop : _listen,
                  icon: Icon(_listening ? Icons.stop_rounded : Icons.mic_rounded),
                  label: Text(_listening ? 'وقف واحسب النتيجة' : 'ابدأ التسميع'),
                ),
              ),
              const SizedBox(width: 10),
              IconButton.filledTonal(
                tooltip: 'اقرأها تاني',
                onPressed: () => setState(() {
                  _showText = true;
                  _score = null;
                  _heard = '';
                }),
                icon: const Icon(Icons.visibility_rounded),
              ),
            ],
          ),
          if (_message != null) ...[
            const SizedBox(height: 8),
            Text(_message!, style: theme.textTheme.labelSmall),
          ],
          if (_heard.isNotEmpty) ...[
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(color: p.surface, borderRadius: BorderRadius.circular(14)),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('اللي اتسمع:', style: theme.textTheme.labelSmall),
                  const SizedBox(height: 6),
                  Text(_heard, style: theme.textTheme.bodyMedium?.copyWith(height: 1.8)),
                ],
              ),
            ),
          ],
          if (_score != null) ...[
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                gradient: LinearGradient(colors: [p.surfaceAlt, p.bg]),
                borderRadius: BorderRadius.circular(18),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('النتيجة: ${ar(_score!.percent)}٪', style: theme.textTheme.titleMedium),
                  const SizedBox(height: 6),
                  Text(_score!.verdict, style: theme.textTheme.bodyMedium),
                  const SizedBox(height: 8),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(8),
                    child: LinearProgressIndicator(value: _score!.ratio, minHeight: 8, backgroundColor: p.text.withValues(alpha: 0.24)),
                  ),
                  if (_score!.missing.isNotEmpty) ...[
                    const SizedBox(height: 10),
                    Text('كلمات ناقصة: ${_score!.missing.take(8).join(' · ')}', style: theme.textTheme.labelSmall?.copyWith(height: 1.7)),
                  ],
                ],
              ),
            ),
          ],
          const SizedBox(height: 14),
          Text('حسبها بنفسك', style: theme.textTheme.titleSmall?.copyWith(color: p.goldInk)),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                child: FilledButton.tonalIcon(
                  onPressed: () => _markManually(correct: true),
                  icon: const Icon(Icons.check_rounded, size: 18),
                  label: const Text('تمام'),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: () => _markManually(correct: false),
                  icon: const Icon(Icons.refresh_rounded, size: 18),
                  label: const Text('مراجعة'),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

