#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/.."
version=$(plutil -extract CFBundleShortVersionString raw Info.plist)
if [[ -n "${GITHUB_REF_NAME:-}" && "$GITHUB_REF_NAME" != "v$version" ]]; then
    echo "Tag must match v$version" >&2
    exit 1
fi
app=CodexCloud.app
codesign --verify --strict "$app"
test "$(plutil -extract CFBundleShortVersionString raw "$app/Contents/Info.plist")" = "$version"
archs=$(xcrun lipo -archs "$app/Contents/MacOS/CodexCloud")
[[ " $archs " == *" arm64 "* && " $archs " == *" x86_64 "* ]] || exit 1
mkdir -p dist
zip="CodexCloud-$version-universal.zip"
ditto -c -k --norsrc --keepParent "$app" "dist/$zip"
(cd dist && shasum -a 256 "$zip" > "$zip.sha256" && shasum -a 256 -c "$zip.sha256")
