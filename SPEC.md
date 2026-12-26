# Finder Mate 0.1: 동작 명세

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
| Visor | <kbd>⌃⌥&#96;</kbd>. 화면 높이의 45%. 탭 유지, 내리면 원래 앱으로 돌아감 | 완료 (단축키, 높이, 애니메이션, 다른 앱을 누르면 내리기, Esc 선택 가능. 자유 크기와 위치는 없음) |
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
