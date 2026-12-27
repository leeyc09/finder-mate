# Finder Mate 0.3.1: 동작 명세

Finder Mate가 하는 일과 만드는 동안 알게 된 점을 정리한 개발 기록이다.

| 기능 | Finder Mate | 상태 |
|---|---|---|
| Finder에 붙는 방식 | `inside/`: 스크립팅 추가로 Finder 안에 넣음, 메서드 교체 없음. ⌘X·⌘V와 설정은 바깥 앱 | 완료 |
| 듀얼 모드 | 탭 하나를 옆 칸으로 빼서 두 창이 한 덩어리로 움직임. 탭 막대가 없을 때는 창 두 개를 화면 좌우 절반에 | 완료 |
| 잘라내기 | ⌘X는 복사 후 기억, ⌘V는 Finder의 "여기로 항목 이동" | 완료 |
| 경로 복사 | 경로, URL, HFS, Windows, 이름 | 완료 |
| 숨김 파일 | Finder의 ⇧⌘. | 완료 |
| 탭 | `inside/`: Finder 기본 탭을 쓰고 창 위에 탭 막대를 붙임 | 완료 (끌어서 순서 바꾸기, 새 창으로 떼기, 파일을 끌고 머물면 전환) |
| 색상 라벨 | `inside/`: 목록·컬럼 보기는 줄 배경, 아이콘 보기·데스크탑은 이름 뒤에 마지막 태그 색을 칠함 | 완료 (갤러리 보기 제외) |
| 컬러 사이드바 | `inside/`: 즐겨찾기·위치의 단색 기호를 실제 아이콘으로 바꿈. 끄면 원래 것으로 되돌림 | 일부 완료 (iCloud, AirDrop, 네트워크, 휴지통, 최근 항목, 공유는 그대로) |
| Visor | <kbd>⌃⌥V</kbd>. 화면 높이의 45%. 탭 유지, 내리면 원래 앱으로 돌아감 | 완료 (단축키, 높이, 애니메이션, 다른 앱을 누르면 내리기, Esc 선택 가능. 자유 크기와 위치는 없음) |
| Dock 진행률 | 복사 창의 진행률을 Dock 아이콘에 막대로 그림 | 완료 |
| 설정 화면 | 메뉴의 "설정…" 또는 앱을 다시 열기. 일반, 탭, Visor, 보기 (`Sources/Settings.swift`) | 완료 |
| 새 탭을 현재 폴더로 | ⌘T와 + 버튼 | 완료 |
| 닫은 탭 다시 열기 | ⇧⌘T, 최근 30개. Finder를 다시 켜면 목록이 비워짐 | 완료 |
| ⌘1~⌘9로 탭 바꾸기 | ⌘9는 마지막 탭 | 완료 |
| 오른쪽 클릭 메뉴 | 잘라내기, 여기로 항목 이동, 경로 복사 | 완료 |

## 주의
- 컬럼 보기에서는 열린 폴더도 선택된 것으로 친다. 이때 ⌘X, ⌘V를 하면 그 폴더가 이동한다.
- TotalFinder가 켜져 있으면 ⌘U, ⌘X, ⌘V는 TotalFinder에 맡긴다.

## Finder 안에 넣는 부분 (`inside/`)
- `Loader.m`: `/Library/ScriptingAdditions/FinderMate.osax`. Finder가 켜진 뒤 `inside/build/fm start`로 한 번 부른다. 같은 팀이 서명한 코드만 싣고, 시험한 Finder 버전(1865.1.20)이 아니면 거부한다.
- `Payload.m`: 탭 막대. `inside/build.sh payload && inside/build/fm load`로 Finder를 끄지 않고 새 버전으로 바꾼다. `fm unload`로 뺀다.
- macOS 업데이트 뒤에는 시험하고 나서 `build.sh`의 `FMTestedFinders`에 새 버전을 더하고 로더를 다시 설치한다.
- 붙이는 일은 앱(`Sources/Inside.swift`)이 Finder가 켜질 때마다 한다. 1분 안에 Finder가 두 번 꺼지면 멈춘다.
- **Finder에 넣기 전에 반드시 `inside/build.sh test`**: 가짜 Finder(`Harness.m`)에서 무작위 동작을 시험한다. `build.sh payload`는 이 시험을 통과해야만 설치한다.
- 2026-12-26 충돌: 같은 묶음 안에서 `insertWindow:atIndex:`로 순서를 바꾸면 숨은 기본 탭 막대에 탭이 이중으로 남아, 나중에 합칠 때 예외가 난다. 먼저 `removeWindow:`로 빼야 한다.
- 다른 도구로 단 태그에는 Finder의 라벨 번호(FinderInfo)가 없을 수 있다. 그때는 `_kMDItemUserTags`에서 색을 읽는다.
- 태그 점은 창 갱신 없이도 바뀐다. 그래서 줄 색은 `NSWindowDidUpdate`가 아니라 Finder가 쉬기 직전(run loop `BeforeWaiting`, 최대 초당 10번)에 맞춘다.
- 컬럼 너비: 만들지 않았다. macOS 27의 보기 옵션 "파일 이름에 맞게 열 크기 조절"(`com.apple.finder _FXEnableColumnAutoSizing`)이 같은 일을 한다. 2026-12-26에 켰다.
- 사이드바 항목은 `fileURL`이 nil이고 `previewItemURL`이 실제 위치(file reference URL)다. 가상 항목은 `x-applefinder-vnode:`이다.
- 아이콘의 태그 색: `tagColorIndexes`. 데스크탑(`TDesktopIconView`)은 NSArray, 창(`TIconView`)은 C++ `vector<int>`이고, 값은 라벨 번호와 같다. 형이 다르면 읽지 않는다.
- 탭 있는 창을 `orderOut:` 하면 AppKit이 탭 묶음을 푼다. Visor는 숨기기 전에 탭 목록을 적어 두고 올릴 때 다시 묶는다.
- Finder에는 `TProgressDockTile`이 있지만 일반 복사 중에는 쓰이지 않는다(7초 복사로 확인).
- Finder는 폴더별로 창 크기를 기억하므로 Visor를 닫을 때 원래 크기로 돌려놓는다.
- <kbd>⌥&#96;</kbd>는 한글 자판에서 백틱을 치는 키라 Visor 단축키로 쓰지 않는다.

## 설정과 오른쪽 클릭 메뉴
- 설정은 바깥 앱의 UserDefaults에 있고, 바뀔 때와 Finder에 붙을 때 JSON으로 `local.findermate.payload`에 보낸다.
- Finder는 메뉴가 열린다는 알림(`NSMenuDidBeginTracking`)을 보낸 뒤 메뉴를 비우고 다시 채운다. 그래서 항목은 다음 런루프에서 넣는다.
- 복사는 Finder의 "복사" 항목을 실행해 클릭한 파일에 적용되게 하고, 결과는 `local.findermate.ask`로 바깥 앱에 알린다.
- 폴더 읽기와 이동은 Finder가 자기 자신에게 보내는 AppleEvent로 한다. 권한이 필요 없다.

## 탭 되살리기
- 창, 탭, 고른 탭, 창 위치를 바뀐 뒤 1.5초쯤에 `~/Library/Application Support/Finder Mate/tabs.json`에 쓴다. Visor는 뺀다. 설정을 끄면 파일을 지운다.
- Finder가 켜진 지 2분 안이고 파일을 쓴 프로세스가 지금과 다를 때만 연다. 새 버전으로 바꿔 끼울 때는 열지 않는다.
- Finder가 스스로 되살린 창은 폴더를 비교해 그대로 쓰고, 빠진 탭만 더한다. 없어진 폴더는 건너뛴다.
- 켜진 시각은 `sysctl`로 읽는다. launchd가 켠 Finder는 `NSRunningApplication.launchDate`가 비어 있다.

## 업데이트 확인
- `Sources/Updates.swift`: 켤 때와 하루에 한 번 GitHub의 최신 릴리스 태그(`v0.2` 꼴)를 읽어 `CFBundleShortVersionString`과 비교한다. 릴리스가 없으면(404) 최신으로 본다.
- 알림은 버전마다 한 번. 권한은 새 버전을 처음 찾았을 때 묻는다. 권한이 없어도 메뉴와 설정에는 나온다. 내려받거나 설치하지 않는다.
- 새 버전을 낼 때: `build.sh`의 버전을 올리고, 같은 번호로 릴리스를 만든다. 시험용 주소는 환경 변수 `FINDERMATE_UPDATES`로 준다.

## 설치 스크립트와 아이콘
- `install.sh`: Mac을 확인하고 빌드, 시험, 설치한다. 보안 설정은 바꾸지 않고 안내만 한다. 로더의 CDHash가 같으면 다시 설치하지 않아 암호를 묻지 않는다. 화면 문구는 한국어와 영어.
- `release.sh`: 내려받는 zip을 만든다. 이름이 "Finder Mate"뿐인 자체 서명 인증서를 쓰고, 이때 로더(`FM_LEAF`)는 그 인증서로 서명한 것만 받아들인다. 덧서명하면 옛 서명의 이름이 파일에 남으므로 먼저 떼어내고, 끝에 개인정보가 없는지 검사한다.
- 키 입력 탭은 Finder가 앞에 있을 때만 둔다. 탭이 살아 있는 채로 손쉬운 사용 권한이 없어지면 Mac 전체의 입력이 막힌다(2026-12-26 실제 발생). `tapDisabled…`를 받으면 다시 켜지 말고 없앤 뒤 새로 만든다(최대 3번).
- 앱은 하나만 실행된다. 나중에 켜진 쪽이 먼저 켜진 쪽의 설정을 열고 끝난다.
- Visor 창은 `restorable = NO`. 아니면 Finder를 다시 켤 때 일반 창으로 되살아난다.
- `icon/Icon.swift`를 실행하면 `icon/FinderMate.icns`와 `docs/icon.png`를 다시 그린다.

## 소개 사이트
- `docs/index.html` 하나로 된 GitHub Pages. 문구는 파일 안의 `CONTENT`에 언어별로 있다. 바깥 라이브러리를 쓰지 않는다.

## 언어
- 번역은 `lang/<언어>.lproj`에 한 벌만 있고, 빌드할 때 앱과 Finder 안에 넣는 부분에 함께 복사한다. 용어는 Finder가 쓰는 말에 맞춘다.
- 앱이 정한 언어를 설정과 함께 `lang`으로 보내므로, 바꾸면 Finder 안쪽도 바로 바뀐다.
- 새 언어: 폴더를 더하고 `Words.all`과 `names`, `Payload.m`의 `word`, `build.sh`의 `CFBundleLocalizations`에 넣는다. `--logictest`가 빠진 문구를 찾는다.

## Basic mode

Nothing goes into Finder, so SIP and library validation stay on. The app decides (`Inside.isBasic`): SIP is on, the loader is missing, or `install.sh --basic` was used.

- Right-click menu: a Finder extension (`menu/`), run by macOS in a sandbox. macOS drops file addresses that a sandbox puts on the clipboard, so the extension leaves a list and the app writes the files. In full mode it shows nothing.
- Visor: `Sources/Visor.swift` opens a Finder window at the bottom of the screen and closes it again. It keeps the folder, not the tabs or the selection, and does not slide.
- Moving files and dual mode work from outside through Accessibility, as before.
