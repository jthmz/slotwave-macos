#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/.."
export CLANG_MODULE_CACHE_PATH="$PWD/build_out/modules"
DIST=build_out/dist
APP="$DIST/Slotwave.app"
ditto "$DIST/SlotwaveEngine.app" "$APP"
PLIST="$APP/Contents/Info.plist"
swiftc -O -target "$(uname -m)-apple-macosx13.0" macos/Slotwave.swift -o "$APP/Contents/MacOS/Slotwave"
for key in CFBundleExecutable CFBundleDisplayName CFBundleName; do plutil -replace "$key" -string Slotwave "$PLIST"; done
plutil -remove LSBackgroundOnly "$PLIST" || true
plutil -replace CFBundleShortVersionString -string '1.63.1' "$PLIST"
plutil -replace CFBundleVersion -string '16301.2.2' "$PLIST"
plutil -replace LSMinimumSystemVersion -string '13.0' "$PLIST"
plutil -replace NSLocalNetworkUsageDescription -string 'Slotwave connects to your PS5 to list and transfer story saves.' "$PLIST"
plutil -replace NSHumanReadableCopyright -string 'Unofficial Mac port of SaveGarage JB-PS5 by chewlord76. Based on Save Garage by NotHGM (https://github.com/NotHGM/save-garage). GPL v3. See NOTICE.' "$PLIST"
plutil -replace NSAppTransportSecurity -json '{"NSAllowsLocalNetworking":true}' "$PLIST"
codesign --force --deep --sign - "$APP"
codesign --verify --deep --strict "$APP"
ditto -c -k --keepParent --norsrc "$APP" "$DIST/Slotwave-macOS-$(uname -m)-v1.63.1-mac.2.zip"
