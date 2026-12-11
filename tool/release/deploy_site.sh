#!/usr/bin/env bash
# ينشر APK على ريبو الموقع بالاسم الثابت + يحدّث version.json.
# الاستخدام: bash /tmp/rel/deploy_site.sh /path/to/app-release.apk
set -euo pipefail
APK="$1"
# الريبو اللي بيخدم الموقع. الافتراضي مش مؤكد — عدّله لو الموقع في مكان تاني.
SITE_REPO="${SITE_REPO:-youssefjooaz09-byte/basair}"
# مجلد الموقع جوه الريبو (فاضي = الجذر).
SITE_DIR="${SITE_DIR:-}"
WORK=/tmp/rel/site
VER_NAME="1.16.27"
VER_CODE="77"
[[ -f "$APK" ]] || { echo "APK مش موجود: $APK" >&2; exit 2; }
SIZE=$(stat -c %s "$APK")
rm -rf "$WORK"
git clone --depth 1 "https://x-access-token:${GH_TOKEN}@github.com/${SITE_REPO}.git" "$WORK"
mkdir -p "$WORK/$SITE_DIR"
cp "$APK" "$WORK/$SITE_DIR/basair-latest.apk"
python3 - "$WORK/$SITE_DIR/version.json" "$VER_NAME" "$VER_CODE" "$SIZE" <<'PY'
import json, sys
path, name, code, size = sys.argv[1], sys.argv[2], int(sys.argv[3]), int(sys.argv[4])
try:
    data = json.load(open(path, encoding='utf-8'))
except Exception:
    data = {}
data['versionName'] = name
data['versionCode'] = code
data['sizeBytes'] = size
json.dump(data, open(path, 'w', encoding='utf-8'), ensure_ascii=False, indent=2)
print('version.json:', json.dumps(data, ensure_ascii=False))
PY
cd "$WORK"
git add -A
git -c user.name="basair-release" -c user.email="release@local" commit -m "نشر رشاد $VER_NAME+$VER_CODE"
git push origin HEAD:main
echo "اتنشر: https://youssefjooaz09-byte.github.io/basair/basair-latest.apk"
