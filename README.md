<p align="center">
  <img src="docs/images/banner.png" alt="dgtodo — Mac 과 iPhone 이 iCloud 로 이어지는 작은 투두 앱" width="100%">
</p>

<h1 align="center">dgtodo</h1>

<p align="center">
  아침에 할 일을 적고, 하나씩 체크하는 작은 투두 앱
</p>

<p align="center">
  <a href="https://github.com/donggyushin/dgtodo/releases/latest"><img src="https://img.shields.io/github/v/release/donggyushin/dgtodo?label=%EC%B5%9C%EC%8B%A0%20%EB%B2%84%EC%A0%84&color=5B4FE6" alt="최신 버전"></a>
  <img src="https://img.shields.io/badge/macOS-14%2B-8FA2FF?logo=apple&logoColor=white" alt="macOS 14 이상">
  <img src="https://img.shields.io/badge/iOS-17%2B-8FA2FF?logo=apple&logoColor=white" alt="iOS 17 이상">
  <img src="https://img.shields.io/badge/iCloud-%EB%8F%99%EA%B8%B0%ED%99%94-5B4FE6?logo=icloud&logoColor=white" alt="iCloud 동기화">
</p>

<p align="center">
  <a href="https://github.com/donggyushin/dgtodo/releases/latest"><b>⬇️ Mac 앱 내려받기</b></a>
  &nbsp;·&nbsp;
  <a href="INSTALL.md">설치 안내</a>
  &nbsp;·&nbsp;
  <a href="#-자주-묻는-질문">자주 묻는 질문</a>
</p>

<p align="center">
  <img src="docs/images/mac.png" alt="Mac 에서 실행한 dgtodo. 할 일 여섯 개 중 두 개를 끝낸 모습" width="366">
  &nbsp;&nbsp;
  <img src="docs/images/iphone.png" alt="iPhone 에서 실행한 dgtodo. 같은 목록이 보이는 모습" width="233">
</p>

## ✨ 이런 앱입니다

| | |
| --- | --- |
| ✅ **가볍게 적고 체크** | 창을 열면 바로 입력할 수 있습니다. 적고, 체크하고, 끝입니다. |
| ☁️ **iCloud 동기화** | 같은 Apple 계정의 Mac 과 iPhone 이 같은 목록을 봅니다. 가입이나 로그인 화면이 없습니다. |
| 🔒 **내 데이터는 내 iCloud 에** | 할 일은 내 기기와 내 iCloud 에만 저장됩니다. 개발자도 볼 수 없습니다. |
| ✈️ **오프라인에서도 동작** | 인터넷이나 iCloud 가 없어도 기기 안에서 그대로 쓸 수 있습니다. 연결되면 그때 동기화합니다. |
| 📊 **오늘의 진행 상황** | 몇 개 중 몇 개를 끝냈는지 숫자와 진행 바로 보여 줍니다. |

## 🚀 시작하기

### Mac

1. [Releases](https://github.com/donggyushin/dgtodo/releases/latest) 에서 `dgtodo-<버전>-macos.zip` 을 받습니다.
2. zip 을 더블클릭해 풉니다.
3. `dgtodo.app` 을 **응용 프로그램** 폴더로 옮깁니다.
4. 앱을 엽니다. 처음 열 때 내려받은 앱인지 물으면 **열기**를 누릅니다.

Apple 의 공증을 받은 앱이라 보안 설정을 바꿀 필요가 없습니다. macOS 14 이상에서 동작합니다.

### iPhone

iPhone 앱은 아직 App Store 에 없습니다. 지금은 Apple Developer 계정이 있는 사람이 직접 설치하거나, 관리자의 초대를 받아 설치합니다. 방법은 [설치 안내](INSTALL.md#iphone-xcode-로-설치)에 있습니다. iOS 17 이상에서 동작합니다.

## 📝 사용법

### Mac 에서

| 하고 싶은 일 | 방법 |
| --- | --- |
| 할 일 추가 | 맨 위 입력창에 적고 <kbd>Return</kbd> |
| 완료로 체크 | 왼쪽 동그라미를 클릭 |
| 내용 수정 | 할 일을 더블클릭 |
| 순서 바꾸기 | 할 일을 끌어서 옮기기 |
| 삭제 | 할 일을 오른쪽 클릭 → **삭제** (여러 개를 선택해 한 번에 지울 수도 있습니다) |
| 완료한 항목 모두 지우기 | 오른쪽 위 휴지통 아이콘, 또는 <kbd>⇧</kbd><kbd>⌘</kbd><kbd>⌫</kbd> |

### iPhone 에서

| 하고 싶은 일 | 방법 |
| --- | --- |
| 할 일 추가 | 화면 아래 입력 줄에 적기 |
| 완료로 체크 | 왼쪽 동그라미를 누르기 |
| 내용 수정 | 할 일의 글자를 누르기 |
| 순서 바꾸기 | 할 일을 길게 눌러 끌어서 옮기기 |
| 삭제 | 할 일을 왼쪽으로 밀기 |
| 완료한 항목 모두 지우기 | 위쪽의 지우기 버튼 (한 번 더 확인합니다) |

## ☁️ iCloud 동기화

따로 설정할 것은 없습니다. 아래 조건이 맞으면 자동으로 동기화됩니다.

- Mac 과 iPhone 이 **같은 Apple 계정**으로 iCloud 에 로그인되어 있습니다.
- 두 기기에서 **iCloud Drive** 가 켜져 있습니다.
- **iCloud 저장 공간**에 여유가 있습니다.

> [!NOTE]
> 동기화는 실시간이 아닙니다. 다른 기기에서 바꾼 내용이 도착하는 시점은 iCloud 가 정하며, 보통 몇 초에서 길게는 몇 분이 걸립니다.

### 화면에 아이콘이 보일 때

| 아이콘 | 뜻 | 할 일 |
| --- | --- | --- |
| 회색 iCloud 아이콘 | 동기화가 멈춰 있습니다. 할 일은 이 기기 안에 저장됩니다. | Mac 은 아이콘에 마우스를 올리고, iPhone 은 아이콘을 누르면 이유가 보입니다. |
| 주황색 경고 아이콘 | 할 일을 저장하지 못하고 있습니다. | 변경 내용이 사라질 수 있습니다. 앱을 종료했다가 다시 열어 보세요. |

## 💬 자주 묻는 질문

<details>
<summary><b>Mac 에 적었는데 iPhone 에 안 보입니다.</b></summary>

<br>

1. 두 기기에서 앱을 켜 두고 몇 분 기다립니다.
2. 두 기기가 같은 Apple 계정으로 iCloud 에 로그인되어 있는지 확인합니다.
3. 앱 위쪽에 회색 iCloud 아이콘이 있는지 봅니다. 있으면 그 이유를 확인합니다.
4. iCloud 저장 공간이 가득 찼다면 공간을 비운 뒤 **앱을 완전히 종료했다가 다시 엽니다.**

더 자세한 내용은 [문제 해결](INSTALL.md#문제-해결)에 있습니다.

</details>

<details>
<summary><b>내 할 일은 어디에 저장됩니까? 다른 사람이 볼 수 있습니까?</b></summary>

<br>

할 일은 내 기기와 **내 Apple 계정의 iCloud(개인 데이터베이스)** 에만 저장됩니다. 개발자나 다른 사용자는 볼 수 없습니다. 별도의 서버나 계정을 쓰지 않습니다.

</details>

<details>
<summary><b>iCloud 를 쓰지 않아도 됩니까?</b></summary>

<br>

됩니다. iCloud 에 로그인하지 않아도 기기 안에서는 그대로 쓸 수 있습니다. 나중에 로그인하면 그때부터 동기화합니다.

</details>

<details>
<summary><b>새 버전으로 바꾸면 할 일이 사라집니까?</b></summary>

<br>

사라지지 않습니다. 할 일은 앱 밖에 저장됩니다. 앱을 끄고 새 버전을 같은 자리에 덮어쓰면 됩니다.

</details>

<details>
<summary><b>앱을 지우고 싶습니다.</b></summary>

<br>

Mac 에서는 `dgtodo.app` 을 휴지통에 버립니다. 할 일 데이터까지 지우는 방법은 [삭제 안내](INSTALL.md#삭제)에 있습니다. 데이터 삭제는 되돌릴 수 없습니다.

</details>

## 📚 더 읽을거리

| 문서 | 내용 |
| --- | --- |
| [INSTALL.md](INSTALL.md) | 설치, iPhone 설치, 동기화 조건, 문제 해결, 삭제 |
| [DEVELOPMENT.md](DEVELOPMENT.md) | 개발자용. 빌드, 배포, 테스트, 저장 구조, 폴더 구성 |
| [Releases](https://github.com/donggyushin/dgtodo/releases) | 버전별 내려받기와 바뀐 내용 |

문제가 있거나 제안이 있으면 [Issues](https://github.com/donggyushin/dgtodo/issues) 에 남겨 주세요.
