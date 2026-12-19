pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Services.UPower
import "../Theme"
import "../Utils"

Item {
    id: root

    property int cpu_temp: 0
    property int gpu_temp: 0
    // false until nvidia-smi gives a real reading, and again if it errors or reports 0 (no NVIDIA GPU /
    // driver, e.g. on an integrated GPU): the GPU sensor and its popup line are hidden meanwhile
    property bool gpu_available: false
    property real   gpu_load: 0         // 0..1, nvidia-smi utilization.gpu
    property string gpu_name: ""
    property string gpu_driver: ""

    property string cpu_name: ""        // /proc/cpuinfo model name, read once

    // CPU load from /proc/stat, 0..1: the whole CPU, and each thread (logical CPU: cpu0, cpu1, ...) in order
    property real cpu_load: 0
    property var  cpu_core_loads: []
    property var  _prevStat: ({})        // per line ("cpu", "cpu0", ...): { idle, total } at the last poll

    // CPU temperatures of the last Theme.cpu_history_seconds, one per poll, oldest first. Kept here
    // (always loaded) so the hardware monitor's chart is already full when it opens.
    property var  cpu_temp_history: []

    // Battery history for the hardware monitor's charge chart, read from the battery daemon's log
    // (Theme.battery_log_path, one {"t": unix secs on a Theme.battery_log_minutes grid, "p": %, "c":
    // plugged in} per line). Reloaded whenever the daemon appends. Keeps the last
    // Theme.battery_history_hours.
    property var  battery_history: []          // [{ t: ms, p: 0..100, c: plugged in }], oldest first
    property var  battery_last_charge: null    // { t: ms, p: 0..100 }: the last time it was unplugged, at p%

    FileView {
        id: batteryLog
        path: Theme.battery_log_path
        watchChanges: true
        printErrors: false
        onFileChanged: reload()
        onLoaded: {
            const since = Date.now() - Theme.battery_history_hours * 3600 * 1000
            const h = []
            for (const line of text().split("\n")) {
                if (!line.trim()) continue
                try {
                    const r = JSON.parse(line)
                    if (r.t * 1000 >= since) h.push({ t: r.t * 1000, p: r.p, c: !!r.c })
                } catch (e) {}                  // a half-written last line: skip it
            }
            root.battery_history = h
            // last unplug: a plugged-in sample followed by one on battery
            let last = null
            for (let i = 1; i < h.length; i++)
                if (h[i - 1].c && !h[i].c) last = { t: h[i].t, p: h[i - 1].p }
            if (last) root.battery_last_charge = last
        }
    }
    // unplugging between samples: the exact moment for "Last charged to"
    Connections {
        target: UPower
        function onOnBatteryChanged() {
            if (UPower.onBattery && UPower.displayDevice)
                root.battery_last_charge = { t: Date.now(), p: Math.round(UPower.displayDevice.percentage * 100) }
        }
    }

    property string network_type: ""
    property string network_icon: "󰤮"
    property int network_strength: 0

    Process {
        id: updateGpuTempProc
        // temperature, load, name, driver in one call: "45, 12, NVIDIA GeForce RTX 4060, 565.77"
        command: ["bash", "-c", "nvidia-smi --query-gpu=temperature.gpu,utilization.gpu,name,driver_version --format=csv,noheader,nounits | head -n 1"]

        // when it fails, nvidia-smi prints its error message on stdout, so only a number counts
        stdout: SplitParser {
            onRead: data => {
                const f = data.split(",").map(x => x.trim())
                const t = parseInt(f[0])
                root.gpu_available = !isNaN(t) && t > 0
                root.gpu_temp = root.gpu_available ? t : 0
                if (!root.gpu_available) return
                const u = parseInt(f[1])
                root.gpu_load = isNaN(u) ? 0 : Math.min(1, u / 100)
                if (f[2]) root.gpu_name = f[2]
                if (f[3]) root.gpu_driver = f[3]
            }
        }
        onExited: (exitCode, exitStatus) => {
            if (exitCode !== 0) {
                root.gpu_available = false
                root.gpu_temp = 0
                root.gpu_load = 0
            }
        }
    }

    Process {
        id: cpuNameProc
        running: true
        command: ["bash", "-c", "grep -m 1 'model name' /proc/cpuinfo | cut -d: -f2-"]
        stdout: SplitParser {
            // "Intel(R) Core(TM) Ultra 7 155H" -> "Intel Core Ultra 7 155H"
            onRead: data => root.cpu_name = data.replace(/\((R|TM)\)/g, "").replace(/\s+/g, " ").trim()
        }
    }

    Process {
        id: updateCpuTempProc
        command: ["bash", "-c", "sensors | awk '/Core/ {sum += $3; count++} END {print sum/count}'"]

        stdout: SplitParser {
            onRead: data => {
                cpu_temp = Math.round(data)
                cpu_temp_history = cpu_temp_history.concat([cpu_temp]).slice(-Theme.cpu_history_samples)
                //console.log(cpu_temp)
            }
        }
    }

    Process {
        id: updateCpuLoadProc
        running: true
        command: ["cat", "/proc/stat"]

        stdout: StdioCollector {
            onStreamFinished: {
                const prev = root._prevStat
                const next = {}
                const cores = []
                let total = root.cpu_load
                for (const line of text.split("\n")) {
                    if (!line.startsWith("cpu")) continue
                    const f = line.trim().split(/\s+/)
                    const v = f.slice(1).map(Number)
                    // user nice system idle iowait irq softirq steal (guest time is already in user / nice)
                    const idle = v[3] + (v[4] || 0)
                    const sum = v.slice(0, 8).reduce((a, b) => a + (b || 0), 0)
                    next[f[0]] = { idle: idle, total: sum }
                    const p = prev[f[0]]
                    const dt = p ? sum - p.total : 0
                    const load = dt > 0 ? Math.min(1, Math.max(0, 1 - (idle - p.idle) / dt)) : 0
                    if (f[0] === "cpu") total = load
                    else cores.push(load)
                }
                root._prevStat = next
                root.cpu_load = total
                root.cpu_core_loads = cores
            }
        }
    }

    Process {
        id: checkInternet
        command: ["bash", "-c", "~/.config/quickshell/scripts/checkInternet.sh"]

        stdout: SplitParser {
            onRead: data => {
                let parsedData = JSON.parse(data);
                const iconDict = {
                    "0": "󰤫",
                    "1": "󰤯",
                    "2": "󰤟",
                    "3": "󰤢",
                    "4": "󰤥",
                    "5": "󰤨"
                }

                network_type = parsedData.type;
                network_strength = parsedData.score == null ? 0 : parsedData.score; 
                
                switch(network_type) {
                    case "ethernet":
                        network_icon = "󰈀";
                        break;
                    case "wifi":
                        network_icon = iconDict[network_strength];
                        break;
                    default:
                        network_icon = "󰤮";
                        break;
                }
            }
        }
    }

    Timer {
        interval: Theme.monitor_poll_interval
        running: true
        repeat: true
        onTriggered: {
            updateGpuTempProc.running = true
            updateCpuTempProc.running = true
            if (PopupStates.monitor_open) updateCpuLoadProc.running = true
            checkInternet.running = true
        }
    }

    // don't wait for the next tick when the monitor opens
    Connections {
        target: PopupStates
        function onMonitor_openChanged() {
            if (PopupStates.monitor_open) updateCpuLoadProc.running = true
        }
    }

    function updateTemp() {
        updateGpuTempProc.running = true
        updateCpuTempProc.running = true
        checkInternet.running = true
    }
}