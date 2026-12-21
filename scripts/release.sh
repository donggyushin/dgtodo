#!/usr/bin/env bash
# 배포용 macOS 앱을 만든다: archive → Developer ID 서명 → 공증 → staple → dist/dgtodo-<버전>-macos.zip
# 사용법: scripts/release.sh                      배포 파일을 만들고 검증한다. 공증을 위해 앱을 Apple 에 올린다.
#         scripts/release.sh --install            이미 만든 배포 앱을 /Applications 에 설치한다(다시 빌드하지 않는다).
#         scripts/release.sh --install --dest <폴더>   설치할 폴더를 바꾼다.
# 비밀번호는 묻지 않는다. Xcode > Settings > Accounts 에 로그인한 팀 계정과 Developer ID Application 인증서를 쓴다.
set -euo pipefail

APP_NAME="dgtodo"
ICLOUD_ENVIRONMENT="Production"
NOTARY_TIMEOUT=1800   # 공증 결과를 기다리는 최대 시간(초)
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
cd "$ROOT"

WORK="$ROOT/.build/release"
DIST="$ROOT/dist"
RELEASE_APP="$DIST/release/$APP_NAME.app"

fail() { echo "오류: $*" >&2; exit 1; }

# run <로그 이름> <명령...>: 출력은 로그에 두고, 실패하면 끝부분을 보인다.
run() {
  local log="$WORK/$1.log"; shift
  "$@" >"$log" 2>&1 || { tail -30 "$log" >&2; fail "실패했습니다. 전체 로그: $log"; }
}

# 사용자가 내려받아 여는 것과 같은 조건인지 본다.
verify() {
  local app="$1" entitlements
  echo "--- codesign --verify --deep --strict"
  codesign --verify --deep --strict --verbose=2 "$app"
  echo "--- spctl -a -vv"
  spctl -a -vv "$app"
  echo "--- stapler validate"
  xcrun stapler validate "$app"
  echo "--- iCloud 환경"
  entitlements="$WORK/entitlements.plist"
  codesign -d --entitlements - --xml "$app" 2>/dev/null >"$entitlements"
  local actual
  actual="$(/usr/libexec/PlistBuddy -c "Print :com.apple.developer.icloud-container-environment" "$entitlements")"
  echo "$actual"
  [[ "$actual" == "$ICLOUD_ENVIRONMENT" ]] || fail "iCloud 환경이 $ICLOUD_ENVIRONMENT 이 아닙니다"
}

install_app() {
  local dest="$1/$APP_NAME.app" staged="$1/.$APP_NAME.app.new"
  [[ -d "$RELEASE_APP" ]] || fail "배포 앱이 없습니다. 먼저 scripts/release.sh 를 실행하세요: $RELEASE_APP"
  verify "$RELEASE_APP"
  mkdir -p "$1"
  [[ -w "$1" ]] || fail "쓰기 권한이 없습니다: $1 (sudo 는 쓰지 않습니다)"
  if pgrep -f "^$dest/Contents/MacOS/" >/dev/null; then fail "앱이 켜져 있습니다. 끄고 다시 실행하세요: $dest"; fi
  # 복사가 끝난 뒤에 바꿔, 중간에 실패해도 기존 앱이 남게 한다.
  rm -rf "$staged"
  ditto "$RELEASE_APP" "$staged"
  rm -rf "$dest"
  mv "$staged" "$dest"
  echo "==> 설치: $dest ($(defaults read "$dest/Contents/Info" CFBundleShortVersionString))"
}

install=0
dest_dir="/Applications"
while [[ $# -gt 0 ]]; do
  case "$1" in
    --install) install=1 ;;
    --dest)
      [[ $# -ge 2 ]] || fail "--dest 에 폴더를 주세요"
      dest_dir="${2%/}"; shift ;;
    -h|--help) sed -n '2,6p' "$0"; exit 0 ;;
    *) fail "알 수 없는 옵션: $1" ;;
  esac
  shift
done

mkdir -p "$WORK" "$DIST"
if [[ $install -eq 1 ]]; then install_app "$dest_dir"; exit 0; fi
[[ "$dest_dir" == "/Applications" ]] || fail "--dest 는 --install 과 함께 씁니다"

command -v xcodegen >/dev/null || fail "xcodegen 이 없습니다: brew install xcodegen"
security find-identity -v -p codesigning | grep -q "Developer ID Application" \
  || fail "키체인에 Developer ID Application 인증서가 없습니다"
[[ -z "$(git status --porcelain 2>/dev/null)" ]] || echo "주의: 커밋하지 않은 변경이 들어갑니다" >&2

echo "==> xcodegen generate"
xcodegen generate --quiet

echo "==> archive (Release, Apple silicon + Intel)"
ARCHIVE="$WORK/$APP_NAME.xcarchive"
rm -rf "$ARCHIVE"
run archive xcodebuild -project "$APP_NAME.xcodeproj" -scheme "$APP_NAME" -configuration Release \
  -destination "generic/platform=macOS" -derivedDataPath "$WORK/DerivedData" \
  -archivePath "$ARCHIVE" -allowProvisioningUpdates archive

archived_value() { /usr/libexec/PlistBuddy -c "Print :ApplicationProperties:$1" "$ARCHIVE/Info.plist"; }
VERSION="$(archived_value CFBundleShortVersionString)"
BUILD="$(archived_value CFBundleVersion)"
TEAM="$(archived_value Team)"
echo "    $APP_NAME $VERSION ($BUILD), 커밋 $(git rev-parse --short HEAD 2>/dev/null || echo '?')"
FINAL_ARCHIVE="$DIST/$APP_NAME-$VERSION.xcarchive"
rm -rf "$FINAL_ARCHIVE"
mv "$ARCHIVE" "$FINAL_ARCHIVE"
ARCHIVE="$FINAL_ARCHIVE"

echo "==> Developer ID 서명, 공증 요청"
OPTIONS="$WORK/ExportOptions.plist"
cat >"$OPTIONS" <<PLIST
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
	<key>method</key>
	<string>developer-id</string>
	<key>destination</key>
	<string>upload</string>
	<key>signingStyle</key>
	<string>automatic</string>
	<key>teamID</key>
	<string>$TEAM</string>
	<key>iCloudContainerEnvironment</key>
	<string>$ICLOUD_ENVIRONMENT</string>
</dict>
</plist>
PLIST
run upload xcodebuild -exportArchive -archivePath "$ARCHIVE" -exportOptionsPlist "$OPTIONS" \
  -exportPath "$WORK/upload" -allowProvisioningUpdates

echo "==> 공증 결과 기다리기 (보통 몇 분)"
# 끝나면 Xcode 가 공증표를 붙인(staple) 앱을 꺼내 준다. 처리 중이면 "is processing" 으로 실패한다.
rm -rf "$DIST/release"
deadline=$((SECONDS + NOTARY_TIMEOUT))
until xcodebuild -exportNotarizedApp -archivePath "$ARCHIVE" -exportPath "$DIST/release" >"$WORK/notarize.log" 2>&1; do
  grep -q "is processing" "$WORK/notarize.log" || { tail -30 "$WORK/notarize.log" >&2; fail "공증에 실패했습니다"; }
  [[ $SECONDS -lt $deadline ]] || fail "공증이 $((NOTARY_TIMEOUT / 60))분 안에 끝나지 않았습니다: $ARCHIVE"
  sleep 15
done

ZIP="$DIST/$APP_NAME-$VERSION-macos.zip"
echo "==> $ZIP"
rm -f "$ZIP"
ditto -c -k --keepParent "$RELEASE_APP" "$ZIP"

echo "==> 검증 (zip 을 풀어 확인)"
UNZIPPED="$WORK/unzipped"
rm -rf "$UNZIPPED"
ditto -x -k "$ZIP" "$UNZIPPED"
verify "$UNZIPPED/$APP_NAME.app"

echo "==> 완료: $APP_NAME $VERSION ($BUILD)"
echo "    앱:      $RELEASE_APP"
echo "    zip:     $ZIP ($(du -h "$ZIP" | cut -f1 | tr -d ' '))"
echo "    archive: $ARCHIVE"
echo "    SHA-256: $(shasum -a 256 "$ZIP" | cut -d' ' -f1)"
