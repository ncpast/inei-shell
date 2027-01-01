#!/bin/bash
# Sleep (menu bar, lockscreen button).
#
#   suspend.sh            ask quickshell to lock (fades in), fade to black, then it calls
#                         back with --now. Falls back to suspending directly if quickshell
#                         isn't running.
#   suspend.sh --now      the screen is black: actually suspend.
#   suspend.sh --resumed  called by quickshell right after waking up.

# log of the last few sleeps, kept across reboots
log="${XDG_STATE_HOME:-$HOME/.local/state}/inei/sleep.log"
mkdir -p "$(dirname "$log")"
note() {
    {
        echo "$(date '+%F %T') $1 | locked=$(timeout 2 qs ipc call lock isLocked 2>&1 | tail -1) black=$(timeout 2 qs ipc call lock dimLevel 2>&1 | tail -1)"
        timeout 2 hyprctl monitors all -j | jq -c '.[] | {name, hz: .refreshRate, disabled, dpms: .dpmsStatus}'
    } >> "$log" 2>&1
    tail -n 200 "$log" > "$log.tmp" && mv "$log.tmp" "$log"
}

# External monitor off / on. It doesn't come back by itself after a sleep (everything stayed black),
# but it does when it's turned off before and freshly on after. Does nothing without one.
monitor() {
    timeout 2 hyprctl dispatch "function()
        local name = require(\"modules.external\").name()
        if name then hl.dispatch(hl.dsp.dpms({ action = \"$1\", monitor = name })) end
    end"
}

case "$1" in
    --now)
        # hyprsunset doesn't survive a suspend; stop it while the screen is black, so the
        # colour change isn't visible
        killall -9 hyprsunset 2>/dev/null
        note "going to sleep"
        monitor off >/dev/null
        sleep 0.5
        systemctl suspend
        # That returns right away, while falling asleep can take 10-20 s. Wait for the sleep to
        # begin (up to 15 s, in case it's refused), then for it to be over.
        state() { systemctl show -P ActiveState systemd-suspend.service; }
        for _ in {1..75}; do [ "$(state)" = activating ] && break; sleep 0.2; done
        while [ "$(state)" = activating ]; do sleep 0.2; done
        # Hyprland can take a moment to answer
        for _ in {1..10}; do [ "$(monitor on)" = ok ] && break; sleep 0.3; done
        note "awake"
        sleep 3
        timeout 2 qs ipc call lock wake  # in case the wake-up signal got lost
        note "done"
        ;;
    --resumed)
        pgrep -x hyprsunset >/dev/null || setsid -f hyprsunset --temperature 4500 >/dev/null 2>&1
        ;;
    *)
        qs ipc call lock suspend 2>/dev/null || exec "$0" --now
        ;;
esac
