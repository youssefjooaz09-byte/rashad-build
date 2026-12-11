import 'package:basair/data/quiz_bank.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('بنك الأسئلة بيتفكّ من الأصل المضغوط وفيه الأبواب الأساسية', () async {
    await QuizBank.i.load();
    final all = QuizBank.i.all;
    expect(all.length, greaterThan(15000));
    final cats = all.map((q) => q.cat).toSet();
    expect(cats, containsAll(<String>['القرآن', 'الحديث']));
    for (final q in all.take(500)) {
      expect(q.q, isNotEmpty);
      expect(q.a, isNotEmpty);
      expect(q.wrong.length, 3, reason: 'كل سؤال له ٣ اختيارات غلط: ${q.q}');
      expect(q.wrong.contains(q.a), isFalse, reason: 'إجابة مكرّرة: ${q.q}');
      expect(q.explain, isNotEmpty, reason: 'كل سؤال له مرجع: ${q.q}');
    }
  });
}
