#!/bin/zsh
set -eu
cd "${0:A:h}"
version=$(plutil -extract CFBundleShortVersionString raw Info.plist)
stage=$(mktemp -d "${TMPDIR:-/tmp}/alabash.XXXXXX")
trap 'rm -rf "$stage"' EXIT
./make.sh "$stage/Alabash.app"
ln -s /Applications "$stage/Applications"
mkdir -p .build
image=".build/Alabash-${version}-$(uname -m).dmg"
hdiutil create -volname "Alabaş $version" -srcfolder "$stage" -format UDZO "$image"
hdiutil verify "$image"
shasum -a 256 "$image"
