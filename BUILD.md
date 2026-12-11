# BASAIR — how to build the APK

## Versions (what the app was written and checked against)
- Flutter **3.50.2** (stable), Dart **3.14.2**
- JDK **17** (Temurin)
- Android SDK **36** (compileSdk/targetSdk from the Flutter defaults), build-tools 36.0.0
- Packages: `shared_preferences 2.5.6`, `just_audio 0.10.6` (versions pinned in `pubspec.lock`)

## Build command
```bash
flutter pub get
flutter build apk --release --target-platform android-arm64
```
Output: `build/app/outputs/flutter-apk/app-release.apk`

`--target-platform android-arm64` is enough for every current Android phone and keeps the APK small. Drop that flag for a fat APK (arm64 + armv7 + x64) if an older device must be supported.

## Signing
The release build is signed with Flutter's debug key (`signingConfig = signingConfigs.getByName("debug")` in `android/app/build.gradle.kts`). That is fine for test APKs: Android installs it, but it cannot be published to Google Play and cannot be updated by a differently-signed build. Before a real release, create an upload keystore and point `signingConfigs.release` at it.

## Build settings that matter here
- `isMinifyEnabled = false` and `isShrinkResources = false` in the release build type. This is deliberate: R8's memory spike was what killed the builds on the small dev machine, and it makes no difference for a test APK.
- `android/gradle.properties` is tuned for a small machine (`org.gradle.daemon=false`, `workers.max=1`, heap 1024m). On a CI runner these can be relaxed; leave them as they are if the build works.
- No Kotlin code: `MainActivity.java` only, so the build needs no Kotlin compiler.

## CI
`.github/workflows/build-apk.yml` runs on every push to `main`/`master` (and manually via *Run workflow*):
1. Java 17, Flutter 3.50.2, Android SDK 36
2. `flutter pub get`, `flutter analyze --no-fatal-infos`
3. builds the arm64 release APK
4. uploads it as the workflow artifact `basair-apk`
5. publishes/updates a GitHub release tagged **stage1** with the APK attached

Downloading it:
- Public repo: the release asset link opens directly on a phone: `https://github.com/<owner>/<repo>/releases/download/stage1/app-release.apk`
- Private repo: open the release page while signed in to GitHub, or grab the artifact from the workflow run page.

Nothing in the build needs secrets, an account, or a backend.

## What is in this stage
Offline Quran (114 surahs / 6236 ayahs, Tanzil Uthmani text), juz list, search, font size, favourites, last-read position, 59 reciters with streaming audio and a player, home dashboard with daily ayah and hadith, tasbih, settings with theme (light/dark/system) and sources. Arabic UI only, RTL.

## خط المصحف (Uthmanic Hafs)

صفحة المصحف وكارت آية اليوم في الرئيسية بيستخدموا خط KFGQPC Uthmanic Hafs
(`assets/fonts/UthmanicHafs.otf`، مسجّل في pubspec باسم `UthmanicHafs`).
الخط من إصدارات مجمع الملك فهد لطباعة المصحف الشريف، وبيتوزّع مجانًا
لاستخدامه في تطبيقات القرآن الكريم ومواقعه، بدون تعديل في ملف الخط نفسه.
