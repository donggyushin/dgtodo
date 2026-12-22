#!/usr/bin/env bash
# xcodegen 으로 프로젝트를 만들고 Release 빌드해 dist/dgtodo.app 에 둔다. 개발용 서명이라 이 Mac 에서만 쓴다.
# 배포하거나 평소에 쓸 앱은 scripts/release.sh 로 만든다.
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
    -h|--help) sed -n '2,6p' "$0"; exit 0 ;;
    *) echo "알 수 없는 옵션: $1" >&2; exit 1 ;;
  esac
  shift
done

command -v xcodegen >/dev/null || { echo "xcodegen 이 없습니다: brew install xcodegen" >&2; exit 1; }

echo "==> xcodegen generate"
xcodegen generate --quiet

echo "==> xcodebuild (Release)"
DERIVED="$ROOT/.build/DerivedData"
# 이 Mac 의 아키텍처만 빌드한다. 서명은 project.yml 의 팀으로 Xcode 가 한다.
# iCloud 권한에는 provisioning profile 이 필요하므로, 없으면 Xcode 가 받아 오게 한다.
xcodebuild -quiet -project "$APP_NAME.xcodeproj" -scheme "$APP_NAME" -configuration Release \
  -destination "platform=macOS,arch=$(uname -m)" -derivedDataPath "$DERIVED" \
  -allowProvisioningUpdates ONLY_ACTIVE_ARCH=YES build

APP="$ROOT/dist/$APP_NAME.app"
echo "==> $APP"
rm -rf "$APP"
mkdir -p "$ROOT/dist"
ditto "$DERIVED/Build/Products/Release/$APP_NAME.app" "$APP"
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
