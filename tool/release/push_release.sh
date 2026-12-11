#!/usr/bin/env bash
# دفع نسخة «رشاد» للريبو، وأمر واحد بس لما يوسف يوافق.
#
# ليه سكربت: النسخة اللي على الجهاز مفيهاش .git، فبنعمل كلون نضيف من الريبو،
# بنحطّ شجرة المشروع فوقه، بنرفع رقم النسخة، وبنعمل commit وpush.
#
# الاستخدام:
#   bash tool/release/push_release.sh --dry-run     # يعرض الفروق بس، مش بيدفع
#   bash tool/release/push_release.sh --yes         # يدفع فعلًا (بعد الموافقة)
#
# المطلوب للدفع: gh مسجّل دخول (gh auth status) أو GH_TOKEN في البيئة.
set -euo pipefail

REPO="youssefjooaz09-byte/basair-app"
SRC="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
NEW_VERSION="1.16.29+79"
WORK="${WORK:-/tmp/maab_release}"
MODE="${1:---dry-run}"

if [[ "$MODE" != "--dry-run" && "$MODE" != "--yes" ]]; then
  echo "usage: $0 [--dry-run|--yes]" >&2
  exit 2
fi

echo "== مصدر: $SRC"
echo "== نسخة جديدة: $NEW_VERSION"
echo "== نسخة الجهاز: $(grep -m1 '^version:' "$SRC/pubspec.yaml")"

rm -rf "$WORK"
mkdir -p "$WORK"
if [[ -n "${GH_TOKEN:-}" ]]; then
  git clone --depth 1 "https://x-access-token:${GH_TOKEN}@github.com/${REPO}.git" "$WORK/repo"
else
  gh repo clone "$REPO" "$WORK/repo" -- --depth 1
fi

# ننسخ شجرة المشروع فوق الكلون، مع استثناء مخرجات البناء والكاش.
rsync -a --delete \
  --exclude '.git' --exclude 'build' --exclude '.dart_tool' \
  --exclude '.idea' --exclude '.gradle' --exclude 'android/.gradle' \
  --exclude 'tool/shots/review' --exclude 'tool/shots/golden' \
  --exclude 'test/failures' --exclude 'test/pass' --exclude 'test/fonttest' \
  "$SRC"/ "$WORK/repo"/

cd "$WORK/repo"
sed -i "s/^version: .*/version: $NEW_VERSION/" pubspec.yaml

echo
echo "== الملفات اللي هتتغيّر:"
git add -A
git status --short | sed 's/^/   /'
echo "== الإحصاء:"
git diff --cached --stat | tail -5

if [[ "$MODE" == "--dry-run" ]]; then
  echo
  echo "dry-run: مفيش commit ومفيش push. لو عايز تدفع: $0 --yes"
  exit 0
fi

git -c user.name="basair-release" -c user.email="release@local" \
  commit -m "رشاد: الاسم الجديد + صفحة مصحف أمينة + علامة قراءة (v$NEW_VERSION)"
git push origin HEAD:main

echo
echo "اتدفع. الـCI هيبني وينشر:"
echo "  https://github.com/${REPO}/actions"
echo "  https://youssefjooaz09-byte.github.io/basair/basair-latest.apk"
