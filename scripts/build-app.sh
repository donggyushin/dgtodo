#!/usr/bin/env bash
# release 빌드 후 dist/dgtodo.app 번들을 만든다.
# 사용법: scripts/build-app.sh [--install]
#   --install  ~/Applications/dgtodo.app 에 복사한다(기존 앱은 덮어쓴다).
set -euo pipefail

APP_NAME="dgtodo"
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
cd "$ROOT"

install=0
for arg in "$@"; do
  case "$arg" in
    --install) install=1 ;;
    -h|--help) sed -n '2,4p' "$0"; exit 0 ;;
    *) echo "알 수 없는 옵션: $arg" >&2; exit 1 ;;
  esac
done

echo "==> swift build -c release"
swift build -c release
BIN="$(swift build -c release --show-bin-path)/$APP_NAME"
[[ -x "$BIN" ]] || { echo "실행 파일이 없습니다: $BIN" >&2; exit 1; }

APP="$ROOT/dist/$APP_NAME.app"
echo "==> $APP"
rm -rf "$APP"
mkdir -p "$APP/Contents/MacOS" "$APP/Contents/Resources"
cp "$BIN" "$APP/Contents/MacOS/$APP_NAME"
strip -x "$APP/Contents/MacOS/$APP_NAME" 2>/dev/null || true
cp "$ROOT/Packaging/Info.plist" "$APP/Contents/Info.plist"
cp "$ROOT/Packaging/AppIcon/AppIcon.icns" "$APP/Contents/Resources/AppIcon.icns"
printf 'APPL????' > "$APP/Contents/PkgInfo"

echo "==> ad-hoc 서명"
codesign --force --sign - "$APP"
codesign --verify --strict "$APP"

echo "==> 완료: $APP ($(du -sh "$APP" | cut -f1))"

if [[ $install -eq 1 ]]; then
  DEST="$HOME/Applications/$APP_NAME.app"
  mkdir -p "$HOME/Applications"
  rm -rf "$DEST"
  ditto "$APP" "$DEST"
  echo "==> 설치: $DEST"
fi
