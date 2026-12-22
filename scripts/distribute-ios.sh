#!/usr/bin/env bash
# iPhone 앱을 Ad Hoc 으로 서명해 Firebase App Distribution 에 올리고 테스터에게 배포한다.
# 사용법: scripts/distribute-ios.sh --testers <이메일,이메일> [--notes "<배포 설명>"]
#         scripts/distribute-ios.sh --groups <그룹,그룹>     [--notes "<배포 설명>"]
#         scripts/distribute-ios.sh --build-only            ipa 만 만들고 올리지 않는다(dist/dgtodo-<버전>-ios.ipa).
# 환경 변수: DGTODO_FIREBASE_APP   Firebase 의 iOS 앱 ID. 다른 Firebase 프로젝트로 보낼 때 준다.
# 설치할 수 있는 기기는 Apple Developer 계정에 등록된 iPhone 뿐이다. 기기를 새로 등록했으면 다시 실행한다.
# Firebase 로그인은 미리 해 둔다: npx firebase-tools@latest login
set -euo pipefail

SCHEME="dgtodo-iOS"
ICLOUD_ENVIRONMENT="Production"
FIREBASE_APP="${DGTODO_FIREBASE_APP:-1:874633911294:ios:6b470532eb94e9b681beaf}"
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
cd "$ROOT"

WORK="$ROOT/.build/distribute-ios"
DIST="$ROOT/dist"

fail() { echo "오류: $*" >&2; exit 1; }

# run <로그 이름> <명령...>: 출력은 로그에 두고, 실패하면 끝부분을 보인다.
run() {
  local log="$WORK/$1.log"; shift
  "$@" >"$log" 2>&1 || { tail -30 "$log" >&2; fail "실패했습니다. 전체 로그: $log"; }
}

# 설치된 firebase 가 지금 Node 에서 실행되지 않을 수 있어, 안 되면 npx 로 최신판을 쓴다.
firebase_cli() {
  if command -v firebase >/dev/null && firebase --version >/dev/null 2>&1; then
    firebase "$@"
  else
    npx -y firebase-tools@latest "$@"
  fi
}

testers=""
groups=""
notes=""
build_only=0
while [[ $# -gt 0 ]]; do
  case "$1" in
    --testers) [[ $# -ge 2 ]] || fail "--testers 에 이메일을 주세요"; testers="$2"; shift ;;
    --groups) [[ $# -ge 2 ]] || fail "--groups 에 그룹 이름을 주세요"; groups="$2"; shift ;;
    --notes) [[ $# -ge 2 ]] || fail "--notes 에 설명을 주세요"; notes="$2"; shift ;;
    --build-only) build_only=1 ;;
    -h|--help) sed -n '2,8p' "$0"; exit 0 ;;
    *) fail "알 수 없는 옵션: $1" ;;
  esac
  shift
done
if [[ $build_only -eq 0 && -z "$testers" && -z "$groups" ]]; then
  fail "--testers 나 --groups 로 받을 사람을 정하세요(올리지 않으려면 --build-only)"
fi

command -v xcodegen >/dev/null || fail "xcodegen 이 없습니다: brew install xcodegen"
[[ -z "$(git status --porcelain 2>/dev/null)" ]] || echo "주의: 커밋하지 않은 변경이 들어갑니다" >&2
mkdir -p "$WORK" "$DIST"

echo "==> xcodegen generate"
xcodegen generate --quiet

echo "==> archive (Release)"
ARCHIVE="$WORK/$SCHEME.xcarchive"
rm -rf "$ARCHIVE"
run archive xcodebuild -project dgtodo.xcodeproj -scheme "$SCHEME" -configuration Release \
  -destination "generic/platform=iOS" -derivedDataPath "$WORK/DerivedData" \
  -archivePath "$ARCHIVE" -allowProvisioningUpdates archive

archived_value() { /usr/libexec/PlistBuddy -c "Print :ApplicationProperties:$1" "$ARCHIVE/Info.plist"; }
VERSION="$(archived_value CFBundleShortVersionString)"
BUILD="$(archived_value CFBundleVersion)"
TEAM="$(archived_value Team)"
echo "    dgtodo $VERSION ($BUILD), 커밋 $(git rev-parse --short HEAD 2>/dev/null || echo '?')"

echo "==> Ad Hoc 서명"
OPTIONS="$WORK/ExportOptions.plist"
cat >"$OPTIONS" <<PLIST
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
	<key>method</key>
	<string>release-testing</string>
	<key>signingStyle</key>
	<string>automatic</string>
	<key>teamID</key>
	<string>$TEAM</string>
	<key>iCloudContainerEnvironment</key>
	<string>$ICLOUD_ENVIRONMENT</string>
</dict>
</plist>
PLIST
rm -rf "$WORK/export"
run export xcodebuild -exportArchive -archivePath "$ARCHIVE" -exportOptionsPlist "$OPTIONS" \
  -exportPath "$WORK/export" -allowProvisioningUpdates

IPA="$DIST/dgtodo-$VERSION-ios.ipa"
mv -f "$WORK/export/dgtodo.ipa" "$IPA"

echo "==> 검증"
UNZIPPED="$WORK/unzipped"
rm -rf "$UNZIPPED"
unzip -q "$IPA" -d "$UNZIPPED"
APP="$UNZIPPED/Payload/dgtodo.app"
codesign --verify --strict "$APP"
codesign -d --entitlements - --xml "$APP" 2>/dev/null >"$WORK/entitlements.plist"
actual="$(/usr/libexec/PlistBuddy -c "Print :com.apple.developer.icloud-container-environment" "$WORK/entitlements.plist")"
[[ "$actual" == "$ICLOUD_ENVIRONMENT" ]] || fail "iCloud 환경이 $ICLOUD_ENVIRONMENT 이 아닙니다: $actual"
security cms -D -i "$APP/embedded.mobileprovision" >"$WORK/profile.plist" 2>/dev/null
devices="$(/usr/libexec/PlistBuddy -c "Print :ProvisionedDevices" "$WORK/profile.plist" | grep -c '^    ' || true)"
echo "    iCloud 환경 $actual, 설치할 수 있는 등록 기기 ${devices}대"
[[ "$devices" -gt 0 ]] || fail "등록된 기기가 없습니다. Apple Developer 계정에 iPhone 을 등록하세요"
echo "    ipa: $IPA ($(du -h "$IPA" | cut -f1 | tr -d ' '))"

if [[ $build_only -eq 1 ]]; then
  echo "==> 완료(올리지 않음)"
  exit 0
fi

echo "==> Firebase App Distribution 에 올리기"
args=(appdistribution:distribute "$IPA" --app "$FIREBASE_APP")
[[ -z "$testers" ]] || args+=(--testers "$testers")
[[ -z "$groups" ]] || args+=(--groups "$groups")
[[ -z "$notes" ]] || args+=(--release-notes "$notes")
firebase_cli "${args[@]}"
echo "==> 완료: dgtodo $VERSION ($BUILD)"
