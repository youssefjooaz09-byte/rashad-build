import 'package:flutter/widgets.dart';

/// طلب تبديل الوجهة السفلية من أي شاشة جوه الهيكل.
///
/// الإجراءات السريعة في الرئيسية كانت بتفتح نسخة تانية من شاشة القرآن
/// والأذكار فوق الوجهة الموجودة أصلًا؛ دلوقتي بتنادي [open] فالهيكل هو اللي
/// بيغيّر الوجهة، فمافيش تكرار للشاشات ولا رجوع غلط.
class ShellTabs {
  ShellTabs._();

  static const int home = 0;
  static const int quran = 1;
  static const int adhkar = 2;
  static const int library = 3;
  static const int settings = 4;
  static const int count = 5;

  /// طابور الطلبات. قبل كده كان مكان واحد، فطلبين ورا بعض (ضغطتين سريعتين)
  /// كان التاني بيمسح الأول. دلوقتي كل طلب بيتصفّ والهيكل بياخد واحد كل مرة.
  static final List<({int index, WidgetBuilder? builder})> _queue = [];

  /// عدّاد إشارة: بيتغيّر مع كل طلب، فحتى نفس الوجهة مرتين ورا بعض بتوصل
  /// (ValueNotifier ما بينبّهش لو القيمة ما اتغيّرتش).
  static final ValueNotifier<int> _signal = ValueNotifier<int>(0);
  static int _tick = 0;

  static void _enqueue(int index, WidgetBuilder? builder) {
    _queue.add((index: index, builder: builder));
    _signal.value = ++_tick;
  }

  static void openWith(int index, WidgetBuilder builder) {
    if (index < 0 || index >= count) return;
    _enqueue(index, builder);
  }

  /// يطلب فتح وجهة بالرقم. أي رقم خارج المدى بيتجاهَل.
  static void open(int index) {
    if (index < 0 || index >= count) return;
    _enqueue(index, null);
  }

  /// بتتنادى من الهيكل بس: بتاخد أول طلب في الطابور (أو null).
  static ({int index, WidgetBuilder? builder})? takeRequest() {
    if (_queue.isEmpty) return null;
    return _queue.removeAt(0);
  }

  /// متوافق مع النداءات القديمة: رقم أول طلب، أو -١.
  static int take() => takeRequest()?.index ?? -1;

  /// متوافق مع النداءات القديمة: أول شاشة مطلوب دفعها، أو null.
  static WidgetBuilder? takePush() {
    for (var i = 0; i < _queue.length; i++) {
      final b = _queue[i].builder;
      if (b != null) {
        _queue.removeAt(i);
        return b;
      }
    }
    return null;
  }

  static void addListener(VoidCallback fn) => _signal.addListener(fn);

  static void removeListener(VoidCallback fn) => _signal.removeListener(fn);
}
