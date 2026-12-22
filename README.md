# dgtodo

아침에 할 일을 적고 하나씩 체크하는 작은 투두 앱입니다. (macOS 14, iOS 17 이상) 같은 Apple 계정의 Mac 과 iPhone 이 iCloud 로 같은 목록을 봅니다.

**설치 방법은 [INSTALL.md](INSTALL.md) 에 있습니다.** Mac 앱은 [Releases](https://github.com/donggyushin/dgtodo/releases) 에서 받고, iPhone 앱은 Xcode 로 직접 설치합니다. 아래는 개발할 때 필요한 내용입니다.

## 준비

Xcode 26 이상과 [XcodeGen](https://github.com/yonaskolb/XcodeGen)이 필요합니다.

```sh
brew install xcodegen
```

`dgtodo.xcodeproj` 는 저장소에 없습니다. `project.yml` 을 고치거나 파일을 더하고 뺀 뒤에는 `xcodegen generate` 로 다시 만듭니다. 개발 팀 ID, bundle ID, 버전은 `project.yml` 맨 위 `settings` 에서 바꿉니다. 서명에는 그 팀의 Apple Development 인증서가 필요합니다. iCloud 와 push 권한 때문에 유료 Apple Developer Program 팀이어야 하고, Xcode 에 그 계정으로 로그인되어 있어야 합니다.

## 빌드

```sh
scripts/build-app.sh
```

프로젝트를 만들고 Release 로 빌드해 `dist/dgtodo.app` 에 둡니다. 개발용으로 서명하므로 이 Mac 에서 확인할 때만 씁니다. `--install` 을 주면 `/Applications/dgtodo.app` 에, `--dest ~/Applications` 처럼 폴더를 주면 그 폴더에 복사합니다. 기존 앱은 덮어씁니다.

## 배포

```sh
scripts/release.sh             # 서명·공증한 dist/dgtodo-<버전>-macos.zip 을 만든다
scripts/release.sh --install   # 방금 만든 앱을 /Applications 에 설치한다
scripts/install-ios.sh         # 연결된 iPhone 에 Release 로 설치한다
scripts/distribute-ios.sh --testers <이메일>   # iPhone 앱을 Firebase App Distribution 으로 배포한다
```

버전은 `project.yml` 의 `MARKETING_VERSION` 과 `CURRENT_PROJECT_VERSION` 에서 올립니다. `release.sh` 는 Developer ID Application 인증서와 Xcode 에 로그인한 팀 계정이 필요합니다. 공증을 위해 앱을 Apple 에 올립니다.

## 실행

```sh
open dist/dgtodo.app          # 빌드만 했을 때
open /Applications/dgtodo.app # 설치했을 때
```

개발 중에는 Xcode 에서 띄웁니다. macOS 앱은 `dgtodo`, iOS 앱은 `dgtodo-iOS` scheme 입니다.

```sh
xcodegen generate
open dgtodo.xcodeproj
```

### 실제 데이터를 건드리지 않고 실행하기

환경 변수 `DGTODO_DATA` 를 주면 iCloud 를 끄고 그 경로에만 저장합니다. `/tmp/dgtodo/todos.json` 을 주면 `/tmp/dgtodo/todos.store` 에 저장하고, 그 JSON 파일이 있으면 처음 한 번 옮겨 옵니다. 개발 중에는 Xcode scheme 의 환경 변수에 넣어 씁니다.

```sh
DGTODO_DATA=/tmp/dgtodo/todos.json dist/dgtodo.app/Contents/MacOS/dgtodo
```

## 저장과 iCloud

- 기기 안의 `Application Support/com.donggyushin.dgtodo/todos.store`(SwiftData)에 저장하고, 사용자의 iCloud private database 와 동기화합니다.
- iCloud 에 로그인하지 않아도 기기 안에서는 그대로 쓸 수 있습니다. 로그인하면 그때 동기화합니다.
- 다른 기기의 변경은 앱이 켜져 있는 동안에도 들어옵니다. 도착 시점은 iCloud 가 정하므로 몇 초 이상 걸릴 수 있습니다.
- 저장소를 열지 못하거나 저장에 실패하면 주황색 경고가 보입니다(macOS 는 날짜 옆, iOS 는 날짜 아래).
- iCloud 저장 공간이 가득 차면 기기 안에는 저장되지만 다른 기기로 가지 않습니다. 이때 헤더에 회색 iCloud 아이콘이 나타나 이유를 알려 줍니다(로그아웃, 네트워크 끊김 등 다른 동기화 문제도 같습니다). 공간을 확보한 뒤에는 앱을 종료했다가 다시 열어야 동기화가 이어집니다. Mac 에서는 `brctl quota` 로 남은 공간을 볼 수 있습니다.
- macOS 에서 예전 `~/Library/Application Support/dgtodo/todos.json` 이 있으면 첫 실행 때 한 번 옮깁니다. 원본 파일은 고치거나 지우지 않습니다.

### 다른 팀으로 빌드할 때

container 이름은 한번 만들면 지울 수 없고 다른 팀과 겹칠 수 없습니다. 다음을 함께 바꿉니다.

1. `project.yml` 의 `DEVELOPMENT_TEAM` 과 `PRODUCT_BUNDLE_IDENTIFIER`
2. `macOS/dgtodo.entitlements` 와 `iOS/dgtodo.entitlements` 의 container
3. `Shared/TodoStorage.swift` 의 `cloudKitContainerID`

`-allowProvisioningUpdates` 로 빌드하거나 Xcode 에서 열면 App ID 와 container 가 그 팀에 등록됩니다. 만든 직후에는 서버가 container 를 찾지 못해 `Bad Container` 오류가 잠시 날 수 있습니다.

### Development 와 Production

CloudKit 데이터베이스는 두 환경으로 나뉘고 서로 데이터가 보이지 않습니다.

- **Development**: Debug 구성이 씁니다. 스키마는 처음 저장할 때 자동으로 생깁니다.
- **Production**: Release 구성이 씁니다. 개발용으로 서명한 `build-app.sh` 와 `install-ios.sh`, Developer ID 로 배포한 앱이 모두 같습니다. 배포 전에 [스키마를 Production 으로 배포](INSTALL.md#관리자-cloudkit-스키마를-production-에-배포)해야 합니다. 배포한 뒤에는 `TodoRecord` 의 속성 이름을 바꾸거나 지울 수 없습니다.

환경은 `project.yml` 의 `DGTODO_ICLOUD_ENVIRONMENT` 가 정하고 두 entitlements 파일에 들어갑니다. push 권한(`aps-environment`)은 개발용 서명에서 `development` 만 쓸 수 있어 구성별로 나누지 않습니다. Developer ID 로 내보낼 때 Xcode 가 `production` 으로 바꿉니다.

## 테스트

```sh
xcodegen generate
xcodebuild -project dgtodo.xcodeproj -scheme dgtodo -destination 'platform=macOS' test
```

## 폴더

- `Shared/`: 두 앱이 함께 쓰는 코드. `TodoItem` 은 화면이 쓰는 값, `TodoRecord` 는 저장하는 모델, `TodoStorage` 는 저장 위치, `TodoStore` 는 목록입니다. AppKit·UIKit 을 import 하지 않습니다.
- `macOS/`: macOS 앱
- `iOS/`: iPhone 앱
- `Tests/`: `Shared/` 단위 테스트

## 아이콘 다시 만들기

```sh
Packaging/AppIcon/make-icon.sh
```

아이콘 소스는 `Packaging/AppIcon/AppIcon.icon`(Icon Composer 형식)입니다. `make-icon.swift` 가 CoreGraphics 로 체크 레이어를 그리고, 배경 그라데이션은 `icon.json` 이 정합니다. macOS 앱과 iOS 앱이 같은 소스를 쓰고, Xcode 가 빌드할 때 컴파일합니다.
