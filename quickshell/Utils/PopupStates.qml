pragma Singleton
import Quickshell
import Quickshell.Io
import QtQuick

// Quickshell's Singleton (not a plain Item), so the IpcHandler below gets registered
Singleton {
    // hardware monitor (Popups/HardwareMonitor/HardwareMonitor.qml), toggled by the sensor button in the top bar
    property bool monitor_open: false
    property string monitor_tab: "battery"   // "battery", "cpu" or "gpu": the one last looked at

    function toggleMonitor() {
        monitor_open = !monitor_open
    }

    // Here rather than in the monitor, which only exists while it's open.
    //   qs ipc call monitor open cpu    open it on a tab ("battery", "cpu", "gpu"; "" keeps the last one)
    //   qs ipc call monitor openLast    open it on the last tab
    //   qs ipc call monitor tab gpu     switch tabs (opens it too)
    //   qs ipc call monitor close / toggle
    //   qs ipc call monitor current     the tab last picked (one without its hardware shows as cpu)
    IpcHandler {
        target: "monitor"
        function open(tab: string): void {
            if (["battery", "cpu", "gpu"].includes(tab)) monitor_tab = tab
            monitor_open = true
        }
        function openLast(): void { open("") }
        function tab(tab: string): void { open(tab) }
        function close(): void { monitor_open = false }
        function toggle(): void { toggleMonitor() }
        function current(): string { return monitor_tab }
    }
}
