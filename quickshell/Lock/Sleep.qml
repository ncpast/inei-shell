import Quickshell
import Quickshell.Io
import QtQuick

/*
* Script for putting the device to sleep 
*
* Lock, fade to black, ask the system to sleep
* 
* System: "about to sleep" -> prepare() lock (if it isn't yet), external monitor off
* *asleep*
* System: "awake again" -> wake() external monitor on, fade back from black
* 
* prepare() and wake() run for every sleep, also ones that didn't start with the button (e.g. lid).
*/

Scope {
    id: root

    required property var lock           // Lock.qml
    property real dim: 0                 // black over the lockscreen, 0 - 1 (drawn by LockContent.qml)

    property bool requested: false       // sleep() was called; fading once the lock is up
    property bool preparing: false       // the system is about to sleep and waits for us

    function sleep() {
        if (requested || preparing || dim > 0) return
        requested = true
        if (lock.secure) fadeToBlack.start()
        else lock.lock()    // continues in onSecureChanged
    }

    function prepare() {
        log("going to sleep")
        requested = false
        preparing = true
        lock.password = ""  // a half-typed one shouldn't survive the sleep
        if (lock.secure) screensOff.running = true
        else lock.lockNow() // continues in onSecureChanged
    }

    function wake() {
        log("awake")
        requested = false
        preparing = false
        holdSleep.running = true    // for the next sleep
        screensOn.running = true
        lock.reset()
        fadeToBlack.stop()
        fadeFromBlack.start()
    }

    Connections {
        target: root.lock
        function onSecureChanged() {
            if (!root.lock.secure) return
            if (root.preparing) screensOff.running = true
            else if (root.requested) fadeToBlack.start()
        }
    }

    // Signals from logind 
    // PrepareForSleep (true = about to sleep, (false = otherwise
    Process {
        running: true
        command: ["gdbus", "monitor", "--system", "--dest", "org.freedesktop.login1",
                  "--object-path", "/org/freedesktop/login1"]
        stdout: SplitParser {
            onRead: line => {
                if (line.includes("PrepareForSleep (true")) root.prepare()
                else if (line.includes("PrepareForSleep (false")) root.wake()
            }
        }
    }

    // Makes the system wait with sleeping until the monitor is off (max 5 s)
    // cat just keeps it running until quickshell exits
    Process {
        id: holdSleep
        running: true
        stdinEnabled: true
        command: ["systemd-inhibit", "--what=sleep", "--mode=delay", "--who=quickshell",
                  "--why=Lock and turn the monitor off", "cat"]
    }

    Process {
        id: suspend
        command: ["systemctl", "suspend"]
        onExited: code => { if (code !== 0) root.wake() }   // refused: don't stay black
    }

    // Turn monitor and night light off before sleep and on after, otherwise they break
    function monitorPower(action) {
        return `hyprctl dispatch 'function() require("modules.external").power("${action}") end'`
    }

    Process {
        id: screensOff
        // 0.5 s: Hyprland answers before the monitor is really off
        command: ["sh", "-c", root.monitorPower("off") + "; sleep 0.5; killall -9 hyprsunset"]
        onExited: if (root.preparing) holdSleep.running = false // ready
    }

    Process {
        id: screensOn
        command: ["sh", "-c",
            "pgrep -x hyprsunset || setsid -f hyprsunset --temperature 4500 >/dev/null 2>&1; " + root.monitorPower("on")]
        onExited: code => { if (code !== 0) retry.start() } // Hyprland didn't answer yet
    }

    Timer {
        id: retry
        interval: 500
        onTriggered: screensOn.running = true
    }

    // Fade in
    NumberAnimation {
        id: fadeToBlack
        target: root
        property: "dim"
        to: 1
        duration: 300
        easing.type: Easing.InCubic
        onFinished: suspend.running = true
    }

    // Fade out 
    // not a number anim since its unreliable and may break
    Timer {
        id: fadeFromBlack
        interval: 16
        repeat: true
        onTriggered: {
            root.dim = Math.max(0, root.dim * 0.85 - 0.005)
            if (root.dim === 0) stop()
        }
    }

    function log(message) {
        Quickshell.execDetached(["logger", "-t", "inei-sleep", message])
    }
}
