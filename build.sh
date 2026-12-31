#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")"

export MACOSX_DEPLOYMENT_TARGET=14.0
out="$PWD/.build"
mkdir -p "$out"
swift=(xcrun swiftc -swift-version 5 -module-cache-path "$out/ModuleCache")
app="$out/LeafMD.app"
options=(-O)
work=""
case "${1:-build}" in
  build) ;;
  test)
    # Keep every writable fixture inside a new, isolated directory.
    work=$(mktemp -d "$out/test.XXXXXXXX")
    trap 'rm -rf "$work"' EXIT
    app="$work/LeafMDTest.app"
    options=(-D TEST Tests/Smoke.swift)
    ;;
  *) echo "Usage: ./build.sh [build|test]" >&2; exit 2 ;;
esac

contents="$app/Contents"
mkdir -p "$contents/MacOS" "$contents/Resources"
cp Resources/Info.plist "$contents/"
cp Resources/style.css "$contents/Resources/"
if [[ -n "${work:-}" ]]; then
  plutil -replace CFBundleIdentifier -string local.leafmd.smoketest "$contents/Info.plist"
  plutil -remove CFBundleDocumentTypes "$contents/Info.plist"
  plutil -remove UTImportedTypeDeclarations "$contents/Info.plist"
  cp Tests/fixture.md "$work/示例.md"
  cp Tests/fixture.md "$work/Other.md"
  cp docs/leafmd.png "$work/icon.png"
else
  "${swift[@]}" Tools/Icon.swift -o "$out/draw-icon"
  (cd "$out" && ./draw-icon && iconutil -c icns LeafMD.iconset -o "$contents/Resources/LeafMD.icns")
fi

"${swift[@]}" -import-objc-header Sources/Markdown.h Sources/*.swift "${options[@]}" \
  -lcmark-gfm -o "$contents/MacOS/LeafMD"
plutil -lint "$contents/Info.plist"
codesign --force --sign - "$app"
codesign --verify --strict "$app"

if [[ -n "${work:-}" ]]; then
  open -n -W --stdout "$work/output" --stderr "$work/errors" -a "$app" "$work/示例.md"
  cat "$work/output" "$work/errors"
  grep -q '^PASS ' "$work/output" && ! grep -q '^FAIL ' "$work/output" || exit 1
else
  echo "Built $app"
fi
