#!/bin/zsh
# Build the Apple Silicon release image on a Mac.
set -euo pipefail
cd "${0:A:h:h}"
if [[ "$(uname -m)" != arm64 ]]; then
  print -u2 "Run this script in a native Apple Silicon shell."
  exit 1
fi
mkdir -p build
stage=$(mktemp -d "$PWD/build/dmg.XXXXXX")
trap 'rm -rf "$stage"' EXIT
version=$(/usr/libexec/PlistBuddy -c 'Print CFBundleShortVersionString' Info.plist)
name="meme-${version}-arm64.dmg"
mkdir "$stage/volume"
./build.sh "$stage/volume/meme.app"
ln -s /Applications "$stage/volume/Applications"
hdiutil create -quiet -srcfolder "$stage/volume" -volname "meme $version" -fs HFS+ -format UDZO "$stage/$name"
hdiutil verify "$stage/$name"
mv "$stage/$name" "build/$name"
(cd build && shasum -a 256 "$name" > "$name.sha256")
print "Created build/$name"
