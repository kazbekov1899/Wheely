#!/bin/sh
# Прогоняет тесты и собирает build/Wheely.app
# Для Apple silicon и Intel сразу: ARCHS="arm64 x86_64" ./build.sh
set -eu
cd "$(dirname "$0")"
ARCHS="${ARCHS:-$(uname -m)}"
OS=apple-macosx13.0
APP=build/Wheely.app
mkdir -p "$APP/Contents/MacOS"

swiftc -target "$(uname -m)-$OS" Sources/ScrollEngine.swift Sources/Exclusions.swift Tests/main.swift -o build/tests
build/tests

set --
for arch in $ARCHS; do
    swiftc -O -target "$arch-$OS" Sources/*.swift -o "build/Wheely-$arch"
    set -- "$@" "build/Wheely-$arch"
done
lipo -create "$@" -output "$APP/Contents/MacOS/Wheely"
cp Info.plist "$APP/Contents/Info.plist"
codesign --force --sign - "$APP"
echo "Готово: $APP"
