# Switch

[English](README.md) | [日本語](README.ja.md) | [简体中文](README.zh-CN.md) | **한국어**

**macOS 메뉴 막대 윈도우 전환 앱. 원하는 윈도우를 이름으로 찾아 클릭 한 번으로 이동하세요.**

프로젝트를 여러 개 열어 두면 비슷비슷한 윈도우 사이에서 원하는 것을 찾아 헤매게 됩니다. Switch는 모든 앱의 윈도우를 이름으로 보여 줍니다. Word는 문서 이름으로, VS Code는 워크스페이스 이름으로 표시합니다. 하나를 클릭하면 화면을 가득 채우고, 같은 앱의 나머지 윈도우는 최소화됩니다. Shift를 누른 채 여러 개를 선택하면 나란히 배치됩니다.

![Switch 동작 화면](Resources/demo.gif)

## 사용 방법

메뉴 막대 아이콘을 클릭하고, 왼쪽에서 앱을, 오른쪽에서 윈도우를 선택합니다.

- **클릭** — 해당 윈도우만 화면 가득 표시합니다
- **Shift+클릭** — 여러 개를 선택합니다. 클릭한 순서대로 번호가 붙고, Shift에서 손을 떼면 왼쪽부터 나란히 배치됩니다
- **Delete** — 선택한 앱을 해당 앱의 종료 메뉴와 같은 방식으로 종료합니다. 저장하지 않은 작업을 묻는 경우 직접 답할 수 있습니다
- **Esc** — 패널을 닫습니다
- **다음 윈도우 단축키**(시스템 설정에서 바꾸지 않았다면 ``Command+` ``) — 표시된 윈도우 수와 관계없이 이 패널이 열립니다. 이 단축키는 macOS 대신 Switch가 받으며, 다른 앱에서 암호 입력란이 열려 있는 동안에도 사용할 수 있습니다. 다시 누르면 다음 행으로, Shift를 함께 누르면 이전 행으로 이동하며, 위아래 화살표 키도 사용할 수 있습니다. 영문자나 숫자를 누르면 해당 문자로 시작하는 행으로 이동하고, 같은 문자를 다시 누르면 다음 행으로 이동합니다. 키에서 손을 떼면 해당 윈도우를 표시합니다

선택한 앱만 변경됩니다. 최소화된 윈도우를 선택하면 복원되고, 해당 앱의 다른 윈도우는 최소화됩니다. 화면을 채우는 동작과 최소화는 [설정](#설정)에서 각각 끌 수 있습니다.

대부분의 앱은 현재 Space의 윈도우와 최소화된 윈도우를 제목으로 표시합니다.

## VS Code 지원

여러 프로젝트를 동시에 작업하고 있나요? Switch는 VS Code 윈도우를 워크스페이스 이름으로 표시합니다. 윈도우 제목으로는 구분할 수 없는 제목 없는 워크스페이스도 마찬가지입니다. 다른 Space에 있는 윈도우도 목록에 나타나며, 선택하면 바로 이동합니다.

빈 윈도우처럼 워크스페이스가 없는 윈도우는 별도의 **Other Windows** 영역에 표시됩니다.

![Switch로 VS Code 워크스페이스를 전환하는 모습](Resources/demo2.gif)

Switch는 선택한 윈도우만 표시하고 나머지는 최소화합니다. 그런 다음 다음 윈도우 단축키(기본값 ``Command+` ``)를 누르면 최소화된 윈도우로 키보드만으로 전환할 수 있습니다.

![키보드로 최소화된 VS Code 윈도우로 전환하는 모습](Resources/demo3.gif)

## 고정한 윈도우 순환

많은 윈도우 중 지금 작업 중인 몇 개를 고정하세요. 다음 윈도우 단축키(기본값 ``Command+` ``)는 앱에 다른 윈도우가 몇 개 있든 고정한 윈도우 사이만 순환합니다. 키 하나로 작업 중인 윈도우를 오갈 수 있습니다. 윈도우를 고정하려면 패널에서 윈도우 행 왼쪽의 핀을 클릭하세요. 같은 앱의 윈도우를 2개 이상 고정하세요.

<img src="Resources/pinned-cycle.svg" alt="다음 윈도우 단축키를 누를 때마다 kilo-app, server, Welcome, kilo-app 순으로 돌고, 고정하지 않은 윈도우는 건너뛰는 모습" width="620">

패널에서는 주황색 선이 고정한 윈도우를 잇고 첫 번째 윈도우로 돌아감을 나타냅니다. 위아래 화살표 키와 영문자, 숫자로는 모든 행으로 이동할 수 있습니다.

<img src="Resources/pinned-windows.png" alt="주황색 선이 고정한 윈도우 3개를 잇고, 단축키가 다음 윈도우를 선택한 모습" width="350">

## 설정

메뉴 막대 아이콘 오른쪽 클릭의 `Settings` 또는 패널 오른쪽 아래의 톱니바퀴에서 바꿀 수 있습니다. 변경 사항은 바로 적용되고 다시 시작해도 유지됩니다.

| 메뉴 막대 아이콘 오른쪽 클릭 | 패널 오른쪽 아래의 톱니바퀴 |
| --- | --- |
| <img src="Resources/settings-menubar.png" alt="오른쪽 클릭 메뉴에서 Settings를 열어 모든 설정이 나열된 모습" width="463"> | <img src="Resources/settings-menu.png" alt="톱니바퀴에서 연 설정 메뉴" width="300"> |

| 설정 | 기본값 | 의미 | 유용한 경우 |
| --- | --- | --- | --- |
| `Arrange Windows Automatically` | 켬 | 선택한 윈도우를 화면에 맞춤(여러 개면 나란히 배치) | 와이드 디스플레이나 Apple Vision Pro 가상 디스플레이에서 끄면 윈도우의 크기와 위치를 유지 |
| `Center Windows on Display` | 끔 | 전환할 때마다 선택한 윈도우를 크기를 유지한 채 디스플레이 중앙으로 이동(여러 개면 나란히 놓은 전체를 중앙에 배치). 켜면 `Arrange Windows Automatically`가 꺼지며, 반대도 마찬가지 | Apple Vision Pro 가상 디스플레이나 와이드 디스플레이에서 윈도우 크기를 바꾸지 않고 정면으로 가져오고 싶을 때 켜기 |
| `Minimize Other Windows` | 켬 | 같은 앱의 다른 윈도우를 Dock으로 보냄 | 다른 윈도우도 보면서 작업할 때 끄기 |
| `Show Panel in Center of Display` | 끔 | 패널을 아이콘 아래가 아닌 디스플레이 중앙에 열기 | 와이드 디스플레이처럼 아이콘이 작업 위치에서 멀 때 켜기 |
| `App Menu in Menu Bar` | `Off` | 앞에 있는 앱의 메뉴 제목을 메뉴 막대 중앙에도 표시. 클릭하면 그 메뉴가 열리고, 선택한 항목은 앱에서 실행됨. 실제 메뉴에서 ⌥ 등을 누를 때만 나오는 항목은 Apple 메뉴, macOS가 모든 앱에 추가하는 항목, 앱 자체 인터페이스 파일에 표시된 항목이면 실제 메뉴처럼 숨김. 그 밖의 그런 항목은 항상 나열함. Switch가 이미 쓰는 손쉬운 사용 권한으로 동작하며, 권한이 없으면 아무것도 표시하지 않음. 하위 메뉴에서 표시 위치를 고르면 켜짐: `Automatic`(메뉴 막대 중앙이 비어 있으면 그곳에, 실제 메뉴 등과 겹치면 메뉴 막대 바로 아래에 유리 배경으로 표시. 노치가 있는 화면에서는 실제 메뉴가 가까우므로 표시하지 않음. 앞쪽 윈도우가 있는 화면마다 판정), `In Menu Bar`, `Below Menu Bar on Glass` | 와이드 디스플레이나 Apple Vision Pro 가상 디스플레이에서 실제 메뉴가 왼쪽 끝이라 멀 때 켜기 |

| | |
| --- | --- |
| `Arrange Windows Automatically` | <img src="Resources/settings-arrange.svg" alt="Arrange Windows Automatically" width="520"> |
| `Minimize Other Windows` | <img src="Resources/settings-minimize.svg" alt="Minimize Other Windows" width="520"> |
| `Show Panel in Center of Display` | <img src="Resources/settings-center.svg" alt="Show Panel in Center of Display" width="520"> |

## 편리한 기능

- **표시 중인 윈도우 확인** — 최소화되지 않은 윈도우는 나란히 표시한 것을 포함해 색으로 강조됩니다
- **앱별로 Switch 끄기** — 앱 행 왼쪽의 스위치를 끄면 Switch는 그 앱에 관여하지 않습니다. 그 앱이 앞에 있는 동안 다음 윈도우 단축키는 macOS 본래대로 동작하고, 패널에서도 그 윈도우를 전환, 정렬, 최소화하지 않습니다. 끈 앱은 목록 아래로 이동하고 아이콘이 회색이 됩니다. 처음에는 모든 앱이 켜져 있습니다<br>
  <img src="Resources/app-switch-off.png" alt="목록 아래로 이동한 꺼진 Google Chrome과, 흐리게 표시된 윈도우 위에 Switch가 꺼져 있음을 알리는 카드" width="600">
- **자주 쓰는 윈도우 고정** — 고정한 윈도우는 앱의 목록 맨 위에 유지되며, 다시 시작해도 그대로입니다
- **바로 열림** — 패널이 즉시 나타나고 앱의 응답에 따라 업데이트되므로, 바쁜 앱 때문에 기다리지 않습니다
- **내용에 맞는 높이** — 패널은 목록에 필요한 만큼의 높이가 됩니다
- **Liquid Glass** — 패널에 macOS 표준 글래스를 사용합니다
- **로그인 시 실행** — 처음 실행할 때부터 켜져 있습니다. 오른쪽 클릭 메뉴의 `Launch at Login`에서 끌 수 있습니다

## 앱 메뉴를 눈앞에

와이드 디스플레이나 Apple Vision Pro 가상 디스플레이에서는 메뉴 막대가 길게 늘어나, 앱 메뉴가 화면 **맨 왼쪽**에 동떨어져 있습니다. **'파일'이나 '편집'을 쓸 때마다 포인터를 화면 끝까지 한참 옮겼다가 다시 돌아와야 합니다.**

Switch는 지금 쓰는 앱의 메뉴를 메뉴 막대 중앙에도 보여 줍니다.

<p>
<b>메뉴 막대 중앙에 표시</b><br>
메뉴 제목을 클릭하면 익숙한 메뉴가 그 자리에서 열립니다.<br>
<img src="Resources/app-menu-in-menubar.png" alt="메뉴 막대 중앙에 표시된 VS Code의 메뉴: Code, File, Edit, Selection, View, Go, Run, Terminal, Window, Help" width="620">
</p>

<p>
<b>메뉴 막대 아래에 유리 배경으로 표시</b><br>
<code>Below Menu Bar on Glass</code>를 고르면 메뉴 막대 바로 아래의 유리 띠에 표시합니다(그림은 노치가 있는 MacBook 화면). <code>Automatic</code>에서는 노치가 있는 화면에 표시하지 않습니다.<br>
<img src="Resources/app-menu-on-glass.png" alt="원래 메뉴는 왼쪽 끝에 그대로 있고, 화면 중앙의 메뉴 막대 바로 아래 유리 띠에 표시된 StarUML의 메뉴" width="820">
</p>

<p>
<b>켜는 방법</b><br>
<a href="#설정">설정</a>의 <code>App Menu in Menu Bar</code>에서 표시 위치를 고르세요. <code>Automatic</code>을 고르면 화면마다 알아서 정합니다. 처음에는 꺼져 있습니다.<br>
<img src="Resources/app-menu-settings.png" alt="설정의 App Menu in Menu Bar와 Off, Automatic, In Menu Bar, Below Menu Bar on Glass 선택지" width="420">
</p>

## 개인정보 보호 및 보안

외부 라이브러리에 의존하지 않으며, 네트워크에 연결하는 기능도 없습니다. macOS는 샌드박스 앱이 다른 앱의 윈도우를 제어하는 것을 허용하지 않으므로, Switch는 샌드박스를 사용하지 않고 App Store 외부에서 배포됩니다. 릴리스 버전은 Apple의 코드 서명과 공증을 받았습니다.

Switch는 윈도우를 읽고 배치하기 위해 손쉬운 사용 권한이 필요하며, 실행할 때 권한을 요청합니다. 허용하면 다시 시작하지 않아도 바로 사용할 수 있습니다.

비공개 API는 하나만 사용합니다. 손쉬운 사용 윈도우를 윈도우 번호와 연결하는 `_AXUIElementGetWindow`입니다.

## pterm 지원

하나의 윈도우에서 여러 터미널을 관리하는 터미널 앱 [pterm](https://github.com/pontasan/pterm)을 기본 지원합니다.

pterm 받기: https://github.com/pontasan/pterm

## 시스템 요구 사항

- macOS 26 (Tahoe) 이상
- Apple 실리콘

## 설치

1. 최신 [릴리스](../../releases)에서 `switch-darwin-arm64.zip`을 다운로드합니다.
2. zip 파일을 이중 클릭하여 압축을 풉니다.
3. `Switch.app`을 '응용 프로그램' 폴더로 드래그합니다.
4. `Switch.app`을 엽니다. Dock 아이콘이나 윈도우가 없으므로 메뉴 막대에서 아이콘을 찾으세요.

### 손쉬운 사용 권한 허용

Switch는 윈도우를 읽고 배치하기 위해 손쉬운 사용 권한이 필요합니다. 처음 실행할 때 macOS가 권한을 요청하므로, 해당 대화상자에서 시스템 설정을 열고 목록에서 **Switch**를 켭니다.

**macOS 27**에서 직접 이동하는 방법은 다음과 같습니다.

1. Apple 메뉴를 열고 **시스템 설정**을 선택합니다.
2. 사이드바에서 **개인정보 보호 및 보안**을 클릭합니다.
3. **기기 제어 및 데이터 접근**을 클릭합니다.
4. 목록에서 **Switch**를 켭니다.

**macOS 26**에서 직접 이동하는 방법은 다음과 같습니다.

1. Apple 메뉴를 열고 **시스템 설정**을 선택합니다.
2. 사이드바에서 **개인정보 보호 및 보안**을 클릭합니다.
3. **손쉬운 사용**을 클릭합니다.
4. 목록에서 **Switch**를 켭니다.

대화상자를 닫은 경우 메뉴 막대 아이콘을 클릭하고 패널의 **Open Settings**를 사용하면 다시 표시됩니다.

## 개발

```bash
make test    # 단위 테스트
```

앱을 빌드하려면 서명 ID가 필요합니다. macOS가 손쉬운 사용 권한을 서명 ID에 연결하기 때문입니다. git에서 제외되는 `local.mk`에 자신의 ID를 입력하세요.

```make
IDENTITY = Developer ID Application: Your Name (TEAMID)
```

그런 다음 `make run`으로 디버그 빌드를 빌드하고 실행하거나, `make build`로 릴리스 빌드를 빌드합니다.

## 라이선스

[MIT](LICENSE)
