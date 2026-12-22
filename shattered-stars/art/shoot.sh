#!/bin/sh
# Saves pictures of the art scene without opening a window on the desktop. Needs mango (this is for cachy).
#   sh art/shoot.sh /some/folder [--view=game] [--limit=1] [--name=_after]
#   SCENE=res://art/ship/lineup.tscn sh art/shoot.sh /some/folder
set -e
out=$(mkdir -p "$1" && cd "$1" && pwd); shift
root=$(cd "$(dirname "$0")/.." && pwd)
run=$(mktemp -d); chmod 700 "$run"
trap 'kill $screen 2>/dev/null; rm -rf "$run"' EXIT
export XDG_RUNTIME_DIR="$run" WLR_BACKENDS=headless WLR_LIBINPUT_NO_DEVICES=1
unset WAYLAND_DISPLAY DISPLAY DBUS_SESSION_BUS_ADDRESS
: > "$run/mango.conf"
mango -c "$run/mango.conf" > "$run/mango.log" 2>&1 &
screen=$!
sleep 2
WAYLAND_DISPLAY=$(ls "$run" | grep '^wayland-[0-9]*$' | head -1) timeout 120 godot --path "$root" --display-driver wayland --audio-driver Dummy \
	--resolution 1280x800 "${SCENE:-res://art/hifi/hifi.tscn}" -- "--shots=$out" "$@"
