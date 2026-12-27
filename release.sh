#!/bin/bash
# release.sh  makes dist/FinderMate-<version>.zip, the ready-made download, signed with the certificate of Finder Mate
# The certificate says only "Finder Mate". Its key is in a keychain of its own; the password of that is in the login keychain.
set -e; cd "$(dirname "$0")"
K="$HOME/Library/Keychains/finder-mate-signing.keychain-db"; LEAF=$(sed -n 's/^LEAF=//p' install.sh)
security unlock-keychain -p "$(security find-generic-password -a finder-mate -s 'Finder Mate signing keychain' -w)" "$K"
# The old signature goes first: signing over it leaves the name and team of the developer in the file.
sign() { codesign --remove-signature "${@: -1}"; codesign --force --timestamp=none --keychain "$K" --sign "$LEAF" "$@" 2>/dev/null; codesign --verify --strict -R="certificate leaf = H\"$LEAF\"" "${@: -1}"; }
./build.sh | tail -1; FM_LEAF=$LEAF ./inside/build.sh; ./inside/build.sh test
V=$(defaults read "$PWD/build/Finder Mate.app/Contents/Info" CFBundleShortVersionString); D=dist/FinderMate-$V; rm -rf dist; mkdir -p $D/files
ditto "build/Finder Mate.app" "$D/files/Finder Mate.app"; ditto inside/build/FinderMate.osax $D/files/FinderMate.osax; ditto inside/build/FinderMatePayload.bundle $D/files/FinderMatePayload.bundle; cp inside/build/fm $D/files/fm
X="$D/files/Finder Mate.app/Contents/PlugIns/FinderMateMenu.appex"
strip -S -x "$D/files/Finder Mate.app/Contents/MacOS/FinderMate" "$X/Contents/MacOS/FinderMateMenu" 2>/dev/null
/usr/libexec/PlistBuddy -c 'Delete :FMTeam' $D/files/FinderMate.osax/Contents/Info.plist
sign --entitlements menu/Menu.entitlements "$X"
for f in "$D/files/Finder Mate.app" $D/files/FinderMate.osax $D/files/FinderMatePayload.bundle $D/files/fm; do sign "$f"; done
/usr/libexec/PlistBuddy -c 'Print :NSPrincipalClass' $D/files/FinderMatePayload.bundle/Contents/Info.plist | sed 's/^FMPayload_//' >$D/files/current
grep -o '<key>FMTestedFinders</key><array>.*</array>' inside/build.sh | head -1 >$D/files/tested
cp install.sh LICENSE $D; cp "guide/Read Me First.html" $D
# nothing of this Mac or its owner may be in it
TEAM=$(codesign -dvv "build/Finder Mate.app" 2>&1 | sed -n 's/^TeamIdentifier=//p')
if grep -rlaiF -e "$(id -un)" -e "$(id -F)" -e "$(git config user.email)" -e "$TEAM" $D; then echo "personal traces in the files above: stopped"; exit 1; fi
(cd dist && ditto -c -k --norsrc --noextattr --keepParent FinderMate-$V FinderMate-$V.zip); shasum -a 256 dist/*.zip
rm -rf "build/Finder Mate.app" "dist/FinderMate-$V"      # or Spotlight would offer them as a second Finder Mate
