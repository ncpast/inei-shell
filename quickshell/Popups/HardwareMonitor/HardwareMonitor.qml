import Quickshell
import Quickshell.Hyprland
import Quickshell.Wayland
import Quickshell.Services.UPower as UP
import QtQuick
import "../../Theme"
import "../../Utils"
import "Components"

// Hardware monitor: drops down from under the top bar when the sensor button (battery / CPU / GPU) is
// clicked. Same background, transparency and corner radius as the top bar's dropdowns, same glass
// rim as the notification cards. A tab switcher on top picks the battery, CPU or GPU page; the pages
// slide sideways out of the window and its height follows the page shown.
// The window's whole layout is here; Components/ has the pieces it's built from.
// Only exists while shown (Bars/TopBar.qml loads it); everything it keeps a history of lives in
// Utils/Monitors.qml.
PanelWindow {
    id: monitor

    // tabs, left to right; one without its hardware (no battery, no NVIDIA GPU) is greyed out
    readonly property var  tabIds: ["battery", "cpu", "gpu"]
    readonly property var  tabOk: ({ battery: batteryPage.hasBattery, cpu: true, gpu: Monitors.gpu_available })
    readonly property string tab: tabOk[PopupStates.monitor_tab] ? PopupStates.monitor_tab : "cpu"
    readonly property int    tabIndex: tabIds.indexOf(tab)
    function nextTab() {
        for (let k = 1; k <= tabIds.length; k++) {
            const t = tabIds[(tabIndex + k) % tabIds.length]
            if (tabOk[t]) return t
        }
        return tab
    }

    // the bar this hangs from: clicks on it (the sensor rings) don't count as clicking away
    property var bar: null

    property bool shown: false              // set once created, so that opening animates
    Component.onCompleted: Qt.callLater(() => monitor.shown = true)
    readonly property bool open: shown && PopupStates.monitor_open
    // the window has the dropdowns' radius; the pane cards are inset by monitor_margin, so their
    // radius is the window's minus that margin and the two curves stay concentric
    readonly property int  pad: Theme.monitor_margin
    // as wide as the thread grid (never narrower than the labels need)
    readonly property int  contentWidth: Math.max(Theme.monitorPx(170), threads.fullWidth)

    WlrLayershell.layer: WlrLayer.Top
    WlrLayershell.namespace: "inei-hardwaremonitor"
    WlrLayershell.keyboardFocus: open ? WlrKeyboardFocus.OnDemand : WlrKeyboardFocus.None
    exclusionMode: ExclusionMode.Ignore
    color: "transparent"

    anchors { top: true; left: true }
    margins.top: Theme.top_panel_height
    margins.left: (Theme.leftBarHidden ? 0 : Theme.left_panel_width) + Theme.monitor_gap

    implicitWidth: card.width
    // Room for the tallest page, whichever is shown: resizing a layer surface on every frame of the
    // height animation stutters. Only the card inside animates; the mask keeps the rest click-through.
    implicitHeight: Theme.monitor_gap + pad + tabs.height + pad
        + Math.max(batteryPage.implicitHeight, cpuPage.implicitHeight, gpuPage.implicitHeight) + pad

    // kept mapped while the card slides away
    visible: open || slide.running || card.y > -card.height
    mask: Region { item: card }

    Shortcut {
        sequence: "Tab"
        enabled: monitor.open
        onActivated: PopupStates.monitor_tab = monitor.nextTab()
    }

    Shortcut {
        sequence: "Escape"
        enabled: monitor.open
        onActivated: PopupStates.monitor_open = false
    }

    HyprlandFocusGrab {
        windows: monitor.bar ? [monitor, monitor.bar] : [monitor]
        active: monitor.open
        onCleared: PopupStates.monitor_open = false
    }

    Rectangle {
        id: card
        width: body.width + monitor.pad * 2
        height: body.implicitHeight + monitor.pad * 2
        radius: Theme.monitor_radius
        color: Qt.rgba(Theme.background.r, Theme.background.g, Theme.background.b, Theme.monitor_opacity)

        // slides out from under the bar
        y: monitor.open ? Theme.monitor_gap : -height - Theme.monitor_gap
        opacity: monitor.open ? 1 : 0
        // targetValue says which way it's going; the fade takes about 2/3 of the slide
        Behavior on y {
            id: slideBehavior
            NumberAnimation {
                id: slide
                duration: slideBehavior.targetValue >= 0 ? Theme.monitor_slide_in_duration : Theme.monitor_slide_out_duration
                easing.type: Easing.OutCubic
            }
        }
        Behavior on opacity {
            id: fadeBehavior
            NumberAnimation {
                duration: (fadeBehavior.targetValue > 0 ? Theme.monitor_slide_in_duration : Theme.monitor_slide_out_duration) * 0.7
            }
        }

        // wide liquid glass rim, as on the notification cards
        WideGlassRim {
            z: 1
            radius: card.radius
            strength: Theme.wide_rim_opacity
        }

        Column {
            id: body
            x: monitor.pad
            y: monitor.pad
            width: monitor.contentWidth + 2 * Theme.monitor_pane_padding
            spacing: monitor.pad

            // ---- tab switcher ---------------------------------------------------------------
            Rectangle {
                id: tabs
                readonly property int inset: 4
                readonly property real tabWidth: (width - 2 * inset) / monitor.tabIds.length

                width: parent.width
                height: Theme.monitorPx(22) + 2 * inset
                radius: Theme.monitor_radius - Theme.monitor_margin
                color: Qt.rgba(Theme.background1.r, Theme.background1.g, Theme.background1.b, Theme.monitor_opacity / 2)

                WideGlassRim { radius: tabs.radius; reach: Theme.wide_rim_reach }

                // the selection bar slides between the tabs
                Rectangle {
                    x: tabs.inset + monitor.tabIndex * tabs.tabWidth
                    y: tabs.inset
                    width: tabs.tabWidth
                    height: Theme.monitorPx(22)
                    radius: tabs.radius - tabs.inset
                    color: Qt.rgba(Theme.text.r, Theme.text.g, Theme.text.b, 0.88)
                    Behavior on x { NumberAnimation { duration: Theme.monitor_page_duration; easing.type: Easing.OutCubic } }
                }

                Row {
                    x: tabs.inset
                    y: tabs.inset
                    Repeater {
                        // Each tab: its name and its headline reading, in that reading's colour. The model
                        // is fixed, so a tab isn't rebuilt (losing its hover or a click) when a reading changes.
                        model: monitor.tabIds
                        Item {
                            id: tabItem
                            required property string modelData
                            readonly property bool active: monitor.tab === modelData
                            readonly property bool ok: monitor.tabOk[modelData]
                            readonly property string reading: !ok ? "n/a"
                                : modelData === "battery" ? `${Math.round(batteryPage.level * 100)}%`
                                : `${modelData === "cpu" ? Monitors.cpu_temp : Monitors.gpu_temp}°`
                            readonly property color readingColor: !ok ? Theme.border
                                : modelData === "battery" ? batteryPage.levelColor
                                : Theme.tempColor(modelData === "cpu" ? Monitors.cpu_temp : Monitors.gpu_temp)
                            width: tabs.tabWidth
                            height: Theme.monitorPx(22)
                            opacity: ok ? 1 : 0.4

                            // as the system buttons: filled on hover, gone while pressed. The selected
                            // tab already has its bar, which dims while pressed instead.
                            Rectangle {
                                anchors.fill: parent
                                radius: tabs.radius - tabs.inset
                                color: tabItem.active
                                    ? Qt.rgba(Theme.background.r, Theme.background.g, Theme.background.b, tabMouse.pressed ? 0.25 : 0)
                                    : Qt.rgba(Theme.text.r, Theme.text.g, Theme.text.b, tabMouse.containsMouse && !tabMouse.pressed ? 0.14 : 0)
                                Behavior on color { ColorAnimation { duration: Theme.colorChangeAnimDuration / 2 } }
                            }

                            Row {
                                anchors.centerIn: parent
                                spacing: Theme.monitorPx(6)
                                Label {
                                    text: tabItem.modelData === "battery" ? "bat" : tabItem.modelData
                                    color: tabItem.active ? Theme.background : Theme.text
                                    Behavior on color { ColorAnimation { duration: Theme.monitor_page_duration / 2 } }
                                }
                                Label {
                                    text: tabItem.reading
                                    font.weight: Font.Normal
                                    color: tabItem.active ? Theme.background : tabItem.readingColor
                                    Behavior on color { ColorAnimation { duration: Theme.monitor_page_duration / 2 } }
                                }
                            }
                            MouseArea {
                                id: tabMouse
                                anchors.fill: parent
                                enabled: tabItem.ok
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onClicked: PopupStates.monitor_tab = tabItem.modelData
                            }
                        }
                    }
                }
            }

            // Pages: side by side, the shown one slid into view; clipped at the window's edges so the
            // other leaves the window entirely. The height follows the page shown.
            Item {
                id: pages
                width: parent.width
                height: [batteryPage, cpuPage, gpuPage][monitor.tabIndex].implicitHeight
                Behavior on height { NumberAnimation { duration: Theme.monitor_page_duration; easing.type: Easing.OutCubic } }

                Item {
                    id: viewport
                    x: -monitor.pad
                    width: card.width
                    height: parent.height
                    clip: true

                    Item {
                        id: strip
                        x: -monitor.tabIndex * viewport.width
                        height: parent.height
                        Behavior on x { NumberAnimation { duration: Theme.monitor_page_duration; easing.type: Easing.OutCubic } }

                        // ---- battery page ---------------------------------------------------
                        Column {
                            id: batteryPage
                            x: monitor.pad
                            width: pages.width
                            spacing: Theme.monitor_margin

                            // the display device (all batteries together); health from the laptop battery itself
                            readonly property var  battery: UP.UPower.displayDevice
                            readonly property bool hasBattery: battery && battery.isLaptopBattery
                            readonly property var  laptopBattery: UP.UPower.devices.values.find(d => d.isLaptopBattery) ?? null
                            readonly property real level: battery ? battery.percentage : 0
                            // red -> yellow -> green, green from 90%: the battery ring's colours (Widgets/Sensor.qml)
                            readonly property color levelColor: Theme.levelColor(1 - Math.min(level / 0.9, 1))
                            // plugged in is not the same as charging: a charge limit holds the battery below full
                            readonly property bool charging: battery && battery.state === UP.UPowerDeviceState.Charging
                            readonly property bool full: battery && battery.state === UP.UPowerDeviceState.FullyCharged

                            // "2m ago", "5h ago", "3d ago" from a time in ms
                            function ago(t) {
                                const m = Math.max(0, Math.round((Date.now() - t) / 60000))
                                return m < 60 ? `${m}m ago` : m < 24 * 60 ? `${Math.round(m / 60)}h ago` : `${Math.round(m / 1440)}d ago`
                            }

                            // "1:24" from seconds
                            function hm(sec) {
                                if (!(sec > 0)) return "--:--"
                                const m = Math.round(sec / 60)
                                return `${Math.floor(m / 60)}:${String(m % 60).padStart(2, "0")}`
                            }

                            TuiPane {
                                id: batteryPane
                                number: 1
                                title: "Battery"
                                label: !batteryPage.hasBattery ? "" : batteryPage.charging ? "charging"
                                    : batteryPage.full ? "full"
                                    : UP.UPower.onBattery ? "discharging" : "plugged in"

                                BatteryReadout {
                                    // nearly the card's width, so its corners can follow the card's
                                    x: -(batteryPane.padding - Theme.monitor_screen_inset)
                                    width: parent.width + 2 * (batteryPane.padding - Theme.monitor_screen_inset)
                                    level: batteryPage.level
                                    lit: batteryPage.levelColor
                                    plugged: !UP.UPower.onBattery
                                    history: Monitors.battery_history
                                }
                                Item { width: 1; height: Theme.monitorPx(8) }
                                // last charge, or the charge in progress
                                Label {
                                    text: batteryPage.charging ? "Charging" : batteryPage.full ? "Fully charged"
                                        : !UP.UPower.onBattery ? "Plugged in"
                                        : Monitors.battery_last_charge ? `Last charged to ${Monitors.battery_last_charge.p}%` : "On battery"
                                    color: Theme.text
                                }
                                Item { width: 1; height: 1 }
                                Label {
                                    text: batteryPage.charging ? `full in ${batteryPage.hm(batteryPage.battery.timeToFull)}`
                                        : batteryPage.full ? "plugged in"
                                        : !UP.UPower.onBattery ? "not charging"
                                        : Monitors.battery_last_charge ? batteryPage.ago(Monitors.battery_last_charge.t) : ""
                                    font.weight: Font.Normal
                                }
                            }

                            TuiPane {
                                number: 2
                                title: "Power"
                                hints: [["tab", "switch"], ["esc", "close"]]

                                InfoRow {
                                    key: UP.UPower.onBattery ? "draw" : "charge"
                                    value: batteryPage.hasBattery ? `${Math.abs(batteryPage.battery.changeRate).toFixed(1)} W` : "--"
                                }
                                InfoRow {
                                    visible: UP.UPower.onBattery
                                    key: "time left"
                                    value: batteryPage.hasBattery ? batteryPage.hm(batteryPage.battery.timeToEmpty) : "--:--"
                                }
                                InfoRow {
                                    key: "energy"
                                    value: batteryPage.hasBattery
                                        ? `${batteryPage.battery.energy.toFixed(1)} / ${batteryPage.battery.energyCapacity.toFixed(1)} Wh` : "--"
                                }
                                InfoRow {
                                    key: "health"
                                    value: batteryPage.laptopBattery && batteryPage.laptopBattery.healthSupported
                                        ? `${Math.round(batteryPage.laptopBattery.healthPercentage)}%` : "--"
                                }
                                InfoRow { key: "profile"; value: PowerProfiles.powerProfile || "--" }
                            }
                        }

                        // ---- CPU page -------------------------------------------------------
                        Column {
                            id: cpuPage
                            x: viewport.width + monitor.pad
                            width: pages.width
                            spacing: Theme.monitor_margin

                            TuiPane {
                                number: 1
                                title: "Threads"
                                label: threads.threadCount

                                // Each thread's (logical CPU's) load as a dot matrix: at most
                                // Theme.thread_dots_per_row per row, rows filled evenly (22 threads: 2 x 11).
                                Grid {
                                    id: threads
                                    readonly property int threadCount: Monitors.cpu_core_loads.length
                                    readonly property int rowCount: Math.max(1, Math.ceil(threadCount / Theme.thread_dots_per_row))
                                    // known before the dots are laid out: the monitor takes its width from this
                                    readonly property int fullWidth: columns * Theme.thread_dot_size + (columns - 1) * spacing

                                    anchors.horizontalCenter: parent.horizontalCenter
                                    columns: Math.max(1, Math.ceil(threadCount / rowCount))
                                    spacing: Theme.monitorPx(4)

                                    // Each dot glides after its readings like a damped weight, so its speed
                                    // never jumps when the next one arrives; quicker the more often they come.
                                    FrameAnimation {
                                        running: monitor.open && monitor.tab === "cpu"
                                        onTriggered: {
                                            const w = 4000 / Theme.monitor_poll_interval
                                            const dt = Math.min(frameTime, 0.2 / w)
                                            for (let i = 0; i < dots.count; i++) dots.itemAt(i)?.glide(w, dt)
                                        }
                                    }

                                    Repeater {
                                        id: dots
                                        model: threads.threadCount
                                        Rectangle {
                                            readonly property real load: Monitors.cpu_core_loads[index] || 0
                                            property real glow: 0
                                            property real speed: 0
                                            function glide(w, dt) {
                                                speed += (w * w * (load - glow) - 2 * w * speed) * dt
                                                glow += speed * dt
                                            }
                                            Component.onCompleted: glow = load
                                            readonly property real k: Theme.core_dot_floor + (1 - Theme.core_dot_floor) * glow
                                            width: Theme.thread_dot_size
                                            height: Theme.thread_dot_size
                                            radius: 2
                                            color: Qt.rgba(Theme.okay.r * k, Theme.okay.g * k, Theme.okay.b * k, 1)
                                        }
                                    }
                                }
                            }

                            ThermalPane {
                                number: 2
                                title: "CPU"
                                temp: Monitors.cpu_temp
                                tempMin: Theme.cpu_temp_min
                                tempMax: Theme.cpu_temp_max
                                load: Monitors.cpu_load
                                gauge: "sticks"
                                history: Monitors.cpu_temp_history
                            }

                            TuiPane {
                                number: 3
                                title: "Info"
                                InfoRow { key: "model"; value: Monitors.cpu_name || "unknown" }
                            }

                            ProcPane {
                                number: 4
                                usageHeader: "cpu%"
                                active: monitor.open && monitor.tab === "cpu"
                                // top's second frame (its first averages since each process started); 100% = one full thread
                                command: ["bash", "-c", "exec 3< <(exec top -b -n 2 -d 0.5 -o %CPU -w 512); awk -v self=$! '/^ *PID/ { f++; next } "
                                    + "f == 2 && n < 5 && $1 ~ /^[0-9]+$/ && $1 != self { print $1 \"\\t\" $9 \"\\t\" $12; n++ }' <&3"]
                            }
                        }

                        // ---- GPU page -------------------------------------------------------
                        Column {
                            id: gpuPage
                            x: 2 * viewport.width + monitor.pad
                            width: pages.width
                            spacing: Theme.monitor_margin

                            ThermalPane {
                                number: 1
                                title: "GPU"
                                temp: Monitors.gpu_temp
                                tempMin: Theme.gpu_temp_min
                                tempMax: Theme.gpu_temp_max
                                load: Monitors.gpu_load
                                gauge: "tach"
                            }

                            TuiPane {
                                number: 2
                                title: "Info"
                                InfoRow { key: "model"; value: Monitors.gpu_name.replace(/^NVIDIA\s+/, "") || "unknown" }
                                InfoRow { key: "driver"; value: Monitors.gpu_driver || "unknown" }
                            }

                            ProcPane {
                                number: 3
                                usageHeader: "gpu%"
                                active: monitor.open && monitor.tab === "gpu"
                                // nvidia-smi pmon's SM (shader) utilisation per process, graphics and compute alike
                                command: ["bash", "-c", "nvidia-smi pmon -c 1 -s u | awk '!/^#/ && $2 ~ /^[0-9]+$/ "
                                    + "{ sm = ($4 ~ /^[0-9]+$/) ? $4 : 0; print $2 \"\\t\" sm \"\\t\" $NF }' | sort -t \"$(printf '\\t')\" -k2 -nr | head -n 5"]
                            }
                        }
                    }
                }
            }
        }
    }
}
