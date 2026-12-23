#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/.."
app=.build/Tests.app/Contents
mkdir -p "$app/MacOS" "$app/Resources"
cp Info.plist "$app/"
cp -R Resources/*.lproj "$app/Resources/"
xcrun swiftc Sources/{Language,Limits,Activity,Refill}.swift Tests/main.swift -o "$app/MacOS/CodexCloud"
for lang in ko en; do
    "$app/MacOS/CodexCloud" -AppleLanguages "($lang)" --expect "$lang"
done
