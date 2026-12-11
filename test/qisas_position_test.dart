// موضع القصص وسرعتها: بيتحفظوا في الإعدادات ويرجعوا زي ما هم.
import 'package:basair/core/app_state.dart';
import 'package:basair/data/qisas_repo.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    QisasRepo.allowRemote = false;
  });

  test('السرعة بتتحصر بين ٠.٧٥ و٢', () async {
    final state = await AppState.load();
    expect(state.qisasSpeed, 1.0);
    await state.setQisasSpeed(9);
    expect(state.qisasSpeed, 2.0);
    await state.setQisasSpeed(0.1);
    expect(state.qisasSpeed, 0.75);
    await state.setQisasSpeed(1.5);
    expect(state.qisasSpeed, 1.5);
  });

  test('السرعة المستوردة بتتحصر كمان', () async {
    final state = await AppState.load();
    await state.importData({'__app': 'basair', 'qisasSpeed': 99});
    expect(state.qisasSpeed, 2.0);
  });

  test('موضع القصة بيتحفظ ويرجع', () async {
    final state = await AppState.load();
    expect(state.qisasPos, isNull);
    await state.saveQisasPos(story: 'ibrahim', part: 12, second: 340);
    final pos = state.qisasPos!;
    expect(pos.story, 'ibrahim');
    expect(pos.part, 12);
    expect(pos.second, 340);
    // بعد إعادة التشغيل
    final again = await AppState.load();
    expect(again.qisasPos!.story, 'ibrahim');
    expect(again.qisasPos!.part, 12);
  });

  test('موضع تالف في الإعدادات بيرجع null مش استثناء', () async {
    SharedPreferences.setMockInitialValues(<String, Object>{'qisasPos': '{مش JSON'});
    final state = await AppState.load();
    expect(state.qisasPos, isNull);
  });

  test('refresh بيفشل بهدوء من غير نت', () async {
    QisasRepo.allowRemote = false;
    expect(await QisasRepo.i.refresh(), isFalse);
  });
}
