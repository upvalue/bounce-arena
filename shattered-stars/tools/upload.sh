#!/bin/sh
# Sends the zips made by tools/release.sh to the game's itch.io page.
#
#   tools/upload.sh            both
#   tools/upload.sh deck       only the Linux download
#   tools/upload.sh web        only the browser version
#
# Needs butler, itch.io's uploader, signed in once with `butler login`, and a
# page that already exists. Who can see the page is set on itch.io, not here.
#
# After the first browser upload, on the page's edit screen: tick "This file will
# be played in the browser" on the new file, delete the placeholder zip, and save.
# Later uploads update the same files, so this is only needed once.
set -eu
page=${ITCH_PAGE:-lanigon/shattered-stars}
what=${1:-all}
out=$HOME/box/slop/shattered-stars

case $what in all|deck|web) ;; *) echo "Choose deck, web or nothing for both" >&2; exit 2;; esac
command -v butler >/dev/null || { echo "butler isn't installed. On Arch it's in the AUR; see https://itch.io/docs/butler/" >&2; exit 1; }

# What tools/release.sh built last, such as 2026-12-22-73e6156.
version=$(cat "$out/version.txt")

# The names after the colon matter: "linux" is how itch.io knows what it is for.
if [ "$what" != web ]; then
	butler push "$out/shattered-stars-steam-deck.zip" "$page:linux" --userversion "$version"
fi
if [ "$what" != deck ]; then
	butler push "$out/shattered-stars-web.zip" "$page:web" --userversion "$version"
fi
