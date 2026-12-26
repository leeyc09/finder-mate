#!/bin/bash
# Builds build/Finder Mate.app. Signs with the first development certificate, so that macOS keeps the permission between builds.
set -e; cd "$(dirname "$0")"
A="build/Finder Mate.app/Contents"; rm -rf build; mkdir -p "$A/MacOS" "$A/Resources"; cp -R lang/*.lproj icon/FinderMate.icns "$A/Resources"
cat > "$A/Info.plist" <<'P'
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0"><dict>
<key>CFBundleIdentifier</key><string>local.findermate</string>
<key>CFBundleName</key><string>Finder Mate</string>
<key>CFBundleExecutable</key><string>FinderMate</string>
<key>CFBundlePackageType</key><string>APPL</string>
<key>CFBundleIconFile</key><string>FinderMate</string>
<key>CFBundleShortVersionString</key><string>0.3.1</string>
<key>LSMinimumSystemVersion</key><string>14.0</string>
<key>LSUIElement</key><true/>
<key>NSAppleEventsUsageDescription</key><string>Used to read the paths of selected files and to add features to Finder.</string>
<key>CFBundleDevelopmentRegion</key><string>en</string>
<key>CFBundleLocalizations</key><array><string>en</string><string>ko</string><string>ja</string><string>zh-Hans</string><string>es</string></array>
</dict></plist>
P
swiftc -O -swift-version 5 -target arm64-apple-macosx14.0 Sources/*.swift -o "$A/MacOS/FinderMate"
ID=$(security find-identity -v -p codesigning | awk '/Apple Development/{print $2; exit}')
codesign --force --sign "${ID:--}" "build/Finder Mate.app"
"$A/MacOS/FinderMate" --logictest
