#!/bin/bash
# Keeps the wallpaper the same when the main screen changes (modules/external.lua: at login, and when
# the ASUS monitor is plugged in / unplugged). awww remembers a wallpaper per screen, so a new screen
# would come up black, or with whatever it showed last time.
#
# The last main screen is remembered in $state; its wallpaper is copied to the current one.

state="${XDG_STATE_HOME:-$HOME/.local/state}/inei/main-screen"
mkdir -p "$(dirname "$state")"
exec 9>"$state.lock"; flock 9      # one at a time

# wait for the wallpaper daemon to be up and showing something on the main screen (not a mirror)
for _ in $(seq 60); do
    main=$(hyprctl monitors -j | jq -r '.[0].name // empty')
    [ -n "$main" ] && awww query 2>/dev/null | grep -q " $main: " && break
    main=
    sleep 0.25
done
[ -n "$main" ] || exit 1
sleep 0.5                           # let awww restore its own wallpaper there first

# a screen's wallpaper: the last of the NUL-separated fields in awww's cache
cache="${XDG_CACHE_HOME:-$HOME/.cache}/awww/$(awww --version | grep -oE '[0-9][0-9.]*' | head -1)"
wallpaper() { [ -f "$cache/$1" ] && tr '\0' '\n' < "$cache/$1" | tail -n 1; }

last=$(cat "$state" 2>/dev/null || echo eDP-1)
if [ "$last" != "$main" ]; then
    image=$(wallpaper "$last")
    if [ -f "$image" ] && [ "$image" != "$(wallpaper "$main")" ]; then
        awww img -o "$main" --transition-type fade --transition-duration 1 "$image" 9>&- || exit 1
    fi
fi
echo "$main" > "$state"
