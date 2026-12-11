import Quickshell
import Quickshell.Io
import QtQuick
import "../../../Theme"

// The five busiest processes, ranked, with a kill button each. Polls only while `active`.
TuiPane {
    id: pp // Lol 
    property var    command: []        // prints "pid <tab> usage <tab> name" lines, busiest first
    property bool   active: false      // its page is on screen
    property var    procs: []          // [{ pid, usage, name }]
    property string usageHeader: "cpu%"

    // ending one of these would take the desktop down with it
    readonly property var protectedNames: ["Hyprland", "quickshell", "qs"]
    // what is on screen: follows procs, except while the pointer is over the list
    property var shownProcs: []
    function sync() { if (!listHover.hovered) shownProcs = procs }
    onProcsChanged: sync()

    title: "Proc"
    label: "top 5"
    hints: [["tab", "switch"], ["esc", "close"]]

    Process {
        id: poll
        environment: ({ LC_ALL: "C" })   // a decimal point, not a comma
        command: pp.command
        stdout: StdioCollector {
            onStreamFinished: pp.procs = pp.parse(text)
        }
    }
    Timer {
        interval: 2000
        running: pp.active
        repeat: true
        triggeredOnStart: true
        onTriggered: poll.running = true
    }
    function parse(text) {
        const list = []
        for (const line of text.trim().split("\n")) {
            const f = line.split("\t")
            if (f.length >= 3) list.push({ pid: parseInt(f[0]), usage: parseFloat(f[1]), name: f[2] })
        }
        return list
    }
    function terminate(pid) {
        Quickshell.execDetached(["kill", String(pid)])   // SIGTERM: lets it close cleanly
        procs = procs.filter(p => p.pid !== pid)
        shownProcs = shownProcs.filter(p => p.pid !== pid)
        poll.running = true
    }

    HoverHandler {
        id: listHover
        onHoveredChanged: pp.sync()
    }
    ProcRow {
        header: true
        rankText: "#"
        nameText: "program"
        usageText: pp.usageHeader
    }
    // always five rows, so the pane (and with it the window) keeps its height
    Repeater {
        model: 5
        ProcRow {
            readonly property var proc: pp.shownProcs[index] ?? null
            empty: !proc
            rankText: proc ? index + 1 : "#"
            nameText: proc ? proc.name : "---------"
            usageText: proc ? Math.round(proc.usage) : "0"
            usageColor: proc ? Theme.alertColor(proc.usage / 100) : Theme.border
            selected: proc !== null && rowHover.hovered
            killable: proc !== null && !pp.protectedNames.includes(proc.name)
            onKill: pp.terminate(proc.pid)
            HoverHandler { id: rowHover }
        }
    }
}
