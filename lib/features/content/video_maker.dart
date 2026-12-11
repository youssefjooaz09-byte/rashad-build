import 'package:flutter/material.dart';

import '../../theme/maab_theme.dart';
import '../../theme/maab_widgets.dart';
import '../circles/circles_screens.dart' show openUrl;

/// قسم صانع الفيديو في التطبيق مبقاش فيه صانع فيديو: لا مشروع ولا إدخال ولا
/// توليد ولا تسجيلات ولا مشغّل. الشاشة دي سطر واحد بيرشد للموقع، لأن الموقع فيه
/// خيارات أكتر، والضغط عليه بيفتح قسم صانع الفيديو في الموقع في المتصفح.
const String kVideoMakerUrl = 'https://youssefjooaz09-byte.github.io/amal-liakhirtak/videomaker.html';

class VideoMakerScreen extends StatelessWidget {
  const VideoMakerScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final p = MaabTheme.paletteOf(context);
    return Scaffold(
      appBar: MaabGreenAppBar(title: 'صانع الفيديو'),
      body: Center(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 28),
          child: MaabCard(
            onTap: () => openUrl(context, kVideoMakerUrl, fail: 'تعذّر فتح الموقع'),
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 16),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        'افتح صانع الفيديوهات في الموقع لأنه في مميزات كتيرة هناك',
                        style: theme.textTheme.titleMedium?.copyWith(color: p.goldInk, height: 1.5),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 10),
                Icon(Icons.open_in_browser_rounded, color: p.goldInk),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

