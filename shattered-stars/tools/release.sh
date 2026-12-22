#!/bin/sh
# Builds the game for the Steam Deck and for browsers, ready for itch.io.
#
#   tools/release.sh            both, from the latest commit
#   tools/release.sh deck       only the Steam Deck (and other Linux PCs)
#   tools/release.sh web        only the browser version
#   REF=my-branch tools/release.sh     from another commit or branch
#
# It builds what is committed, in its own copy, so unfinished changes are left
# out and an open editor or game isn't disturbed. This folder is synchronized
# between computers, so nothing large is kept in it: the zips go in
# ~/box/slop/shattered-stars and the copy in ~/.cache/shattered-stars.
set -eu
cd "$(dirname "$0")/.."
root=$PWD
ref=${REF:-HEAD}
what=${1:-all}
name=shattered-stars
version=$(git show -s --format=%cd --date=format:%Y-%m-%d "$ref")-$(git rev-parse --short "$ref")
work=$HOME/.cache/shattered-stars
out=$HOME/box/slop/shattered-stars

case $what in all|deck|web) ;; *) echo "Choose deck, web or nothing for both" >&2; exit 2;; esac

mkdir -p "$work/src" "$out"
# Keep .godot, which holds the imported art: making it again is slow.
find "$work/src" -mindepth 1 -maxdepth 1 ! -name .godot -exec rm -rf {} +
git archive "$ref" | tar -x -C "$work/src"
# The export settings are the ones in this folder, even if they aren't committed.
cp export_presets.cfg "$work/src/"

echo "Importing $version (slow the first time)"
godot --headless --path "$work/src" --import >"$work/import.log" 2>&1 ||
	{ tail -20 "$work/import.log"; exit 1; }

# Godot can report a failed export and still exit with 0, so check for the file.
export_game() { # preset, file
	rm -rf "$(dirname "$2")"
	mkdir -p "$(dirname "$2")"
	godot --headless --path "$work/src" --export-release "$1" "$2" >"$work/export.log" 2>&1 || true
	[ -s "$2" ] || { cat "$work/export.log"; echo "The $1 export failed" >&2; exit 1; }
}

if [ "$what" != web ]; then
	export_game "Steam Deck" "$work/$name/$name.x86_64"
	chmod +x "$work/$name/$name.x86_64"
	cp "$root/tools/steam-deck.txt" "$work/$name/README.txt"
	echo "$version" >"$work/$name/version.txt"
	rm -f "$out/$name-steam-deck.zip"
	(cd "$work" && zip -qr "$out/$name-steam-deck.zip" "$name")
fi
if [ "$what" != deck ]; then
	export_game Web "$work/web/index.html"
	rm -f "$out/$name-web.zip"
	# itch.io needs index.html at the top of the zip.
	(cd "$work/web" && zip -qr "$out/$name-web.zip" .)
fi
echo "$version" >"$out/version.txt"
echo "Built $version:"
ls -lh "$out"
