# Drive and photograph a throwaway copy of the built meme, without typing or moving the pointer.
# The copy has its own bundle ID and preferences, so the installed meme and its data are untouched.
#   source Tools/UIAudit/ui.sh <output folder>
#   launch dark; size 940 660; go Focus; shot focus; quit
# Needs Accessibility and Screen Recording permission for the terminal.
UIA_OUT="${1:?output folder}"; mkdir -p "$UIA_OUT"
UIA_HERE="${${(%):-%x}:A:h}"
UIA_APP="$UIA_OUT/meme-audit.app"
export MEME_ID=local.memecat.desktop.audit
[[ "$UIA_OUT/ax" -nt "$UIA_HERE/ax.swift" ]] || xcrun swiftc -O -o "$UIA_OUT/ax" "$UIA_HERE/ax.swift"
ax() { "$UIA_OUT/ax" "$@"; }
go() { ax menu Go "$1"; sleep 1; }
size() { ax size "$1" "$2"; sleep 0.6; }
pos() { ax pos "$1" "$2"; sleep 0.3; }
# The main window is the biggest one on the normal layer.
shot() {
  local id=$(ax windows | awk '$4==0 {print $2*$3, $1}' | sort -rn | head -1 | cut -d' ' -f2)
  screencapture -o -x -l"$id" "$UIA_OUT/$1.png" && sips -Z "${2:-1100}" "$UIA_OUT/$1.png" >/dev/null
}
# Copies build/meme.app under the audit ID, with a copy of your preferences.
prepare() {
  rm -rf "$UIA_APP"; ditto "$UIA_HERE/../../build/meme.app" "$UIA_APP"
  /usr/libexec/PlistBuddy -c "Set :CFBundleIdentifier $MEME_ID" "$UIA_APP/Contents/Info.plist"
  codesign --force --sign - "$UIA_APP" 2>/dev/null
  defaults export local.memecat.desktop - | defaults import "$MEME_ID" -
  defaults write "$MEME_ID" openHomeAtLaunch -bool true
}
# Only ever stops the audit copy: it matches the copy's own path.
quit() { pkill -f "$UIA_APP/Contents/MacOS/meme"; sleep 1; }
# launch dark|light [extra arguments], e.g. --own-window or --laser-demo. -g keeps your app in front.
launch() {
  local look=(); [[ "$1" == light ]] && look=(-NSRequiresAquaSystemAppearance YES)
  quit
  open -g -n "$UIA_APP" --args $look "${@:2}"
  sleep 5
}
