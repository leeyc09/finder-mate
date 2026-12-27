#!/bin/bash
# build.sh          builds the loader (build/FinderMate.osax), the payload and the fm tool; installs nothing
# build.sh test     builds the payload and tries it in a stand-in for Finder
# build.sh payload  the same, then puts it in the user's folder and makes it the current one
set -e; cd "$(dirname "$0")"; mkdir -p build
ID=$(security find-identity -v -p codesigning | awk '/Apple Development/{print $2; exit}'); [ -n "$ID" ] || { echo "no development certificate"; exit 1; }
F="-arch arm64e -mmacosx-version-min=14.0 -fobjc-arc -framework Cocoa -Wall -Wno-arc-performSelector-leaks -Wno-undeclared-selector -Wno-four-char-constants -fvisibility=hidden"
H='<?xml version="1.0" encoding="UTF-8"?><!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd"><plist version="1.0"><dict>'
S=b$(date +%m%d%H%M%S); B=build/FinderMatePayload.bundle; rm -rf $B; mkdir -p $B/Contents/MacOS $B/Contents/Resources; cp -R ../lang/*.lproj $B/Contents/Resources     # a new class name each time, so that old and new can meet in one Finder
clang $F -bundle -DFM_CLASS=FMPayload_$S '-DFM_NAME="FMPayload_'$S'"' Payload.m -framework QuartzCore -o $B/Contents/MacOS/FinderMatePayload
echo "$H<key>CFBundleIdentifier</key><string>local.findermate.payload</string><key>CFBundleName</key><string>FinderMatePayload</string><key>CFBundleExecutable</key><string>FinderMatePayload</string><key>CFBundlePackageType</key><string>BNDL</string><key>CFBundleVersion</key><string>1</string><key>NSPrincipalClass</key><string>FMPayload_$S</string></dict></plist>" > $B/Contents/Info.plist
codesign --force --sign "$ID" $B 2>/dev/null
TEAM=$(codesign -dvv $B 2>&1 | sed -n "s/^TeamIdentifier=//p")
if [ "$1" = test ] || [ "$1" = payload ]; then      # nothing goes into Finder that has not survived the harness
  clang -arch arm64e -mmacosx-version-min=14.0 -fobjc-arc -Wno-arc-performSelector-leaks -framework Cocoa Harness.m -o build/harness; codesign --force --sign "$ID" build/harness 2>/dev/null
  R=0; for half in "1 2 101 102 201" "3 4 103 104 202"; do      # all ten at once keep the window server so busy that the colors come seconds late
    P=(); for n in $half; do build/harness $B $((n > 200 ? 60 : 150)) $n 2>build/harness$n.log & P+=($!); done; for q in "${P[@]}"; do wait $q || R=1; done; done
  [ $R = 0 ] || { echo "the harness failed: not installed"; exit 1; }; [ "$1" = test ] && exit
fi
if [ "$1" = payload ]; then
  D="$HOME/Library/Application Support/Finder Mate/inside"; mkdir -p "$D/$S"; ditto $B "$D/$S/FinderMatePayload.bundle"; echo $S > "$D/current"; echo "current $S"; exit
fi
A=build/FinderMate.osax; O=$A/Contents; rm -rf $A; mkdir -p $O/MacOS $O/Resources
clang $F ${FM_LEAF:+-DFM_LEAF="@\"$FM_LEAF\""} -bundle Loader.m -framework Carbon -framework Security -o $O/MacOS/FinderMate
clang -arch arm64 -mmacosx-version-min=14.0 -fobjc-arc -Wno-four-char-constants -framework Cocoa fm.m -o build/fm
echo "$H<key>CFBundleIdentifier</key><string>local.findermate.loader</string><key>CFBundleName</key><string>FinderMate</string><key>CFBundleExecutable</key><string>FinderMate</string><key>CFBundlePackageType</key><string>osax</string><key>CFBundleVersion</key><string>2</string><key>FMTeam</key><string>$TEAM</string><key>FMTestedFinders</key><array><string>1865.1.20</string></array><key>OSAScriptingDefinition</key><string>FinderMate.sdef</string><key>OSAXHandlers</key><dict><key>Events</key><dict><key>FMATload</key><dict><key>Handler</key><string>FMStart</string><key>Context</key><string>Process</string><key>ThreadSafe</key><false/></dict></dict></dict></dict></plist>" > $O/Info.plist
echo '<?xml version="1.0" encoding="UTF-8"?><!DOCTYPE dictionary SYSTEM "file://localhost/System/Library/DTDs/sdef.dtd"><dictionary title="Finder Mate"><suite name="Finder Mate" code="FMAT" description="Finder Mate"><command name="load Finder Mate" code="FMATload" description="Take Finder Mate into Finder"><result type="text" description="what happened"/></command></suite></dictionary>' > $O/Resources/FinderMate.sdef
plutil -lint -s $O/Info.plist $B/Contents/Info.plist
codesign --force --sign "$ID" $A 2>/dev/null; codesign --force --sign "$ID" build/fm 2>/dev/null; echo "built, team ${TEAM:+set}"
