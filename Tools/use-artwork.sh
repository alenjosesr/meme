#!/bin/zsh
# Use your own pictures for a companion, on this Mac only.
#   Tools/use-artwork.sh ironman standing.png waving.png flying.png landing.png
#   Tools/use-artwork.sh ironman --remove
# Give one to four PNGs with a transparent background, facing right. Missing poses reuse the
# first picture. They go to ~/Library/Application Support/meme/Art, never into the app, the
# repository or a download. Use only pictures you have the right to use.
set -euo pipefail
kind="${1:?which companion? e.g. ironman, spiderman, groot, corgi}"; shift
folder="${MEME_ART_DIR:-$HOME/Library/Application Support/meme/Art}"
here="${0:A:h}"
[[ -f "$here/../Art/crew-$kind-0.png" ]] || { print -u2 "No companion called \"$kind\" takes custom art."; exit 1 }
if [[ "${1:-}" == --remove ]]; then
  rm -f "$folder"/crew-"$kind"-[0-3](|-left).png(N)
  print "Back to the built-in $kind. Reopen meme to see it."; exit 0
fi
(( $# >= 1 && $# <= 4 )) || { print -u2 "Give one to four PNG files."; exit 1 }
mkdir -p "$folder"
exec xcrun swift "$here/FitArtwork.swift" "$folder/crew-$kind" "$@"
