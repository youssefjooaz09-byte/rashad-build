# BASAIR Flutter app - stage 1 state

## Where things are
- Project: ~/basair_app (Flutter 3.50.2, Dart 3.14.2, Android only - ios/ deleted on Youssef's request)
- SDKs: ~/sdk/flutter, ~/sdk/jdk17, ~/sdk/android (platform 36, build-tools 36.0.0, NDK r28c cached)
- Env: `. ~/env.sh` before any flutter/gradle command.
- Build helper: ./build_apk.sh (release first, debug fallback).

## Code status
- `flutter analyze` -> no errors, only deprecation infos (`package:flutter/material.dart` is deprecated in 3.50 in favour of `package:material_ui/material_ui.dart`; cosmetic).
- Arabic-only UI (no English strings in the build), RTL, Amiri for Quran text, Tajawal for UI.
- Screens: shell with 5 tabs, home, quran list/juz/favourites/search/surah reader, reciter picker + just_audio player, library index (stage badges), worship (working tasbih + stage badges), settings (theme, quran size, default reciter, sources).
- Assets: quran_ar.json (Tanzil Uthmani, 114 surahs / 6236 ayahs, juz map), reciters.json (59), daily_hadith.json (60 from the site's vetted hadith data), fonts (OFL), logo.

## Known blocker
- APK build dies with "Gradle build daemon disappeared" after ~5-6 min: the box has 2 GB RAM and the container OOM-kills the JVM during the release (AOT gen_snapshot) step.
- Already mitigated: org.gradle.daemon=false, workers.max=1, in-process Kotlin, MainActivity converted to Java (no Kotlin compiler JVM), NDK downloaded once and cached, heap lowered to 768m.
- Next step to try: `flutter build apk --debug --target-platform android-arm64` (no AOT snapshot, much lower memory). If that also dies, the app must be built on a machine with >=4 GB RAM (or in a CI runner), which is a parent decision.

## Delivery
- APK target: build/app/outputs/flutter-apk/app-*.apk
- Chat attachment limit is 20 MB. Release arm64 should be ~15-20 MB; a debug APK will be bigger (30-50 MB) and needs another route (his GitHub repo through the site agent, or a download page).

## Build attempts log (all on this box, 2 GB RAM, 1 CPU)
1. debug, Gradle 1024m, Kotlin daemon, NDK download  -> daemon killed at 357s
2. release arm64, 1100m, Java MainActivity, NDK cached -> killed at 285s
3. release arm64, 1100m                               -> killed at 386s
4. release arm64, 768m                                -> killed at 320s
5. debug arm64, 768m                                  -> killed at 129s
6. release arm64, 1024m, isMinifyEnabled=false, isShrinkResources=false -> killed at 268s
Swap: fallocate + mkswap work, `swapon` fails (Operation not permitted, not root).
Conclusion: the container OOM-kills the Gradle JVM every time (memory sits at 100-200 MB
available right before the kill, no hs_err, daemon log just stops). This box cannot
produce a Flutter APK. Build it where there is >=4 GB RAM (local machine or a CI runner).

## Stage 2 (adhkar, duas, tasbih, prayer times, qibla, hijri)
- New data: `assets/data/adhkar.json` (132 categories, 267 items, fields `cat`/`items[{t,c}]`, `c` = repeat count), `assets/data/duas.json` (quranic 27 refs as [surah,from,to,label], azkarNames 17, tawba 2, karb 5). Both extracted from the site repo (`data/adhkar.js`, `js/p3.js`) - no invented religious text.
- New data layer: `lib/data/adhkar_repo.dart` (search + lookups), `lib/data/hijri.dart` (tabular Hijri conversion, +/-1 day vs Umm al-Qura), `lib/data/prayer_times.dart` (42 cities, device-side Egyptian method: Fajr 19.5, Isha 17.5, Asr Shafi'i; `qiblaBearing`).
- New screens under `lib/features/worship/`: adhkar (search + per-dhikr counters persisted), duas (4 tabs), tasbih, prayer times (next-prayer card, city picker), qibla (sensors_plus accelerometer+magnetometer compass), hijri month grid. Home quick-grid now opens Quran/Adhkar/Qibla/Prayer.
- `pubspec.yaml`: added `sensors_plus: ^7.1.1` and the two new assets.
- `flutter analyze` -> No issues found (Flutter 3.50.2). `analysis_options.yaml` now ignores the SDK-wide `deprecated_member_use` notice for `package:flutter/material.dart` (3.50 renamed it to `material_ui`) so a strict analyze passes on any SDK.
- `flutter build bundle --release` succeeds (Dart compiles); APK still has to be built on CI (box OOM).
- Prayer times checked against api.aladhan.com (method=5) for Cairo 2026-12-05: Fajr 05:04, Sunrise 06:36, Dhuhr 11:45 vs 11:46, Asr 14:36, Maghrib 16:55, Isha 18:17.

## Branding (Youssef's own logo, 5 Dec)
- Source art: `/downloads/image-68f12c11.jpg` (2048x2048, gold بصائر calligraphy on navy #161E32). Kept a copy in `assets/img/logo_src.jpg`.
- `assets/img/logo.png` - his art cropped square with the calligraphy at 80% of the width (used by `LogoBadge`: home header + settings).
- `assets/img/logo_gold.png` - transparent wordmark, calligraphy at 88% of a 1024 canvas.
- Launcher: legacy `mipmap-*/ic_launcher.png` (48/72/96/144/192, calligraphy at 86% of the square) + adaptive icon `mipmap-anydpi-v26/ic_launcher.xml` with `@color/ic_launcher_background` (#101B32) and `drawable-*/ic_launcher_foreground.png` (108/162/216/324/432, calligraphy at 58% so it stays inside the 72dp safe circle and is never cropped).
- Splash: `drawable-xxhdpi/launch_logo.png` (480px transparent wordmark on `@color/brand_navy`); the old density-less `drawable/launch_logo.png` was removed so it renders at ~160dp instead of 480dp.

## Quran reading mode (5 Dec, from Youssef's notes)
- `lib/features/quran/surah_screen.dart` is now a continuous mushaf reader, not a per-surah card list.
- Structure: a flat index of 114 surah headers + 604 mushaf pages (`ayah.page` from `quran_ar.json`). Rows are built once in `_Mushaf`.
- Text: each page is a single `Text.rich` of flowing justified RTL Amiri, ayahs running into each other and wrapping mid-line; each ayah closes with its number in an ornament `﴿٢٥٥﴾` in gold. No cards, no borders, no dividers between ayahs.
- Surah header: gold rules + surah name + type/ayah count/juz + basmala (skipped for 1 and 9), inline between surahs, so reading runs from one surah straight into the next to the end of the Quran.
- Navigation: app bar title opens a jump-to-surah sheet; font size sheet unchanged; play/favourite act on the surah you are in.
- Reading position: saved as surah + ayah from the first visible page, 900ms after scrolling stops. Resuming highlights the saved ayah inline (soft gold background).
- New dependency: `scrollable_positioned_list: ^0.3.8` (precise jump to a row in a 700+ row lazy list).
- Tests: `test/mushaf_test.dart` (opens on the requested ayah, scrolls from surah 113 into 114), `test/golden_test.dart` (renders the reader with the real fonts into `test/golden/*.png`). Run with `flutter test`.

## Stages 3-5 + notifications (5 Dec)
Content, all from the site's vetted data (`data/*.js` converted to JSON, big files gzipped):
- Hadith: 9 books, 385 chapters, 36,276 hadiths. `assets/data/hadith_index.json` + one `.json.gz` per chapter (40 MB raw -> ~6 MB). Loaded lazily per chapter; full-text search streams all chapters (normalised Arabic, so diacritics do not block a match).
- Tafsir Muyassar for all 114 surahs (`tafsir.gz`), Qisas (Ibn Kathir), prophets + their Quran refs, 99 names, glossary, topics (fiqh/akhlaq), quiz bank, Quran stories, hekayat, munshid bios, library of 17 PDFs, majalis audio series, 828 video lessons, 88 Wikimedia wallpapers.
- Screens: hadith (books -> chapters -> reader), tafsir, prophets, qisas, names, glossary, topics, library hub, PDF books (download + pdfx reader), majalis (just_audio), videos (video_player), stories/hekayat/ibtihalat, quiz, achievements, ramadan, unified search, favourites, reminders settings.
- Unified search: Quran + hadith full text + names + glossary + books + videos + prophets, one box.
- Favourites: surahs and hadiths, stored in SharedPreferences.
- Achievements are computed from on-device activity only (streak, tasbih, dhikr, quiz best, favourites).

Notifications (`lib/core/reminders.dart`):
- flutter_local_notifications 23 + timezone + flutter_timezone. Five daily reminders: morning adhkar 06:30, evening 17:30, Quran 20:00, daily 09:00, Ramadan 16:30. Each can be toggled and retimed in `lib/features/settings/reminders_screen.dart`.
- POST_NOTIFICATIONS requested on Android 13+, SCHEDULE_EXACT_ALARM declared; if exact alarms are refused the app falls back to `inexactAllowWhileIdle` and says so in the screen. Boot receiver registered so schedules survive a reboot. Everything is re-scheduled on every app start with fresh text (last-read surah, countdown).
- "إرسال إشعار تجريبي الآن" button posts an immediate notification so the user can confirm notifications work on his device.

Build config changes: `minSdk = 24`, core library desugaring (`desugar_jdk_libs 2.1.5`) for the notifications plugin, manifest permissions + boot receiver.

Tests: `flutter test` -> 21 passing (content loading, gz chapter decode, hadith search, screen smoke tests for 11 screens, mushaf tests, golden renders in `test/golden/`).

Known gaps (reported, not faked):
- Seerah: the site has no separate seerah dataset; covered by قصص الأنبياء + prophets' references.
- Ibtihalat: the data has bios only (no audio URLs), so that tab is text.
- Wallpapers come from Wikimedia URLs, so the gallery needs a connection; nothing is bundled.
- PDF reading, video playback and notifications are native plugin paths that cannot be exercised on this box - they need the real APK.

## Build config note (5:14pm)
`android/app/build.gradle.kts` now sets `compileSdk = 37` explicitly (was `flutter.compileSdkVersion`, 36).
Reason: `flutter_local_notifications` 23.0.4 depends on `androidx.core:core:1.19.0`, whose AAR metadata
requires compileSdk 37; the CI build failed at `:app:checkReleaseAarMetadata` with 36.
The plugin's own Android module already declares `compileSdk = 37`, so the build needs platform 37 either way.
Deliberately NOT forcing `androidx.core` back to 1.16.0: the plugin is compiled against 1.19.0 and a forced
downgrade can surface as a `NoSuchMethodError` at runtime, which is worse than the build error it hides.
If a runner cannot resolve platform android-37, install it with:
`sdkmanager "platforms;android-37"`.

## Prayer alerts, salawat, and the section-by-section site comparison (5:35pm)

### Notifications
- `lib/core/reminders.dart` now schedules three families of local alarms:
  - the five clock reminders (unchanged),
  - five prayer alerts, one per enabled prayer, for 10 days ahead (ids 1000+), recomputed from the
    device-side prayer calculation for the chosen city,
  - the salawat reminder at a user-chosen interval (15/30/60/120 or custom 5-720 minutes), 120 slots ahead (ids 2000+).
- Prayer channel: `basair_prayer_alerts_v1`, importance max, `AudioAttributesUsage.alarm`, sound
  `RawResourceAndroidNotificationSound('prayer_reminder')` -> `android/app/src/main/res/raw/prayer_reminder.mp3`.
  That file is the single place to swap the voice; if the file name changes, change `kPrayerSound`
  and bump `kPrayerChannelId` (Android never updates an existing channel's sound).
- The schedule is rebuilt at app start, on resume (throttled to 6 hours), when a reminder setting
  changes, and when the city changes.
- Settings screen: per-prayer switches with today's times, a "تجربة" button that fires the real
  prayer notification with its sound, salawat switch + interval chips + custom dialog.
- `PrayerTimes.forDate` now builds each time from UTC midnight and converts to local, so the day a
  timezone offset changes (Egyptian DST switch) no longer shifts the times by an hour. Verified
  against api.aladhan.com method=5 for 05-12-2026 and 24-04-2026 (Cairo).

### Site comparison and what was added
Sections added from the site's own data: سير العلماء (3), دروس الشيوخ (607 lessons), مدرسة التلاوة
المصرية القديمة (11 reciters, one full mushaf streamed in-app), معرض صور المساجد (50 photos),
إذاعة القرآن الكريم (HLS stream), رحلة ختم القرآن, ورد يومي, بطاقات يومية, مفكرتي, رفّ كتبي,
المصادر, تواصل مع المطور, شارك التطبيق, إبلاغ عن خطأ, جميع الأقسام.

### Not implemented (honest gaps)
- `record.html` (سجّل تلاوتك): microphone recording + 16 audio effects. Needs a recorder package,
  RECORD_AUDIO and an audio-processing chain; not started.
- `tasmee.html` (تسميع الحفظ): the site uses the browser's speech recognition. Flutter needs
  speech_to_text plus device support; not started.
- `videomaker.html` (صانع الفيديو): renders video from image + recitation; not started.
- The site's seerah / companions / fiqh / kids / newmuslim pages are "قريبًا" placeholders on the
  live site (no Pages implementation), so there was nothing to mirror.

## سجّل تلاوتك (5:36pm, first pass)
- New screen `lib/features/quran/record_screen.dart`: pick a surah, read the mushaf text on screen,
  record with the phone microphone (`record` package, AAC-LC 44.1 kHz mono), recordings saved under
  `<documents>/recordings/` and listed newest first, play/pause with `just_audio`, playback speed
  0.8 / 1.0 / 1.2, delete. Nothing leaves the device.
- `android.permission.RECORD_AUDIO` added to the manifest.
- Reachable from «جميع الأقسام» -> القرآن الكريم -> سجّل تلاوتك.
- Still missing from this screen: the site's 16 real audio effects (echo, mosque reverb, warmth,
  bass...). Those need a DSP engine — planned library is `flutter_soloud` (MIT, bundles SoLoud).
  Playback speed is the only effect wired so far, and the UI says "سرعة التشغيل", not "مؤثرات".

## Fixed signing key (5:38pm)
- Problem: the CI built APKs with the runner's own debug keystore, which changes from build to build,
  so Android refused the update with "package conflicts with an existing package".
- Fix: a permanent keystore is now part of the project.
  - `android/app/basair-release.jks` (alias `basair`, RSA 2048, valid 10000 days).
  - كلمة السر بتتخزّن في `android/key.properties` على جهاز البناء فقط، ومش بتتكتب في أي ملف في المستودع.
  - `android/key.properties` holds the four values.
  - `android/app/build.gradle.kts` reads `key.properties` when it exists and signs the release build
    with that key; it falls back to the debug key only if the file is missing.
  - `android/.gitignore` no longer ignores `key.properties` / `*.jks`, so the CI repo keeps them.
- The one APK already on the phone was signed with the old throwaway key, so it must be uninstalled
  once. Every build after that installs over the previous one.
