import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:basair/core/app_state.dart';
import 'package:basair/theme/maab_theme.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  test('font and line spacing change the theme', () async {
    SharedPreferences.setMockInitialValues({});
    final st = await AppState.load();
    final before = MaabTheme.light().textTheme.bodyLarge!;
    // ignore: avoid_print
    print('default: family=${before.fontFamily} height=${before.height}');

    await st.setSiteFont('شهرزاد الجديد');
    await st.setLineSpacing('واسع');
    final after = MaabTheme.light().textTheme.bodyLarge!;
    // ignore: avoid_print
    print('after: family=${after.fontFamily} height=${after.height}');

    await st.setSiteFont('نسخ');
    final naskh = MaabTheme.light().textTheme.bodyLarge!;
    // ignore: avoid_print
    print('naskh: family=${naskh.fontFamily}');

    // القراءة المحفوظة
    final st2 = await AppState.load();
    // ignore: avoid_print
    print('persisted: ${st2.siteFontLabel} / ${st2.lineSpacingLabel}');

    // التلاوة
    await st.setPlayMode('تكرار السورة');
    await st.setPlaySpeed(1.5);
    await st.setAutoNext(false);
    final st3 = await AppState.load();
    // ignore: avoid_print
    print('recitation: ${st3.playModeLabel} / ${st3.playSpeed} / autoNext=${st3.autoNext}');
    expect(after.fontFamily, 'ScheherazadeNew');
    expect(before.fontFamily, 'Tajawal');
    expect(naskh.fontFamily, 'NotoNaskhArabic');
    expect(st3.playModeLabel, 'تكرار السورة');
  });
}
