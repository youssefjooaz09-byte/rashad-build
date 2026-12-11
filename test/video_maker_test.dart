import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:basair/core/app_state.dart';
import 'package:basair/features/content/video_maker.dart';
import 'package:basair/theme/app_theme.dart';

void main() {
  setUpAll(() => TestWidgetsFlutterBinding.ensureInitialized());

  testWidgets('صانع الفيديو: سطر واحد بيرشد للموقع ومفيش أي إنتاج في التطبيق', (tester) async {
    SharedPreferences.setMockInitialValues({});
    final state = await AppState.load();

    await tester.pumpWidget(AppScope(
      state: state,
      child: MaterialApp(
        theme: AppTheme.light(),
        builder: (context, child) =>
            Directionality(textDirection: TextDirection.rtl, child: child!),
        home: const VideoMakerScreen(),
      ),
    ));
    await tester.pump(const Duration(milliseconds: 300));

    expect(find.text('صانع الفيديو'), findsOneWidget);
    expect(find.text('افتح صانع الفيديوهات في الموقع لأنه في مميزات كتيرة هناك'), findsOneWidget);

    // مفيش أي بقايا من صانع الفيديو القديم.
    expect(find.text('اعمل الفيديو'), findsNothing);
    expect(find.byType(TextField), findsNothing);
    expect(find.byType(Slider), findsNothing);

    expect(kVideoMakerUrl, 'https://youssefjooaz09-byte.github.io/amal-liakhirtak/videomaker.html');
  });
}
