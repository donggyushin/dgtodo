#!/usr/bin/env bash
# release 빌드 후 dist/dgtodo.app 번들을 만든다.
# 사용법: scripts/build-app.sh [--install] [--dest <폴더>]
#   --install       /Applications/dgtodo.app 에 복사한다(기존 앱은 덮어쓴다). sudo 는 쓰지 않는다.
#   --dest <폴더>   설치할 폴더를 바꾼다(예: ~/Applications). --install 을 함께 켠다.
set -euo pipefail

APP_NAME="dgtodo"
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
cd "$ROOT"

install=0
dest_dir="/Applications"
while [[ $# -gt 0 ]]; do
  case "$1" in
    --install) install=1 ;;
    --dest)
      [[ $# -ge 2 ]] || { echo "--dest 에 폴더를 주세요" >&2; exit 1; }
      dest_dir="$2"; install=1; shift ;;
    -h|--help) sed -n '2,5p' "$0"; exit 0 ;;
    *) echo "알 수 없는 옵션: $1" >&2; exit 1 ;;
  esac
  shift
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
# 아이콘: Xcode(actool)가 있으면 AppIcon.icon 을 Assets.car + icns 로 컴파일한다(macOS 26 네이티브 아이콘).
# 없으면 저장소의 예비 icns 만 넣는다(macOS 26 에서는 회색 판 안에 보인다).
if xcrun --find actool >/dev/null 2>&1; then
  xcrun actool "$ROOT/Packaging/AppIcon/AppIcon.icon" --compile "$APP/Contents/Resources" \
    --platform macosx --minimum-deployment-target 14.0 --app-icon AppIcon \
    --output-partial-info-plist "$ROOT/.build/AppIcon-partial.plist" >/dev/null
else
  echo "    actool 없음: 예비 AppIcon.icns 를 씁니다" >&2
  cp "$ROOT/Packaging/AppIcon/AppIcon.icns" "$APP/Contents/Resources/AppIcon.icns"
fi
printf 'APPL????' > "$APP/Contents/PkgInfo"

echo "==> ad-hoc 서명"
codesign --force --sign - "$APP"
codesign --verify --strict "$APP"

echo "==> 완료: $APP ($(du -sh "$APP" | cut -f1))"

if [[ $install -eq 1 ]]; then
  mkdir -p "$dest_dir"
  [[ -w "$dest_dir" ]] || { echo "쓰기 권한이 없습니다: $dest_dir (sudo 는 쓰지 않습니다)" >&2; exit 1; }
  DEST="$dest_dir/$APP_NAME.app"
  rm -rf "$DEST"
  ditto "$APP" "$DEST"
  echo "==> 설치: $DEST"
fi
