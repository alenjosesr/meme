#!/bin/zsh
# Build the Apple Silicon release image on a Mac.
set -euo pipefail
cd "${0:A:h:h}"
if [[ "$(uname -m)" != arm64 ]]; then
  print -u2 "Run this script in a native Apple Silicon shell."
  exit 1
fi
notarize=false
case "${1:-}" in
  --notarize) notarize=true ;;
  "") ;;
  *) print -u2 "Usage: $0 [--notarize]"; exit 2 ;;
esac
if $notarize; then
  : "${APPLE_CERTIFICATE_BASE64:?Missing Apple certificate}" "${APPLE_CERTIFICATE_PASSWORD:?Missing certificate password}"
  : "${APPLE_ID:?Missing Apple Account email}" "${APPLE_TEAM_ID:?Missing Team ID}" "${APPLE_APP_SPECIFIC_PASSWORD:?Missing app-specific password}"
fi
mkdir -p build
stage=$(mktemp -d "$PWD/build/dmg.XXXXXX")
keychain="$stage/signing.keychain-db"
cleanup() {
  if [[ -f "$keychain" ]]; then security delete-keychain "$keychain" || true; fi
  rm -rf "$stage"
}
trap cleanup EXIT
submit_and_staple() {
  local archive="$1" target="$2" result="$stage/notary.json"
  local -a auth=(--keychain-profile meme-release --keychain "$keychain")
  xcrun notarytool submit "$archive" "${auth[@]}" --wait --timeout 90m --output-format json > "$result"
  if [[ "$(plutil -extract status raw -o - "$result")" != Accepted ]]; then
    xcrun notarytool log "$(plutil -extract id raw -o - "$result")" "${auth[@]}" >&2
    return 1
  fi
  xcrun stapler staple "$target"
  xcrun stapler validate "$target"
}
version=$(/usr/libexec/PlistBuddy -c 'Print CFBundleShortVersionString' Info.plist)
name="meme-${version}-arm64.dmg"
mkdir "$stage/volume"
./build.sh "$stage/volume/meme.app"
app="$stage/volume/meme.app"
if $notarize; then
  password=$(openssl rand -hex 32)
  security create-keychain -p "$password" "$keychain"
  security set-keychain-settings -lut 14400 "$keychain"
  security unlock-keychain -p "$password" "$keychain"
  printf '%s' "$APPLE_CERTIFICATE_BASE64" | base64 -D > "$stage/cert.p12"
  security import "$stage/cert.p12" -k "$keychain" -P "$APPLE_CERTIFICATE_PASSWORD" -T /usr/bin/codesign
  rm "$stage/cert.p12"
  security set-key-partition-list -S apple-tool:,apple:,codesign: -s -k "$password" "$keychain" >/dev/null
  identity=$(security find-identity -v -p codesigning "$keychain" | awk -v team="($APPLE_TEAM_ID)" '/"Developer ID Application: / && index($0,team) {print $2}')
  [[ "$identity" =~ '^[A-Fa-f0-9]{40}$' ]] || { print -u2 "Expected one valid Developer ID Application identity for this team"; exit 1; }
  xcrun notarytool store-credentials meme-release --keychain "$keychain" --apple-id "$APPLE_ID" --team-id "$APPLE_TEAM_ID" --password "$APPLE_APP_SPECIFIC_PASSWORD"
  unset APPLE_CERTIFICATE_PASSWORD APPLE_CERTIFICATE_BASE64 APPLE_APP_SPECIFIC_PASSWORD password
  codesign --force --keychain "$keychain" --sign "$identity" --timestamp --options runtime "$app"
  codesign --verify --strict "$app"
  ditto -c -k --keepParent "$app" "$stage/app.zip"
  submit_and_staple "$stage/app.zip" "$app"
fi
ln -s /Applications "$stage/volume/Applications"
hdiutil create -quiet -srcfolder "$stage/volume" -volname "meme $version" -fs HFS+ -format UDZO "$stage/$name"
if $notarize; then
  codesign --keychain "$keychain" --sign "$identity" --timestamp "$stage/$name"
  submit_and_staple "$stage/$name" "$stage/$name"
fi
hdiutil verify "$stage/$name"
mv "$stage/$name" "build/$name"
(cd build && shasum -a 256 "$name" > "$name.sha256")
print "Created build/$name"
