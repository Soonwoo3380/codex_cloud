#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")"
app=CodexCloud.app/Contents
mkdir -p "$app/MacOS" "$app/Resources" .build
cp Info.plist "$app/"
cp -R Cloud.icns Resources/*.lproj "$app/Resources/"
if [[ "${1:-}" == "--universal" ]]; then
    for arch in arm64 x86_64; do
        xcrun swiftc -O -swift-version 5 -target "$arch-apple-macosx14.0" Sources/*.swift -o ".build/$arch"
    done
    xcrun lipo -create .build/arm64 .build/x86_64 -output "$app/MacOS/CodexCloud"
else
    xcrun swiftc -O -swift-version 5 -target "$(uname -m)-apple-macosx14.0" Sources/*.swift -o "$app/MacOS/CodexCloud"
fi
codesign --force --sign - CodexCloud.app
codesign --verify --strict CodexCloud.app
