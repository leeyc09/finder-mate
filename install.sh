#!/bin/bash
# install.sh          checks this Mac, then builds, tests and installs Finder Mate; run it again after "git pull" to update
# install.sh --check  only checks
# install.sh --basic  installs basic mode even if this Mac could have full mode
# install.sh --status  shows whether each part of the installed Finder Mate works
# Full mode puts a part into Finder and needs security features of the Mac to be off. Without them it installs basic mode, which needs none of that.
# The ready-made download uses the same script: there it checks the signatures and installs, with nothing to build.
# It never changes the security settings of the Mac: it says what is missing, and you decide.
cd "$(dirname "$0")" || exit 1
APP="$HOME/Applications/Finder Mate.app"
ADDITION=/Library/ScriptingAdditions/FinderMate.osax
LOG=build-log.txt
APPSRC="build/Finder Mate.app"; LOADER=inside/build/FinderMate.osax; FM=inside/build/fm
INSIDE="$HOME/Library/Application Support/Finder Mate/inside"
# The ready-made download has the finished parts in "files", all signed with the certificate of Finder Mate.
LEAF=90bb1f7b4da66ab0858cf1961a1a2b1020c6fa41
READY=; [ -d "files/Finder Mate.app" ] && READY=1 && APPSRC="files/Finder Mate.app" LOADER=files/FinderMate.osax FM=files/fm LOG=/dev/null

case "$(defaults read -g AppleLanguages 2>/dev/null | sed -n 2p)" in *ko*) KO=1 ;; *) KO= ;; esac
t() { if [ -n "$KO" ]; then printf '%s\n' "$2"; else printf '%s\n' "$1"; fi; }        # t <English> <Korean>
step() { printf '\n==> '; t "$@"; }
ok() { printf '  ✓ '; t "$@"; }
BAD=0; LACK=0; BASIC=
no() { printf '  ✗ '; t "$1" "$2"; shift 2; BAD=$((BAD + 1)); while [ $# -gt 0 ]; do printf '      %s\n' "$1"; shift; done; }
lack() { printf '  – '; t "$1" "$2"; shift 2; LACK=$((LACK + 1)); while [ $# -gt 0 ]; do printf '      %s\n' "$1"; shift; done; }      # full mode only
stop() { printf '\n'; t "$@"; exit 1; }
hash_of() { codesign -dvvv "$1" 2>&1 | sed -n 's/^CDHash=//p'; }

case "$1" in ''|--check|--status) ;; --basic) BASIC=1 ;; *) t "Usage: ./install.sh [--check | --basic | --status]" "사용법: ./install.sh [--check | --basic | --status]"; exit 2 ;; esac
[ "$(id -u)" != 0 ] || stop "Run this without sudo. It asks for your password only when it needs it." "sudo 없이 실행해 주세요. 암호는 필요할 때만 물어봅니다."

todo() { printf '  ✗ '; t "$1" "$2"; printf '      '; t "$3" "$4"; TODO=$((TODO + 1)); }
said() { printf '%s\n' "$REPORT" | sed -n "s/^$1=//p"; }
# report <seconds>: asks each part whether it works. A part that is still starting gets that long.
report() {
  TODO=0; step "Checking that each part works" "부분별 작동 확인"
  printf '  '; t "macOS $(sw_vers -productVersion), Finder $(defaults read /System/Library/CoreServices/Finder.app/Contents/Info CFBundleVersion 2>/dev/null), $(csrutil status 2>/dev/null | head -1)" "macOS $(sw_vers -productVersion), Finder $(defaults read /System/Library/CoreServices/Finder.app/Contents/Info CFBundleVersion 2>/dev/null), $(csrutil status 2>/dev/null | head -1)"
  if [ ! -d "$APP" ]; then todo "Finder Mate is not installed in ~/Applications" "~/Applications에 Finder Mate가 없습니다" "Run install.sh to install it." "install.sh를 실행해 설치하세요."; return 1; fi
  if ! codesign --verify --deep --strict "$APP" 2>/dev/null; then todo "Files: damaged or changed" "파일: 손상되었거나 바뀌었습니다" "Install it again." "다시 설치해 주세요."
  elif xattr -r "$APP" 2>/dev/null | grep -q com.apple.quarantine; then todo "Files: marked as downloaded, so macOS may block them" "파일: 내려받은 파일로 표시되어 있어 macOS가 막을 수 있습니다" "Install it again with install.sh." "install.sh로 다시 설치해 주세요."
  else ok "Files: signature intact, no download block" "파일: 서명이 온전하고, 내려받기 차단 표시가 없음"; fi

  UNTIL=$(($(date +%s) + $1))
  while :; do
    REPORT=; ! pgrep -x FinderMate >/dev/null || ! grep -q local.findermate.reported "$APP/Contents/MacOS/FinderMate" || REPORT=$("$APP/Contents/MacOS/FinderMate" --status 2>/dev/null)
    if [ -n "$REPORT" ] && [ "$(said menu)" != silent ] && { [ "$(said mode)" = basic ] || [ "$(said inside)" = 1 ]; }; then break; fi
    [ "$(date +%s)" -lt $UNTIL ] || break; sleep 1
  done
  if [ -z "$REPORT" ]; then
    if pgrep -x FinderMate >/dev/null; then todo "App: open, but it does not answer" "앱: 켜져 있지만 응답이 없습니다" "Quit Finder Mate and open it again. Versions up to 0.4 cannot answer." "Finder Mate를 종료했다가 다시 여세요. 0.4 이하 버전은 응답하지 못합니다."
    else todo "App: not running" "앱: 실행 중이 아닙니다" "Open Finder Mate in ~/Applications. If macOS blocks it, install it again with install.sh." "~/Applications의 Finder Mate를 여세요. macOS가 막으면 install.sh로 다시 설치해 주세요."; fi
    return 1
  fi
  if [ "$(said mode)" = basic ]; then ok "App: $(said version) is running, basic mode" "앱: $(said version) 실행 중, 기본 모드"
  else
    ok "App: $(said version) is running, full mode" "앱: $(said version) 실행 중, 전체 모드"
    if [ "$(said inside)" = 1 ]; then ok "Part inside Finder: running" "Finder 안에 넣는 부분: 작동 중"
    else todo "Part inside Finder: not running ($(said state))" "Finder 안에 넣는 부분: 작동하지 않음 ($(said state))" "See Troubleshooting in the README." "README의 문제 해결을 봐 주세요."; fi
  fi
  case "$(said menu)" in
    on) ok "Right-click menu: answers" "오른쪽 클릭 메뉴: 응답함" ;;
    off) todo "Right-click menu: not turned on in macOS" "오른쪽 클릭 메뉴: macOS에서 켜지 않음" "Open Finder Mate once more and choose Turn On… in its settings." "Finder Mate를 한 번 더 열고 설정에서 '켜기…'를 누르세요." ;;
    silent) todo "Right-click menu: turned on, but it does not answer. macOS may have blocked it." "오른쪽 클릭 메뉴: 켜져 있지만 응답이 없습니다. macOS가 막았을 수 있습니다." "Relaunch Finder: hold Option, right-click Finder in the Dock, and choose Relaunch. Then check again." "Option 키를 누른 채 Dock의 Finder를 오른쪽 클릭해 재실행한 뒤 다시 확인하세요." ;;
  esac
  if [ "$(said accessibility)" = 1 ]; then ok "Accessibility permission: allowed" "손쉬운 사용 권한: 허용됨"
  else todo "Accessibility permission: not allowed, so ⌘X and ⌘V do not move files" "손쉬운 사용 권한: 허용되지 않아 ⌘X, ⌘V로 파일을 옮길 수 없음" "Allow Finder Mate in System Settings → Privacy & Security → Accessibility." "시스템 설정 → 개인정보 보호 및 보안 → 손쉬운 사용에서 Finder Mate를 허용해 주세요."; fi
  [ $TODO = 0 ]
}
if [ "$1" = --status ]; then
  if report 3; then printf '\n'; t "Everything works." "모두 작동합니다."; exit 0; fi
  printf '\n'; t "Not everything works yet. See the lines marked ✗." "아직 작동하지 않는 부분이 있습니다. ✗ 표시를 봐 주세요."; exit 1
fi

step "Checking this Mac" "이 Mac 확인"
if [ "$(sysctl -n hw.optional.arm64 2>/dev/null)" = 1 ]; then ok "Apple silicon" "Apple Silicon"; else no "Apple silicon is required" "Apple Silicon Mac이 필요합니다"; fi

OS=$(sw_vers -productVersion)
if [ "${OS%%.*}" -ge 14 ]; then ok "macOS $OS" "macOS $OS"; else no "macOS 14 or later is required" "macOS 14 이상이 필요합니다"; fi
if [ -z "$READY" ]; then
if xcrun --find swiftc >/dev/null 2>&1 && xcrun --find clang >/dev/null 2>&1; then ok "Xcode tools" "Xcode 도구"
else no "Xcode is missing. Install it from the App Store and open it once." "Xcode가 없습니다. App Store에서 설치하고 한 번 열어 주세요."; fi

if security find-identity -v -p codesigning 2>/dev/null | grep -q 'Apple Development'; then ok "Apple Development certificate" "Apple Development 인증서"
else no "There is no Apple Development certificate. In Xcode: Settings → Accounts → Manage Certificates… → + → Apple Development" "Apple Development 인증서가 없습니다. Xcode의 Settings → Accounts → Manage Certificates… → + → Apple Development에서 만드세요."; fi
fi

if [ -z "$BASIC" ]; then
step "Checking what full mode needs" "전체 모드에 필요한 것 확인"
SELF=inside/build.sh; [ -z "$READY" ] || SELF=files/tested
FINDER=$(defaults read /System/Library/CoreServices/Finder.app/Contents/Info CFBundleVersion 2>/dev/null)
TESTED=$(sed -n 's/.*<key>FMTestedFinders<\/key><array>\(.*\)<\/array>.*/\1/p' $SELF | sed 's/<\/string>.*//; s/<string>//')
if [ -n "$TESTED" ] && [ "$FINDER" = "$TESTED" ]; then ok "Finder $FINDER" "Finder $FINDER"
else lack "Finder $FINDER (macOS $OS) is not supported. Only Finder $TESTED is." "Finder $FINDER(macOS $OS)은 지원하지 않습니다. Finder ${TESTED}에서만 작동합니다."; fi

if csrutil status 2>/dev/null | grep -q 'status: disabled'; then ok "System Integrity Protection is off" "시스템 무결성 보호(SIP)가 꺼져 있음"
else lack "System Integrity Protection is on. In Recovery, open Terminal and run:" "시스템 무결성 보호(SIP)가 켜져 있습니다. 복구 모드의 터미널에서 실행하세요:" "csrutil disable"; fi

if [ "$(defaults read /Library/Preferences/com.apple.security.libraryvalidation.plist DisableLibraryValidation 2>/dev/null)" = 1 ]; then ok "Library validation is off" "라이브러리 검증이 꺼져 있음"
else lack "Library validation is on. Run this, then restart the Mac:" "라이브러리 검증이 켜져 있습니다. 실행한 뒤 Mac을 재시동하세요:" "sudo defaults write /Library/Preferences/com.apple.security.libraryvalidation.plist DisableLibraryValidation -bool true"; fi

ARGS=$(nvram boot-args 2>/dev/null | cut -f2-)
case " $ARGS " in
  *" -arm64e_preview_abi "*) ok "The arm64e boot argument is set" "arm64e 부팅 설정이 되어 있음" ;;
  *) lack "The arm64e boot argument is missing. Run this, then restart the Mac:" "arm64e 부팅 설정이 없습니다. 실행한 뒤 Mac을 재시동하세요:" "sudo nvram boot-args=\"${ARGS:+$ARGS }-arm64e_preview_abi\"" ;;
esac
fi
[ $LACK = 0 ] || BASIC=1

if [ $BAD -gt 0 ]; then
  [ -n "$KO" ] && printf '\n해결할 항목이 %s개 있습니다. 설치하지 않았습니다.\n' $BAD || printf '\nThings to fix: %s. Nothing was installed.\n' $BAD
  exit 1
fi
printf '\n'
if [ -n "$BASIC" ]; then
  t "Basic mode: moving files with ⌘X and ⌘V, the right-click menu, dual mode and a simple Visor. The security features of the Mac stay as they are." "기본 모드: ⌘X, ⌘V 파일 이동, 오른쪽 클릭 메뉴, 듀얼 모드, 간단한 Visor. Mac의 보안 설정은 건드리지 않습니다."
  [ $LACK = 0 ] || t "The tab bar and colors need full mode, with everything marked – above. That lowers the security of the whole Mac, so read the README first." "탭 막대와 색상은 전체 모드에서만 되고, 위에 –로 표시된 항목이 모두 필요합니다. Mac 전체의 보안이 낮아지니 README를 먼저 읽어 주세요."
else t "Full mode: everything, with a part inside Finder." "전체 모드: Finder 안에 넣는 부분까지 모든 기능."; fi
[ "$1" != --check ] || { printf '\n'; t "This Mac is ready." "설치할 수 있습니다."; exit 0; }

run() { "$@" >>$LOG 2>&1 || { printf '\n'; tail -n 15 $LOG; stop "That failed, so it stopped here. The whole log is in $LOG." "실패해서 여기서 멈췄습니다. 전체 기록은 ${LOG}에 있습니다."; }; }
if [ -n "$READY" ]; then
  step "Checking the files" "파일 확인"
  BUNDLE=files/FinderMatePayload.bundle; NAME=$(cat files/current)
  if [ -n "$BASIC" ]; then set -- "$APPSRC"; else set -- "$APPSRC" $LOADER $BUNDLE $FM; fi
  for f in "$@"; do
    codesign --verify --strict -R="certificate leaf = H\"$LEAF\"" "$f" 2>/dev/null || stop "$f is damaged or was changed. Download it again." "${f} 파일이 손상되었거나 바뀌었습니다. 다시 내려받아 주세요."
  done
  ok "All parts are signed by Finder Mate" "모두 Finder Mate가 서명한 파일입니다"
  if xattr -r files 2>/dev/null | grep -q com.apple.quarantine; then
    printf '\n'
    t "Apple has not checked this software (it is not notarized), so macOS blocks it." "이 프로그램은 Apple의 확인(공증)을 받지 않아 macOS가 막습니다."
    t "If you go on, macOS will no longer block these files. Do so only if you got them from github.com/leeyc09/finder-mate." "계속하면 macOS가 이 파일들을 더 이상 막지 않습니다. github.com/leeyc09/finder-mate에서 받은 경우에만 계속하세요."
    if [ -n "$KO" ]; then printf '계속할까요? [y/N] '; else printf 'Go on? [y/N] '; fi
    read -r A; case "$A" in y|Y|yes) ;; *) stop "Nothing was installed." "설치하지 않았습니다." ;; esac
    xattr -dr com.apple.quarantine files || stop "That did not work." "실패했습니다."
  fi
  if [ -z "$BASIC" ]; then
  case "$NAME" in b[0-9]*) ;; *) exit 1 ;; esac
  mkdir -p "$INSIDE/$NAME" && ditto $BUNDLE "$INSIDE/$NAME/FinderMatePayload.bundle" && echo "$NAME" >"$INSIDE/current" || stop "Could not write to your home folder." "사용자 폴더에 쓰지 못했습니다."
  fi
else
: >$LOG
step "Building the app" "앱 빌드"
run ./build.sh; ok "Built" "완료"
if [ -z "$BASIC" ]; then
step "Building the part for Finder" "Finder에 넣는 부분 빌드"
run ./inside/build.sh; ok "Built" "완료"
step "Testing it in a stand-in for Finder. Windows will appear for a moment; leave them alone." "가짜 Finder에서 시험합니다. 창이 잠깐 여러 개 뜨니 그대로 두세요."
run ./inside/build.sh payload; ok "Passed, and copied to your home folder" "통과했고, 사용자 폴더에 넣었습니다"
fi
fi

# The password is needed only for a new or changed loader. The hash covers its code, its settings and the team.
CHANGED=; [ -n "$BASIC" ] || NEW=$(hash_of $LOADER)
if [ -n "$BASIC" ]; then :
elif [ -z "$NEW" ] || [ "$(hash_of $ADDITION)" != "$NEW" ] || ! codesign --verify --strict $ADDITION 2>/dev/null; then
  step "Installing the loader in /Library/ScriptingAdditions. macOS asks for your password." "로더를 /Library/ScriptingAdditions에 설치합니다. macOS가 암호를 물어봅니다."
  sudo /bin/bash -c 'set -e; mkdir -p /Library/ScriptingAdditions; rm -rf "$2.new"; ditto "$1" "$2.new"; chown -R root:wheel "$2.new"; rm -rf "$2"; mv "$2.new" "$2"' - "$PWD/$LOADER" $ADDITION \
    || stop "The loader was not installed. Run ./install.sh again when you are ready." "로더를 설치하지 못했습니다. 준비되면 ./install.sh를 다시 실행하세요."
  CHANGED=1; ok "Installed" "완료"
fi

step "Installing the app in ~/Applications" "앱을 ~/Applications에 설치"
mkdir -p "$HOME/Applications"; rm -rf "$APP.new"; run ditto "$APPSRC" "$APP.new"
[ -n "$READY" ] || rm -rf "$APPSRC"      # or Spotlight would offer it as a second Finder Mate
if pkill -x FinderMate; then for _ in 1 2 3 4 5 6 7 8 9 10; do pgrep -x FinderMate >/dev/null || break; sleep 0.3; done; fi
rm -rf "$APP"; run mv "$APP.new" "$APP"; ok "Installed" "완료"

# A loader that is in Finder already takes the new version in at once; otherwise the app does it when it opens.
if [ -n "$BASIC" ]; then defaults write local.findermate basic -bool true; else defaults delete local.findermate basic 2>/dev/null; fi
WAS=; [ -n "$BASIC" ] || { WAS=$(./$FM status 2>/dev/null) && [ "$WAS" != "loader only" ] && ./$FM load >>$LOG 2>&1; }
# Right after the old one has quit, macOS sometimes refuses to open it.
for _ in 1 2 3 4 5; do open "$APP" 2>>$LOG; sleep 1; pgrep -x FinderMate >/dev/null && break; done
pgrep -x FinderMate >/dev/null || stop "It is installed, but it did not open. Open Finder Mate in ~/Applications." "설치했지만 앱이 열리지 않았습니다. ~/Applications의 Finder Mate를 직접 열어 주세요."

# Finder keeps running the old right-click menu, and does not bring back one that quit. Only for those who have turned it on.
MENU=local.findermate.menu
if pluginkit -m -A -i $MENU 2>/dev/null | grep -q '^+'; then pluginkit -e ignore -i $MENU; sleep 1; pluginkit -e use -i $MENU; fi

V=$(defaults read "$APP/Contents/Info" CFBundleShortVersionString); IN=
[ -n "$BASIC" ] || for _ in 1 2 3 4 5 6 7 8; do case "$(./$FM status 2>/dev/null)" in "$(cat "$INSIDE/current")":*) IN=1; break ;; esac; sleep 1; done
printf '\n'
if [ -n "$BASIC" ]; then t "Finder Mate $V is installed in basic mode." "Finder Mate ${V}을(를) 기본 모드로 설치했습니다."
elif [ -n "$CHANGED" ] && [ -n "$WAS" ]; then
  t "Finder Mate $V is installed. Restart Finder once to use it: hold Option, right-click Finder in the Dock, and choose Relaunch." "Finder Mate ${V}을(를) 설치했습니다. Finder를 한 번 다시 켜 주세요. Option 키를 누른 채 Dock의 Finder를 오른쪽 클릭하고 재실행을 고르면 됩니다."
elif [ -n "$IN" ]; then t "Finder Mate $V is installed and running." "Finder Mate ${V}을(를) 설치했고, 작동 중입니다."
else
  t "Finder Mate $V is installed, but it is not in Finder yet." "Finder Mate ${V}을(를) 설치했지만 아직 Finder에 들어가지 않았습니다."
  if pgrep -x TotalFinder >/dev/null; then t "TotalFinder is running. Quit it first." "TotalFinder가 켜져 있습니다. 먼저 종료해 주세요."; fi
  t "Allow what macOS asks for. Then open Finder Mate once more to see its settings and status." "macOS가 묻는 권한을 허용해 주세요. 그다음 Finder Mate를 한 번 더 열면 설정과 상태가 보입니다."
fi
if ! report 8; then printf '\n'; t "To check again after you have done what is marked ✗: bash \"$PWD/install.sh\" --status" "✗ 표시된 것을 마친 뒤 다시 확인하려면: bash \"$PWD/install.sh\" --status"; fi
exit 0
