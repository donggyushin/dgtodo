# dgtodo

아침에 할 일을 적고 하나씩 체크하는 작은 macOS 투두 앱입니다. (macOS 14 이상)

## 빌드

```sh
scripts/build-app.sh
```

`dist/dgtodo.app` 이 생깁니다. Xcode Command Line Tools(Swift)가 필요합니다.

## 설치

```sh
scripts/build-app.sh --install
```

`~/Applications/dgtodo.app` 에 복사합니다. 기존 앱은 덮어씁니다.

## 실행

```sh
open dist/dgtodo.app          # 빌드만 했을 때
open ~/Applications/dgtodo.app  # 설치했을 때
```

개발 중에는 `swift run` 으로 바로 띄울 수도 있습니다.

## 아이콘 다시 만들기

```sh
Packaging/AppIcon/make-icon.sh
```

`make-icon.swift` 가 CoreGraphics 로 1024px PNG 를 그리고, `sips`·`iconutil` 로 `AppIcon.icns` 를 만듭니다.
