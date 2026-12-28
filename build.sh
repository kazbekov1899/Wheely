#!/bin/sh
# Прогоняет тесты и собирает build/Wheely.app
set -eu
cd "$(dirname "$0")"
TARGET="$(uname -m)-apple-macosx13.0"
APP=build/Wheely.app
mkdir -p "$APP/Contents/MacOS"

swiftc -target "$TARGET" Sources/ScrollEngine.swift Sources/Exclusions.swift Tests/main.swift -o build/tests
build/tests

swiftc -O -target "$TARGET" Sources/*.swift -o "$APP/Contents/MacOS/Wheely"
cp Info.plist "$APP/Contents/Info.plist"
codesign --force --sign - "$APP"
echo "Готово: $APP"
