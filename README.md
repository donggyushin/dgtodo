# dgtodo

아침에 할 일을 적고 하나씩 체크하는 작은 macOS 투두 앱입니다. (macOS 14 이상)

## 빌드

```sh
scripts/build-app.sh
```

`dist/dgtodo.app` 이 생깁니다. Swift 가 필요하고, 아이콘 컴파일에는 Xcode 26 이상을 권장합니다.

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

개발 중에는 `swift run` 으로 바로 띄울 수도 있습니다.

## 아이콘 다시 만들기

```sh
Packaging/AppIcon/make-icon.sh
```

아이콘 소스는 `Packaging/AppIcon/AppIcon.icon`(Icon Composer 형식)입니다. `make-icon.swift` 가 CoreGraphics 로 체크 레이어를 그리고, 배경 그라데이션은 `icon.json` 이 정합니다. 빌드할 때 `actool` 이 이것을 컴파일합니다. Xcode 가 없으면 예비용 `AppIcon.icns` 를 씁니다.
