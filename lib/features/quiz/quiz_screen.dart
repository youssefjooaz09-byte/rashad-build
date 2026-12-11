import 'dart:async';
import 'dart:math';

import 'package:flutter/material.dart';

import '../../core/app_state.dart';
import '../../core/format.dart';
import '../../data/content.dart';
import '../../data/quiz_bank.dart';
import '../../theme/maab_theme.dart';
import '../../theme/maab_widgets.dart';

class QuizScreen extends StatefulWidget {
  const QuizScreen({super.key});
  @override
  State<QuizScreen> createState() => _QuizScreenState();
}

class _QuizScreenState extends State<QuizScreen> {
  String? _category;
  List<QuizQ> _questions = const [];
  final Map<String, String> _answers = {};
  int _index = 0;
  bool _finished = false;

  /// مؤقّت السؤال: ٣٠ ثانية، ولما يخلص بنكشف الإجابة الصحيحة.
  static const int _seconds = 30;
  Timer? _tick;
  int _left = _seconds;
  bool _timedOut = false;

  @override
  void initState() {
    super.initState();
    // بنك الأسئلة الكبير بيتحمّل مرة واحدة عند فتح الشاشة (مش في الإقلاع).
    if (!QuizBank.i.tried) {
      QuizBank.i.load().then((_) {
        if (mounted) setState(() {});
      });
    }
  }

  @override
  void dispose() {
    _tick?.cancel();
    super.dispose();
  }

  /// بيجهّز المؤقّت لسؤال جديد. مش بينادي setState لوحده، اللي بينادي هو اللي بيعمله.
  void _armTimer() {
    _tick?.cancel();
    _left = _seconds;
    _timedOut = false;
    _tick = Timer.periodic(const Duration(seconds: 1), (t) {
      if (!mounted) {
        t.cancel();
        return;
      }
      if (_left <= 1) {
        t.cancel();
        setState(() {
          _left = 0;
          _timedOut = true;
        });
      } else {
        setState(() => _left--);
      }
    });
  }

  /// نفس الاختبار من السؤال الأول بمؤقّت جديد، من غير خلط جديد.
  void _restartSame() {
    setState(() {
      _answers.clear();
      _index = 0;
      _finished = false;
      _armTimer();
    });
  }

  /// البنك الكبير لو اتحمّل، وإلا الأسئلة المحرَّرة الصغيرة.
  List<QuizQ> get _pool =>
      QuizBank.i.ready ? QuizBank.i.all : ContentRepo.i.quiz;

  List<String> get _categories =>
      <String>{for (final q in _pool) q.cat}.toList();

  void _start(String? category) {
    final pool = _pool.where((q) => category == null || q.cat == category).toList()..shuffle(Random());
    setState(() {
      _category = category;
      _questions = pool.take(10).toList();
      _answers.clear();
      _index = 0;
      _finished = false;
      _armTimer();
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final p = MaabTheme.paletteOf(context);
    if (_questions.isEmpty) {
      if (!QuizBank.i.tried) {
        return Scaffold(
          appBar: MaabGreenAppBar(title: 'المسابقات الإسلامية'),
          body: const Center(child: CircularProgressIndicator()),
        );
      }
      final tt = theme.textTheme;
      final st = AppScope.of(context);
      final cats = _categories;
      return Scaffold(
        appBar: MaabGreenAppBar(title: 'المسابقات الإسلامية'),
        body: ListView(
          padding: const EdgeInsets.fromLTRB(20, 10, 20, 28),
          children: [
            if (st.quizLastTotal > 0) ...[
              MaabSectionHeader(title: 'جولتك السابقة'),
              MaabCard(
                padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
                child: Row(
                  children: [
                    const MaabIconBox(icon: Icons.emoji_events_rounded),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'نتيجة الجولة ${ar(st.quizLastScore)}/${ar(st.quizLastTotal)}',
                            style: tt.titleMedium?.copyWith(color: p.text),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            _lastLine(st),
                            style: tt.labelSmall?.copyWith(color: p.muted),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    MaabGoldButton(
                      label: 'أعد',
                      icon: Icons.refresh_rounded,
                      onTap: () => _start(st.quizLastCat),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 6),
            ],
            MaabSectionHeader(title: 'مسابقات أخرى'),
            _StartCard(
              icon: Icons.quiz_rounded,
              title: 'اختبار شامل',
              subtitle: 'أسئلة من كل الأبواب',
              onStart: () => _start(null),
            ),
            for (final c in cats) ...[
              const SizedBox(height: 8),
              _StartCard(
                icon: _iconFor(c),
                title: c,
                subtitle: _bestLine(st, c),
                onStart: () => _start(c),
              ),
            ],
            const SizedBox(height: 16),
            Text(
              'المصدر: بنك أسئلة الموقع، مع تخريج الآية أو الحديث في الشرح.',
              style: tt.labelSmall?.copyWith(color: p.muted),
            ),
          ],
        ),
      );
    }

    if (_finished) {
      final score = _questions.where((q) => _answers[q.id] == q.a).length;
      return Scaffold(
        appBar: MaabGreenAppBar(title: 'النتيجة'),
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text('${ar(score)} / ${ar(_questions.length)}',
                    style: theme.textTheme.displaySmall?.copyWith(fontSize: 48, color: p.goldInk)),
                const SizedBox(height: 8),
                Text(score == _questions.length ? 'ما شاء الله، إجابات كاملة' : 'أحسنت، واصل التعلم',
                    style: theme.textTheme.titleMedium),
                const SizedBox(height: 22),
                FilledButton(onPressed: () => _start(_category), child: const Text('إعادة')),
                TextButton(onPressed: () => setState(() => _questions = const []), child: const Text('أبواب أخرى')),
              ],
            ),
          ),
        ),
      );
    }

    final q = _questions[_index];
    final options = [...q.wrong, q.a]..shuffle(Random(q.id.hashCode));
    final picked = _answers[q.id];
    final reveal = picked != null || _timedOut;
    return Scaffold(
      appBar: MaabGreenAppBar(title: 'سؤال ${ar(_index + 1)} من ${ar(_questions.length)}'),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 28),
        children: [
          LinearProgressIndicator(value: (_index + 1) / _questions.length),
          const SizedBox(height: 10),
          Row(
            children: [
              Icon(Icons.timer_outlined, size: 18, color: _timedOut ? p.bad : p.goldInk),
              const SizedBox(width: 6),
              Text(
                _timedOut ? 'انتهى وقت السؤال' : '${ar(_left)} ثانية',
                style: theme.textTheme.labelMedium?.copyWith(
                  color: _timedOut ? p.bad : p.goldInk,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Text(q.q, style: theme.textTheme.titleLarge?.copyWith(fontSize: 19, height: 1.7)),
          const SizedBox(height: 16),
          ...options.map((o) {
            final isCorrect = o == q.a;
            final chosen = picked == o;
            Color? color;
            if (reveal) {
              if (isCorrect) color = p.ok.withValues(alpha: 0.18);
              if (chosen && !isCorrect) color = p.bad.withValues(alpha: 0.18);
            }
            return Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: Material(
                color: color ?? theme.cardTheme.color,
                borderRadius: BorderRadius.circular(14),
                child: InkWell(
                  borderRadius: BorderRadius.circular(14),
                  onTap: reveal
                      ? null
                      : () {
                          setState(() => _answers[q.id] = o);
                          _tick?.cancel();
                        },
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(14, 14, 14, 14),
                    child: Row(
                      children: [
                        Expanded(child: Text(o, style: theme.textTheme.bodyLarge)),
                        if (reveal && isCorrect) Icon(Icons.check_circle_rounded, color: p.ok, size: 20),
                        if (chosen && !isCorrect) Icon(Icons.cancel_rounded, color: p.bad, size: 20),
                      ],
                    ),
                  ),
                ),
              ),
            );
          }),
          if (reveal) ...[
            const SizedBox(height: 8),
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(color: p.gold.withValues(alpha: 0.10), borderRadius: BorderRadius.circular(14)),
              child: Text(q.explain, style: theme.textTheme.bodyMedium?.copyWith(height: 1.9)),
            ),
            const SizedBox(height: 16),
            if (_timedOut)
              FilledButton(
                onPressed: _restartSame,
                child: const Text('إعادة من السؤال الأول'),
              )
            else
              FilledButton(
                onPressed: () {
                  if (_index + 1 >= _questions.length) {
                    final score = _questions.where((x) => _answers[x.id] == x.a).length;
                    AppScope.of(context).recordQuizRound(_category, score, _questions.length);
                    _tick?.cancel();
                    setState(() => _finished = true);
                  } else {
                    setState(() {
                      _index++;
                      _armTimer();
                    });
                  }
                },
                child: Text(_index + 1 >= _questions.length ? 'النتيجة' : 'التالي'),
              ),
          ],
        ],
      ),
    );
  }
}


/// سطر «جولتك السابقة»: الباب، أفضل نتيجة فيه، وعدد الجولات.
String _lastLine(AppState st) {
  final parts = <String>[];
  final cat = st.quizLastCat;
  if (cat != null) {
    parts.add(cat);
    final best = st.quizBestFor(cat);
    if (best > 0) {
      parts.add('أفضل نتيجة ${ar(best)}/${ar(st.quizBestTotalFor(cat))}');
    }
  }
  if (st.quizPlayed > 0) parts.add('${ar(st.quizPlayed)} جولة');
  return parts.join(' · ');
}

/// سطر الباب: أفضل نتيجة لو اتلعب قبل كده (من غير أي عدد أسئلة ظاهر).
String _bestLine(AppState st, String cat) {
  final best = st.quizBestFor(cat);
  if (best <= 0) return 'ابدأ الجولة';
  return 'أفضل نتيجة ${ar(best)}/${ar(st.quizBestTotalFor(cat))}';
}

IconData _iconFor(String cat) {
  if (cat.contains('قرآن')) return Icons.menu_book_rounded;
  if (cat.contains('حديث')) return Icons.auto_stories_rounded;
  if (cat.contains('سير') || cat.contains('نبو')) return Icons.history_edu_rounded;
  if (cat.contains('أنبياء') || cat.contains('رسل')) return Icons.auto_stories_rounded;
  if (cat.contains('صحاب')) return Icons.groups_rounded;
  if (cat.contains('فقه') || cat.contains('أحكام') || cat.contains('صلاة')) {
    return Icons.balance_rounded;
  }
  if (cat.contains('أذكار') || cat.contains('دعاء')) return Icons.favorite_rounded;
  return Icons.quiz_rounded;
}

/// بطاقة باب في شاشة المسابقات: أيقونة، اسم الباب، عدّ الأسئلة، وزرار «ابدأ».
class _StartCard extends StatelessWidget {
  const _StartCard({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onStart,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onStart;

  @override
  Widget build(BuildContext context) {
    final p = MaabTheme.paletteOf(context);
    final tt = Theme.of(context).textTheme;
    return MaabCard(
      onTap: onStart,
      padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
      child: Row(
        children: [
          MaabIconBox(icon: icon),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: tt.titleMedium?.copyWith(color: p.text)),
                const SizedBox(height: 2),
                Text(subtitle, style: tt.labelSmall?.copyWith(color: p.muted)),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(999),
              border: Border.all(color: p.gold, width: 1.2),
            ),
            child: Text(
              'ابدأ',
              style: tt.labelMedium?.copyWith(
                color: p.goldInk,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

