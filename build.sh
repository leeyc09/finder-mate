#!/bin/bash
# Builds build/Finder Mate.app. Signs with the first development certificate, so that macOS keeps the permission between builds.
set -e; cd "$(dirname "$0")"
A="build/Finder Mate.app/Contents"; rm -rf build; mkdir -p "$A/MacOS"
cat > "$A/Info.plist" <<'P'
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0"><dict>
<key>CFBundleIdentifier</key><string>local.findermate</string>
<key>CFBundleName</key><string>Finder Mate</string>
<key>CFBundleExecutable</key><string>FinderMate</string>
<key>CFBundlePackageType</key><string>APPL</string>
<key>CFBundleShortVersionString</key><string>0.1</string>
<key>LSMinimumSystemVersion</key><string>14.0</string>
<key>LSUIElement</key><true/>
<key>NSAppleEventsUsageDescription</key><string>선택한 파일의 경로를 읽고 듀얼 모드 창을 여는 데 사용합니다.</string>
</dict></plist>
P
swiftc -O -swift-version 5 -target arm64-apple-macosx14.0 Sources/*.swift -o "$A/MacOS/FinderMate"
ID=$(security find-identity -v -p codesigning | awk '/Apple Development/{print $2; exit}')
codesign --force --sign "${ID:--}" "build/Finder Mate.app"
"$A/MacOS/FinderMate" --logictest
