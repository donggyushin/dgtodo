#!/usr/bin/env bash
# 연결된 iPhone 에 Release 구성(iCloud Production 환경)으로 빌드해 설치한다.
# 사용법: scripts/install-ios.sh [기기 UDID]
#   UDID 를 주지 않으면 이 Mac 과 짝지은 iPhone 을 찾는다. 여러 대면 목록을 보이고 멈춘다.
#   그 iPhone 이 팀에 등록되어 있지 않으면 Xcode 가 등록한다.
set -euo pipefail

SCHEME="dgtodo-iOS"
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
cd "$ROOT"

fail() { echo "오류: $*" >&2; exit 1; }

device="${1:-}"
case "$device" in
  -h|--help) sed -n '2,5p' "$0"; exit 0 ;;
  -*) fail "알 수 없는 옵션: $device" ;;
esac
command -v xcodegen >/dev/null || fail "xcodegen 이 없습니다: brew install xcodegen"

if [[ -z "$device" ]]; then
  list="$(mktemp)"
  trap 'rm -f "$list"' EXIT
  xcrun devicectl list devices --json-output "$list" >/dev/null
  # 한 줄에 "UDID<탭>이름" 하나. 시뮬레이터는 뺀다.
  found="$(/usr/bin/python3 - "$list" <<'PY'
import json, sys
with open(sys.argv[1]) as file:
    devices = json.load(file)["result"]["devices"]
for device in devices:
    hardware = device["hardwareProperties"]
    if (hardware.get("reality") == "physical" and hardware.get("deviceType") == "iPhone"
            and device["connectionProperties"].get("pairingState") == "paired"):
        print(hardware["udid"], device["deviceProperties"].get("name", "iPhone"), sep="\t")
PY
)"
  [[ -n "$found" ]] || fail "iPhone 을 찾지 못했습니다. 케이블로 연결하고 잠금을 푼 뒤 '이 컴퓨터를 신뢰'를 누르세요"
  if [[ "$(wc -l <<<"$found")" -gt 1 ]]; then
    echo "$found" >&2
    fail "iPhone 이 여러 대입니다. UDID 를 인자로 주세요"
  fi
  device="${found%%$'\t'*}"
  echo "==> 기기: ${found#*$'\t'}"
fi

echo "==> xcodegen generate"
xcodegen generate --quiet

echo "==> xcodebuild (Release)"
DERIVED="$ROOT/.build/ios"
xcodebuild -quiet -project dgtodo.xcodeproj -scheme "$SCHEME" -configuration Release \
  -destination "id=$device" -derivedDataPath "$DERIVED" \
  -allowProvisioningUpdates -allowProvisioningDeviceRegistration build

echo "==> 설치"
xcrun devicectl device install app --device "$device" "$DERIVED/Build/Products/Release-iphoneos/dgtodo.app"
echo "==> 완료. iPhone 에서 dgtodo 를 여세요."
