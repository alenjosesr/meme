#!/bin/zsh
set -euo pipefail
cd "${0:A:h}"
app="${1:-build/meme.app}"
mkdir -p "$app/Contents/MacOS" "$app/Contents/Resources/Art"
xcrun swiftc -swift-version 5 -O -target "$(uname -m)-apple-macosx13.0" World.swift CompanionAnimation.swift Views.swift EyeBreaks.swift Care.swift Persona.swift Manners.swift Memory.swift MemoryVoices.swift Brain.swift Glass.swift Updates.swift Desktop.swift Home.swift main.swift -Xlinker -weak_framework -Xlinker FoundationModels -o "$app/Contents/MacOS/meme"
cp Info.plist "$app/Contents/Info.plist"
cp Art/*.png "$app/Contents/Resources/Art/"
cp LICENSE.txt window-seat.jpg meme.icns "$app/Contents/Resources/"
codesign --force --sign - "$app"
codesign --verify --strict "$app"
