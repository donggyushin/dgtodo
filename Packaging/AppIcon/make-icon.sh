#!/usr/bin/env bash
# 아이콘 소스(AppIcon.icon)의 체크 레이어를 다시 그리고, 예비용 AppIcon.icns 를 다시 만든다.
# AppIcon.icon 은 Icon Composer 형식이다. macOS 26 은 이 형식이어야 회색 판 없이 아이콘을 보여 준다.
# Xcode(actool)가 필요하다.
set -euo pipefail
cd "$(dirname "$0")"

swift make-icon.swift AppIcon.icon/Assets/check.png

tmp="$(mktemp -d)"
trap 'rm -rf "$tmp"' EXIT
xcrun actool AppIcon.icon --compile "$tmp" --platform macosx \
  --minimum-deployment-target 14.0 --app-icon AppIcon \
  --output-partial-info-plist "$tmp/partial.plist" >/dev/null

# actool 이 macOS 14·15 용으로 함께 만든 icns. Xcode 없는 환경의 빌드에서 이것을 쓴다.
cp "$tmp/AppIcon.icns" AppIcon.icns
echo "wrote $(pwd)/AppIcon.icns"
