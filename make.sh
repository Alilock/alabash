#!/bin/zsh
set -eu
cd "${0:A:h}"
app=${1:-.build/Alabash.app}
cache=${TMPDIR:-/tmp}/alabash-cache
mkdir -p "$cache" "$app/Contents/MacOS" "$app/Contents/Resources"
compile=(swiftc -module-cache-path "$cache" -target "$(uname -m)-apple-macos14.0")
"$compile[@]" Sources/Community.swift Sources/IdleGuard.swift Sources/FaceMatcher.swift Tests/IdleGuardTests.swift -o "$cache/tests"
"$cache/tests"
"$compile[@]" -O Sources/*.swift -o "$app/Contents/MacOS/Alabash"
cp Info.plist "$app/Contents/"
cp Alabash.icns "$app/Contents/Resources/"
cp -R en.lproj az.lproj "$app/Contents/Resources/"
cp LICENSE Bark.wav "$app/Contents/Resources/"
cp SFace-LICENSE.txt "$app/Contents/Resources/"
xcrun coremlcompiler compile SFace.mlmodel "$app/Contents/Resources/" >/dev/null
codesign --force --sign - "$app"
codesign --verify --deep --strict "$app"
