<img src="docs/icon.png" width="96" alt="">

# Finder Mate

[English](README.md) · **한국어** · [日本語](README.ja.md) · [简体中文](README.zh-Hans.md) · [Español](README.es.md)

macOS Finder에 **탭 막대, 듀얼 모드, 색상 라벨, Visor, 잘라내기, 경로 복사**를 더해 주는 앱입니다.

> [!WARNING]
> **설치 전에 확인하세요.**
>
> - **기본 모드**는 Mac의 보안 기능을 켜 둔 채로 씁니다.
> - **전체 모드**는 **SIP와 라이브러리 검증을 꺼야** 합니다. Mac 전체의 보안이 낮아집니다.
> - Apple Silicon이 필요합니다. Apple의 공증은 받지 않았고, Mac 한 대에서만 시험했습니다.
>
> [자세히 읽기](#️-설치-전에-꼭-읽어-주세요)

[![Sponsor me on GitHub](https://img.shields.io/badge/Sponsor_me-GitHub_Sponsors-ea4aaa?logo=githubsponsors&logoColor=white)](https://github.com/sponsors/leeyc09)

**[소개 사이트](https://leeyc09.github.io/finder-mate/?lang=ko)**

![탭, 색상 라벨, 듀얼 모드, 파일 이동, Visor 시연](docs/demo.gif)

[동영상으로 보기](https://leeyc09.github.io/finder-mate/demo.mp4)

## 두 가지 모드

|  | 기본 모드 | 전체 모드 |
|---|---|---|
| Mac의 보안 기능 | **켜 둔 채로** | SIP와 라이브러리 검증을 꺼야 함 |
| Finder 버전 | 상관없음 (macOS 14 이상) | `1865.1.20`만 |
| `⌘X` `⌘V`로 파일 이동, 경로 복사, 오른쪽 클릭 메뉴 | ✓ | ✓ |
| 듀얼 모드 | ✓ 창 두 개를 나란히 | ✓ 창 하나 안에서 |
| Visor | ✓ 간단한 방식: 미끄러지는 효과 없이 열 때마다 새 창 | ✓ |
| 탭 막대, 색상 라벨, Dock 막대 | – | ✓ |

**어느 모드로 설치되나요?**

- 조건이 이미 갖춰진 Mac에는 전체 모드가, 그 밖의 Mac에는 기본 모드가 설치됩니다.
- 기본 모드를 직접 고르려면 `./install.sh --basic`을 실행하세요.

**기본 모드를 쓴다면**

- 오른쪽 클릭 메뉴는 처음 한 번 켜야 합니다. Finder Mate 설정에서 <b>켜기…</b>를 누르세요.
- SIP를 켠 Mac에서는 아직 시험하지 못했습니다. [결과를 알려 주세요](https://github.com/leeyc09/finder-mate/issues/new/choose).

## 왜 만들었나요?

[TotalFinder](https://totalfinder.binaryage.com/)는 오랫동안 Finder를 편하게 만들어 준 앱입니다. 하지만 제작사 BinaryAge가 [2021년 1월에 개발 종료를 알렸고](https://blog.binaryage.com/totalfinder-totalspaces-future/), 공식 홈페이지의 지원 목록도 macOS 13에서 멈춰 있습니다.

제 Mac을 macOS 27.2로 올리자 TotalFinder 1.15.1은 창의 닫기 버튼이 눌리지 않는 등 제대로 쓸 수 없었습니다. 그래서 자주 쓰던 기능을 macOS 27.2에서 돌아가도록 처음부터 다시 만들었습니다.

TotalFinder의 코드, 이미지, 라이선스 기능은 들어 있지 않습니다. BinaryAge나 Apple과는 관계없는 개인 프로젝트입니다.

## ⚠️ 설치 전에 꼭 읽어 주세요

**전체 모드를 쓰려면 Mac의 보안 기능을 꺼야 합니다.**

Finder 안에 코드를 넣는 방식이라 시스템 무결성 보호(SIP)와 라이브러리 검증을 꺼야 합니다.<br>
Finder뿐 아니라 **Mac 전체의 보안이 낮아집니다.** 무슨 뜻인지 잘 모르겠다면 기본 모드를 쓰세요.

**두 모드 모두**

- 회사 Mac이나 중요한 자료가 있는 Mac에는 권하지 않습니다.
- 개인이 만든 초기 버전(0.5)이고, 시험한 Mac은 한 대입니다.
- 문제가 생겨도 책임질 수 없으니 먼저 백업해 주세요.

## 필요한 환경

| 항목 | 조건 |
|---|---|
| Mac | Apple Silicon (Intel은 지원하지 않음) |
| macOS | 14 이상. **27.2에서만 시험함** |
| Finder | 기본 모드: 버전 상관없음. 전체 모드: `1865.1.20`만 |
| 개발 도구 | 직접 빌드할 때만 필요: Xcode와 `Apple Development` 인증서 |

Finder 버전은 이렇게 확인합니다.

```bash
defaults read /System/Library/CoreServices/Finder.app/Contents/Info CFBundleVersion
```

**직접 빌드할 때만** 인증서가 필요합니다. 내려받아 설치할 때는 Xcode도 인증서도 필요 없습니다.

1. Xcode의 **Settings → Accounts**에서 Apple 계정을 추가합니다.
2. **Manage Certificates… → + → Apple Development**를 고릅니다.

## 기능

### 두 모드 모두

| 기능 | 사용법 |
|---|---|
| 듀얼 모드 | `⌘U`. 두 폴더를 나란히 보기 |
| 잘라내기 | `⌘X` 후 `⌘V`, 또는 오른쪽 클릭 메뉴 |
| 경로 복사 | 오른쪽 클릭 → 경로 복사. 경로, URL, HFS, Windows, 이름 |
| Visor | <kbd>⌃⌥V</kbd>. 어느 앱에서든 화면 아래에서 Finder가 올라옴 |
| 업데이트 알림 | 하루에 한 번 확인하고 새 버전이 있으면 알려 줌. 설치는 직접 |

### 전체 모드만

| 기능 | 사용법 |
|---|---|
| 탭 막대 | 창 위에 항상 보임. 끌어서 순서를 바꾸거나 밖으로 끌어 새 창으로 분리 |
| 새 탭 | `⌘T` 또는 `+`. 보고 있던 폴더가 열림 |
| 닫은 탭 다시 열기 | `⇧⌘T` |
| 탭 되살리기 | Finder를 다시 켜면 열려 있던 창과 탭이 돌아옴 |
| 얇은 탭 막대 | 설정 → 탭 (기본 꺼짐) |
| 번호로 탭 바꾸기 | `⌘1`~`⌘9` (기본 꺼짐) |
| 색상 라벨 | 태그 색을 파일 이름에 칠함 |
| 컬러 사이드바 | 사이드바 기호를 실제 폴더 아이콘으로 바꿈 |
| Dock 진행 막대 | 파일을 복사할 때 Dock의 Finder 아이콘에 표시 |

### 듀얼 모드
![듀얼 모드](docs/dual.png)

### 아이콘 보기의 색상 라벨
![아이콘 보기](docs/icons.png)

### 오른쪽 클릭 메뉴
<img src="docs/menu.png" width="280" alt="잘라내기와 경로 복사가 들어간 메뉴">

### 설정
<img src="docs/settings-ko.png" width="520" alt="설정 화면">

메뉴 막대의 Finder Mate 아이콘에서 <b>설정…</b>을 고르거나, 앱을 한 번 더 열면 나옵니다.

### 언어

한국어, English, 日本語, 简体中文, Español을 지원합니다. macOS의 언어를 따르고, 설정의 **일반 → 언어**에서 따로 고를 수도 있습니다. 지원하지 않는 언어에서는 영어로 나옵니다.

번역은 `lang/*.lproj/Localizable.strings`에 있습니다. 어색한 표현이 있으면 이슈로 알려 주세요.

## 설치

### 1. 보안 설정 바꾸기 (전체 모드만)

시험한 Mac의 설정은 아래 세 가지입니다. 이 가운데 일부만으로 충분한지는 확인하지 못했습니다.

1. Mac을 끈 뒤 전원 버튼을 길게 누르고 **옵션 → 계속**을 골라 복구 모드로 들어갑니다.
2. **유틸리티 → 터미널**을 열어 실행하고 재시동합니다.
   ```bash
   csrutil disable
   ```
3. 재시동한 뒤 터미널에서 실행하고, 다시 한 번 재시동합니다.
   ```bash
   sudo defaults write /Library/Preferences/com.apple.security.libraryvalidation.plist DisableLibraryValidation -bool true
   sudo nvram boot-args=-arm64e_preview_abi
   ```
   `boot-args`를 이미 쓰고 있다면 `nvram boot-args`로 먼저 확인하세요. 위 명령은 기존 값을 덮어씁니다.

### 2. 설치하기

#### 방법 1. 내려받기 (Xcode 필요 없음)

1. [최신 릴리스](https://github.com/leeyc09/finder-mate/releases/latest)에서 `FinderMate-<버전>.zip`을 받아 풉니다.
2. 터미널에 `bash`와 빈칸 하나를 입력합니다.
3. 폴더 안의 `install.sh`를 터미널 창으로 끌어다 놓고 Return을 누릅니다.

자세한 순서는 함께 든 **Read Me First.html**에 5개 언어로 있습니다.

받은 파일을 먼저 확인하려면, 이 명령의 결과가 릴리스 노트의 SHA-256과 같은지 비교하세요.

```bash
shasum -a 256 ~/Downloads/FinderMate-*.zip
```

Apple의 공증을 받지 않은 파일이라 macOS가 막습니다. 설치 스크립트가 이를 설명하고, 차단을 풀기 전에 먼저 물어봅니다.

#### 방법 2. 소스에서 빌드하기

```bash
git clone https://github.com/leeyc09/finder-mate.git
cd finder-mate
./install.sh
```

`install.sh`가 하는 일은 이렇습니다.

1. 이 Mac을 확인하고 빠진 것을 알려 줍니다.
2. 앱을 빌드하고 시험합니다.
3. 앱을 설치합니다. `/Library/ScriptingAdditions`에 넣을 것이 있으면 macOS가 암호를 물어봅니다.

보안 설정은 바꾸지 않습니다. 확인만 하려면 `./install.sh --check`를 실행하세요.

설치한 뒤 부분별로 작동하는지 보려면 `./install.sh --status`를 실행하세요. 파일, 앱, 오른쪽 클릭 메뉴(전체 모드는 Finder 안에 넣는 부분), 손쉬운 사용 권한을 확인합니다.

<details>
<summary>직접 설치하기</summary>

```bash
./build.sh                  # 앱
./inside/build.sh           # Finder에 넣는 부분
./inside/build.sh payload   # 시험을 통과하면 사용자 폴더에 설치

sudo mkdir -p /Library/ScriptingAdditions
sudo ditto inside/build/FinderMate.osax /Library/ScriptingAdditions/FinderMate.osax
sudo chown -R root:wheel /Library/ScriptingAdditions/FinderMate.osax

mkdir -p ~/Applications
ditto "build/Finder Mate.app" ~/Applications/"Finder Mate.app"
open ~/Applications/"Finder Mate.app"
```

</details>

시험하는 동안 가짜 Finder 창이 잠깐 여러 개 뜹니다. 안전 시험이니 끝날 때까지 두면 됩니다.

TotalFinder를 쓰고 있다면 먼저 종료하고 로그인 항목에서도 빼 주세요. 켜져 있으면 Finder Mate는 Finder에 들어가지 않고 기다립니다.

### 3. 권한 허용하기

| 권한 | 쓰는 곳 | 켜는 곳 |
|---|---|---|
| **손쉬운 사용** | `⌘X`, `⌘V` 키를 받아 파일 이동으로 바꿈 | 시스템 설정 → 개인정보 보호 및 보안 → 손쉬운 사용 |
| **자동화 (Finder)** | 선택한 파일의 경로를 읽고, Finder에 기능을 넣음 | 처음 쓸 때 나오는 창에서 허용 |
| **알림** (선택) | 새 버전이 나왔을 때 알려 줌 | 새 버전이 처음 발견됐을 때 나오는 창에서 허용 |
| **로그인 항목** (선택) | Mac을 켤 때 자동으로 열기 | Finder Mate 설정 → 일반 |

"스크립팅 추가 명령"을 보내도 되는지 묻는 창이 나오면 허용해 주세요. Finder에 기능을 넣는 데 필요합니다.

설정의 **일반** 탭에서 상태가 **작동 중**(기본 모드에서는 **기본 모드**)이면 설치가 끝난 것입니다.

### 인터넷 연결과 개인정보

- **인터넷은 업데이트를 확인할 때만 씁니다.** 하루에 한 번, 그리고 앱을 켤 때 GitHub에 최신 버전 번호를 물어봅니다.
- **파일이나 설정 정보는 보내지 않습니다.** 다만 여느 접속처럼 GitHub에 IP 주소는 보입니다.
- **끄는 곳:** 설정의 **일반 → 하루에 한 번 업데이트 확인**
- **열려 있던 폴더의 경로는 이 Mac에만 저장합니다.** 탭을 되살리는 데 쓰며, **설정 → 탭**에서 되살리기를 끄면 지워집니다.<br>저장 위치: `~/Library/Application Support/Finder Mate/tabs.json`

## 문제가 생기면

| 증상 | 확인할 것 |
|---|---|
| 상태가 **지원하지 않는 Finder 버전** | 전체 모드가 지원하지 않는 Finder 버전입니다. macOS 업데이트 뒤에 나올 수 있습니다. `./install.sh --basic`을 실행하면 기본 모드로 쓸 수 있습니다 |
| 탭 막대나 색상이 안 보임 | 전체 모드에서만 됩니다. [두 가지 모드](#두-가지-모드)를 확인하세요 |
| 기본 모드에서 오른쪽 클릭 메뉴가 없음 | 설정에서 <b>켜기…</b>를 누릅니다 |
| 상태가 **서명이 달라 넣지 못함** | `inside/build.sh`와 `inside/build.sh payload`를 같은 인증서로 다시 빌드하고 설치합니다 |
| 상태가 **Finder 자동화 권한이 필요함** | 자동화 권한을 확인합니다 |
| `⌘X`, `⌘V`가 안 됨 | 손쉬운 사용 권한을 확인합니다 |
| 손쉬운 사용 권한을 없앤 뒤 키보드와 마우스가 안 됨 (0.3 이하) | Mac을 재시동하고 0.3.1 이상으로 업데이트합니다. 예전 버전에서는 손쉬운 사용에서 끄거나 지우기 전에 Finder Mate를 먼저 종료하세요 |
| Finder가 이상함 | 설정에서 **Finder 안에서 작동**을 끄면 바로 원래 Finder로 돌아갑니다 |

Finder가 1분 안에 두 번 꺼지면 Finder Mate는 스스로 멈춥니다.

## 업데이트하기

내려받아 설치했다면 새 버전을 받아 같은 방법으로 `install.sh`를 실행합니다. 소스에서 빌드했다면 `finder-mate` 폴더에서 실행합니다.

```bash
git pull && ./install.sh
```

새 버전을 빌드해 설치하고, Finder도 바로 새 버전으로 바뀝니다. Finder를 다시 켜야 할 때는 스크립트가 알려 줍니다.

## 지우는 방법

1. 설정에서 **Finder 안에서 작동**(전체 모드)과 **로그인할 때 열기**를 끄고 앱을 종료합니다.
2. 파일을 지웁니다.
   ```bash
   sudo rm -rf /Library/ScriptingAdditions/FinderMate.osax
   rm -rf ~/Applications/"Finder Mate.app" ~/Library/"Application Support"/"Finder Mate"
   defaults delete local.findermate
   ```
3. 전체 모드를 쓰려고 보안 설정을 바꿨다면 되돌립니다. **다른 앱 때문에 꺼 둔 것이 아니라면 꼭 되돌려 주세요.**
   ```bash
   sudo defaults delete /Library/Preferences/com.apple.security.libraryvalidation.plist DisableLibraryValidation
   sudo nvram -d boot-args
   ```
   그다음 복구 모드의 터미널에서 `csrutil enable`을 실행하고 재시동합니다.

## 아직 안 되는 것

- 갤러리 보기의 색상 라벨
- iCloud, AirDrop, 네트워크, 휴지통 등 일부 사이드바 아이콘의 색
- Visor의 자유로운 크기와 위치, Visor 외의 단축키 바꾸기
- 모니터 두 대와 전체 화면 앱 위의 Visor는 시험하지 않음

동작 원리와 개발 기록은 [SPEC.md](SPEC.md)에 있습니다.

## 의견 보내기

설치가 됐나요, 안 됐나요? 어느 쪽이든 알려 주시면 도움이 됩니다.

- [설치 결과 보내기](https://github.com/leeyc09/finder-mate/issues/new?template=1-install.yml)
- [버그 알리기](https://github.com/leeyc09/finder-mate/issues/new?template=2-bug.yml)
- [번역 고치기](https://github.com/leeyc09/finder-mate/issues/new?template=3-translation.yml)
- 코드 기여: [CONTRIBUTING.md](CONTRIBUTING.md)
- 보안 문제: [SECURITY.md](SECURITY.md)

## 후원

도움이 되셨다면 커피 한 잔으로 응원해 주세요. ☕️

[![Sponsor me on GitHub](https://img.shields.io/badge/Sponsor_me-GitHub_Sponsors-ea4aaa?logo=githubsponsors&logoColor=white)](https://github.com/sponsors/leeyc09)

## 라이선스

[GPL-3.0](LICENSE). 자유롭게 쓰고 고칠 수 있으며, 고친 것을 배포할 때는 소스도 같은 라이선스로 공개해야 합니다.

---

TotalFinder는 BinaryAge의, Finder와 macOS는 Apple Inc.의 이름 또는 상표입니다.
