# dgtodo 설치

- **Mac**: [Release 에서 내려받거나](#mac-내려받아-설치) [소스에서 빌드합니다](#mac-소스에서-빌드). macOS 14 이상, Apple silicon 과 Intel 을 모두 지원합니다.
- **iPhone**: App Store 나 Release 로 배포하지 않습니다. 유료 Apple Developer Program 계정이 있으면 [Xcode 로 직접 설치합니다](#iphone-xcode-로-설치). iOS 17 이상입니다.

할 일은 앱을 쓰는 사람 자신의 iCloud 에 저장됩니다. Release 의 앱을 내려받아 써도 **그 사람의 Apple 계정에 있는 private database** 에 저장되며, 개발자나 다른 사용자는 볼 수 없습니다.

## Mac: 내려받아 설치

1. [Releases](https://github.com/donggyushin/dgtodo/releases) 에서 `dgtodo-<버전>-macos.zip` 을 받습니다.
2. zip 을 더블클릭해 풉니다.
3. `dgtodo.app` 을 응용 프로그램(`/Applications`) 폴더로 옮깁니다.
4. 앱을 엽니다. 처음에는 인터넷에서 내려받은 앱인지 묻습니다. **열기**를 누릅니다.

Developer ID 로 서명하고 Apple 의 공증을 받은 앱이라 보안 설정을 바꿀 필요가 없습니다. "손상되었기 때문에 열 수 없습니다" 같은 경고가 나오면 열지 말고 zip 을 다시 받으세요.

새 버전으로 바꿀 때는 앱을 끄고 같은 방법으로 덮어씁니다. 할 일은 앱 밖에 저장되므로 그대로 남습니다.

## Mac: 소스에서 빌드

유료 Apple Developer Program 계정, Xcode 26 이상, [XcodeGen](https://github.com/yonaskolb/XcodeGen)(`brew install xcodegen`)이 필요합니다. 다른 팀이면 먼저 [자기 것으로 바꿀 값](#자기-것으로-바꿀-값)을 고칩니다.

| 명령 | 결과 | 쓰는 때 |
| --- | --- | --- |
| `scripts/release.sh` | Developer ID 로 서명·공증한 `dist/dgtodo-<버전>-macos.zip` | 배포할 때, 평소에 쓸 앱을 만들 때 |
| `scripts/release.sh --install` | 위에서 만든 앱을 `/Applications` 에 설치 | 평소에 쓸 앱을 설치할 때 |
| `scripts/build-app.sh` | 개발용으로 서명한 `dist/dgtodo.app` | 이 Mac 에서 빨리 확인할 때 |

`release.sh` 는 Developer ID Application 인증서가 키체인에 있어야 하고, 공증을 위해 앱을 Apple 에 올립니다. 비밀번호는 묻지 않습니다. Xcode > Settings > Accounts 에 로그인한 계정을 씁니다.

## iPhone: Xcode 로 설치

### 준비

1. Xcode > Settings > Accounts 에서 유료 Apple Developer Program 계정으로 로그인합니다. 무료 계정으로는 iCloud 와 push 권한을 쓸 수 없습니다.
2. 다른 팀이면 [자기 것으로 바꿀 값](#자기-것으로-바꿀-값)을 고칩니다.
3. iPhone 을 케이블로 연결하고 **이 컴퓨터를 신뢰**를 누릅니다.
4. iPhone 의 설정 > 개인정보 보호 및 보안 > **개발자 모드**를 켜고 다시 시동합니다. 이 항목은 iPhone 을 Xcode 에 한 번 연결해야 나타납니다.

### 설치

터미널에서 설치할 때:

```sh
scripts/install-ios.sh          # iPhone 이 한 대일 때
scripts/install-ios.sh <UDID>   # 여러 대일 때
```

Xcode 에서 설치할 때:

1. `xcodegen generate` 를 실행하고 `dgtodo.xcodeproj` 를 엽니다.
2. scheme 을 `dgtodo-iOS`, 실행할 기기를 자기 iPhone 으로 고릅니다.
3. Product > Scheme > Edit Scheme… > Run > Info 에서 **Build Configuration 을 Release 로** 바꿉니다.
4. Run(⌘R)을 누릅니다.

**반드시 Release 로 설치하세요.** Debug 로 설치한 앱은 다른 iCloud 환경을 써서, 배포한 Mac 앱과 동기화되지 않습니다. `install-ios.sh` 는 항상 Release 로 설치합니다.

개발용 서명은 최대 1년 뒤에 만료됩니다. 앱이 열리지 않으면 같은 방법으로 다시 설치합니다. 앱을 지우지 않고 덮어쓰면 할 일은 남습니다.

### 자기 것으로 바꿀 값

세 값은 다른 팀과 겹칠 수 없습니다. container 는 한번 만들면 지울 수 없으니 이름을 먼저 정하세요.

| 값 | 고칠 곳 |
| --- | --- |
| 팀 ID | `project.yml` 의 `DEVELOPMENT_TEAM` |
| bundle ID | `project.yml` 의 `PRODUCT_BUNDLE_IDENTIFIER` |
| iCloud container | `macOS/dgtodo.entitlements`, `iOS/dgtodo.entitlements`, `Shared/TodoStorage.swift` 의 `cloudKitContainerID` |

자기 container 를 쓰면 [스키마 배포](#관리자-cloudkit-스키마를-production-에-배포)도 직접 해야 합니다. Release 에서 받은 Mac 앱과는 container 가 달라 동기화되지 않으므로 Mac 앱도 직접 빌드합니다.

## iPhone: Firebase App Distribution 으로 배포

케이블 없이 설치하거나 다른 사람의 iPhone 에 보낼 때 씁니다. 관리자가 Mac 에서 올리고, 받는 사람은 초대 메일로 설치합니다.

```sh
npx firebase-tools@latest login                        # 처음 한 번
scripts/distribute-ios.sh --testers someone@example.com --notes "바뀐 것"
scripts/distribute-ios.sh --build-only                 # 올리지 않고 dist/dgtodo-<버전>-ios.ipa 만 만든다
```

- Ad Hoc 서명이라 **Apple Developer 계정에 등록된 iPhone 에만** 설치됩니다. 새 iPhone 은 계정의 Devices 에 UDID 를 등록한 뒤 스크립트를 다시 실행해야 합니다. 받는 사람이 초대 메일의 안내대로 Firebase 프로필을 설치하면 UDID 가 Firebase 콘솔에 나타납니다.
- 받는 사람은 iPhone 에서 초대 메일을 열어 수락하고 설치합니다. 앱이 열리지 않으면 설정 > 개인정보 보호 및 보안 > 개발자 모드를 켭니다.
- Release 구성(iCloud Production 환경)으로 만듭니다. 할 일은 받는 사람 자신의 iCloud 에 저장됩니다.
- 다른 Firebase 프로젝트로 보내려면 그 프로젝트에 bundle ID 가 같은 iOS 앱을 등록하고, 앱 ID 를 환경 변수 `DGTODO_FIREBASE_APP` 로 줍니다.
- 같은 버전을 다시 올릴 때는 `project.yml` 의 `CURRENT_PROJECT_VERSION` 을 올려야 받는 쪽에서 새 빌드로 구분됩니다.

## iCloud 동기화 조건

- Mac 과 iPhone 이 **같은 Apple 계정**으로 iCloud 에 로그인되어 있습니다.
- 두 기기에서 **iCloud Drive** 가 켜져 있고, iCloud 를 쓰는 앱 목록에서 dgtodo 가 꺼져 있지 않습니다.
- **iCloud 저장 공간에 여유**가 있습니다. 가득 차면 새 할 일이 서버에서 거절됩니다.
- 두 앱이 같은 iCloud 환경을 씁니다. Release 로 받거나 빌드한 앱끼리는 같습니다.
- 관리자가 [스키마를 Production 에 배포](#관리자-cloudkit-스키마를-production-에-배포)했습니다.

조건이 맞지 않아도 할 일은 기기 안에 저장되고 앱은 그대로 쓸 수 있습니다.

## 관리자: CloudKit 스키마를 Production 에 배포

container 마다 한 번, 그리고 저장하는 속성을 더할 때마다 합니다. **이것을 하지 않으면 배포한 앱은 기기 안에서만 동작하고 동기화되지 않습니다.**

> `iCloud.com.donggyushin.dgtodo` 의 스키마는 2026-12-22 에 Production 으로 배포했습니다. 아래 절차는 container 를 자기 것으로 바꿨거나 `TodoRecord` 에 속성을 더했을 때 다시 합니다.

1. iCloud 저장 공간을 비웁니다. Mac 에서는 `brctl quota` 로 남은 공간을 봅니다.
2. Development 스키마를 만듭니다. Xcode 에서 **Debug** 구성으로 앱을 실행합니다(`DGTODO_DATA` 는 주지 않습니다). 할 일을 하나 더하고 **완료로 체크**합니다. 값이 한 번도 들어가지 않은 속성은 스키마에 생기지 않으므로, 체크를 해야 완료 시각(`doneAt`)이 만들어집니다.
3. [CloudKit Console](https://icloud.developer.apple.com) 에서 자기 container 의 **Development** 환경을 고르고 Schema > Record Types 를 엽니다. `CD_TodoRecord` 에 다음 필드가 모두 있는지 봅니다.
   `CD_uuid`, `CD_title`, `CD_done`, `CD_createdAt`, `CD_doneAt`, `CD_order`, `CD_updatedAt`, `CD_copyID`
4. **Deploy Schema Changes…** 를 눌러 Production 에 배포합니다. 배포한 레코드 종류와 필드는 지우거나 이름을 바꿀 수 없습니다. 데이터는 옮겨지지 않고 스키마만 갑니다.
5. Release 앱을 다시 켜고, 다른 기기에 할 일이 나타나는지 봅니다.

2번에서 Mac 의 Debug 앱은 설치된 앱과 **같은 저장 파일**을 씁니다. 한 저장 파일을 두 환경에서 번갈아 쓸 때 이미 올린 항목이 다른 환경에도 다시 올라가는지는 확인하지 못했습니다. 이미 쓰는 할 일이 있는 Mac 보다는 새 사용자 계정이나 iCloud 에 로그인한 iPhone 시뮬레이터에서 하는 편이 안전합니다. 평소 개발할 때는 [DEVELOPMENT.md](DEVELOPMENT.md#실제-데이터를-건드리지-않고-실행하기) 처럼 `DGTODO_DATA` 로 데이터를 나눕니다.

## 문제 해결

### 동기화가 안 될 때

1. 두 기기에서 앱을 켜 두고 몇 분 기다립니다. 도착 시점은 iCloud 가 정합니다.
2. [동기화 조건](#icloud-동기화-조건)을 확인합니다.
3. 앱이 어느 환경을 쓰는지 확인합니다. Mac 에서 다음 명령의 결과에 `Production` 이 보여야 합니다.

   ```sh
   codesign -d --entitlements - /Applications/dgtodo.app 2>/dev/null | grep -A 3 icloud-container-environment
   ```

   iPhone 은 앱에서 볼 수 없습니다. 확실하지 않으면 Release 로 다시 설치합니다.
4. 관리자는 Production 에 스키마가 있는지 확인합니다.

### iCloud 저장 공간이 부족할 때

새 할 일은 기기 안에 저장되지만 다른 기기로 가지 않습니다. 이때 앱 헤더에 회색 iCloud 아이콘이 나타납니다(Mac 은 마우스를 올리면, iPhone 은 누르면 이유가 보입니다). 시스템 설정(iPhone 은 설정) > 자기 이름 > iCloud 에서 공간을 비우거나 늘린 뒤 앱을 완전히 종료했다가 다시 엽니다. 켜 둔 채로는 거절된 변경을 다시 보내지 않습니다. Mac 에서는 `brctl quota` 로 남은 공간을 볼 수 있습니다.

### 예전 할 일(todos.json) 옮기기

0.1.0 은 `~/Library/Application Support/dgtodo/todos.json` 에 저장했습니다. 그 파일이 있으면 Mac 앱이 켜질 때 한 번 옮기고, 원본은 그대로 둡니다. 다른 Mac 의 파일을 옮기려면 앱을 끄고 같은 위치에 복사한 뒤 앱을 켭니다.

한 번 옮긴 Mac 에서는 `~/Library/Application Support/com.donggyushin.dgtodo/todos.json-imported` 표시 때문에 다시 옮기지 않습니다. 다른 파일을 더 옮기려면 이 표시 파일을 지웁니다. 이미 있는 항목은 겹쳐 들어가지 않지만, 옮긴 뒤 지운 항목은 되살아납니다.

## 삭제

1. 앱을 끄고 `/Applications/dgtodo.app` 을 휴지통에 버립니다. iPhone 에서는 앱을 지웁니다.
2. 할 일까지 지우려면 아래 데이터도 지웁니다. **되돌릴 수 없습니다.**

| 데이터 | 위치 | 앱을 지우면 |
| --- | --- | --- |
| Mac 의 할 일 | `~/Library/Application Support/com.donggyushin.dgtodo/` | 남습니다 |
| 0.1.0 의 할 일(Mac) | `~/Library/Application Support/dgtodo/` | 남습니다 |
| iPhone 의 할 일 | 앱 안 | 함께 지워집니다 |
| iCloud 의 할 일 | 시스템 설정 > 자기 이름 > iCloud > 저장 공간 관리의 dgtodo | 남습니다 |

iCloud 데이터를 남겨 두면, 다시 설치했을 때 할 일이 돌아옵니다. iCloud 데이터를 지우면 같은 계정의 다른 기기에서도 할 일이 사라질 수 있습니다.
