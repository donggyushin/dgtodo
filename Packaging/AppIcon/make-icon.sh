#!/usr/bin/env bash
# 아이콘 소스(AppIcon.icon)의 체크 레이어를 다시 그린다. 컴파일은 Xcode 빌드가 한다.
# AppIcon.icon 은 Icon Composer 형식이다. macOS 26 은 이 형식이어야 회색 판 없이 아이콘을 보여 준다.
set -euo pipefail
cd "$(dirname "$0")"

swift make-icon.swift AppIcon.icon/Assets/check.png
