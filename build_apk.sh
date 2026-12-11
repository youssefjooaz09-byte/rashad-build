#!/bin/sh
# Build the BASAIR Android APK on this box (1 CPU / 2 GB RAM).
# The container kills the Gradle JVM when total memory passes ~2 GB, which
# happens during the release (AOT) step. Debug builds skip AOT and fit.
set -e
export JAVA_HOME=$HOME/sdk/jdk17
export ANDROID_HOME=$HOME/sdk/android
export ANDROID_SDK_ROOT=$ANDROID_HOME
export PATH=$HOME/sdk/flutter/bin:$JAVA_HOME/bin:$ANDROID_HOME/platform-tools:$PATH
cd "$HOME/basair_app"
flutter pub get
# Try release first (small APK). If Gradle dies, fall back to debug.
if ! flutter build apk --release --target-platform android-arm64; then
  echo "release build failed (likely OOM) -> building debug"
  flutter build apk --debug --target-platform android-arm64
fi
ls -la build/app/outputs/flutter-apk/
