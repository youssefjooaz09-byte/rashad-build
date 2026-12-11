import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:basair/core/app_state.dart';

void main() {
  test('favourites survive reload', () async {
    SharedPreferences.setMockInitialValues({});
    final a = await AppState.load();
    expect(a.isFavourite('hadith', 'bukhari:1'), isFalse);
    await a.toggleFavourite('hadith', 'bukhari:1');
    final b = await AppState.load();
    // ignore: avoid_print
    print('PERSISTED ${b.isFavourite('hadith', 'bukhari:1')}');
    expect(b.isFavourite('hadith', 'bukhari:1'), isTrue);
    await b.toggleFavourite('hadith', 'bukhari:1');
    final c = await AppState.load();
    // ignore: avoid_print
    print('REMOVED ${c.isFavourite('hadith', 'bukhari:1')}');
  });
}
