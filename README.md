# dgtodo

아침에 할 일을 적고 하나씩 체크하는 작은 macOS 투두 앱입니다. (macOS 14 이상)

## 준비

Xcode 26 이상과 [XcodeGen](https://github.com/yonaskolb/XcodeGen)이 필요합니다.

```sh
brew install xcodegen
```

`dgtodo.xcodeproj` 는 저장소에 없습니다. `project.yml` 을 고치거나 파일을 더하고 뺀 뒤에는 `xcodegen generate` 로 다시 만듭니다. 개발 팀 ID, bundle ID, 버전은 `project.yml` 맨 위 `settings` 에서 바꿉니다. 서명에는 그 팀의 Apple Development 인증서가 필요합니다.

## 빌드

```sh
scripts/build-app.sh
```

프로젝트를 만들고 Release 로 빌드해 `dist/dgtodo.app` 에 둡니다.

## 설치

```sh
scripts/build-app.sh --install
```

`/Applications/dgtodo.app` 에 복사합니다. 기존 앱은 덮어씁니다. 다른 폴더에 설치하려면 `--dest ~/Applications` 처럼 폴더를 줍니다.

## 실행

```sh
open dist/dgtodo.app          # 빌드만 했을 때
open /Applications/dgtodo.app   # 설치했을 때
```

개발 중에는 Xcode 에서 띄웁니다. macOS 앱은 `dgtodo`, iOS 앱은 `dgtodo-iOS` scheme 입니다.

```sh
xcodegen generate
open dgtodo.xcodeproj
```

할 일은 `~/Library/Application Support/dgtodo/todos.json` 에 저장합니다. 환경 변수 `DGTODO_DATA` 로 다른 파일을 지정할 수 있습니다.

## 테스트

```sh
xcodegen generate
xcodebuild -project dgtodo.xcodeproj -scheme dgtodo -destination 'platform=macOS' test
```

## 폴더

- `Shared/`: 두 앱이 함께 쓰는 코드(`TodoItem`, `TodoStore`). AppKit·UIKit 을 import 하지 않습니다.
- `macOS/`: macOS 앱
- `iOS/`: iOS 앱(아직 뼈대입니다)
- `Tests/`: `Shared/` 단위 테스트

## 아이콘 다시 만들기

```sh
Packaging/AppIcon/make-icon.sh
```

아이콘 소스는 `Packaging/AppIcon/AppIcon.icon`(Icon Composer 형식)입니다. `make-icon.swift` 가 CoreGraphics 로 체크 레이어를 그리고, 배경 그라데이션은 `icon.json` 이 정합니다. macOS 앱과 iOS 앱이 같은 소스를 쓰고, Xcode 가 빌드할 때 컴파일합니다.
