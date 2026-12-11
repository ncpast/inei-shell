pragma Singleton
import QtQuick

Item {
    // hardware monitor (Popups/HardwareMonitor/HardwareMonitor.qml), toggled by the sensor button in the top bar
    property bool monitor_open: false
    property string monitor_tab: "battery"   // "battery", "cpu" or "gpu": the one last looked at

    function toggleMonitor() {
        monitor_open = !monitor_open
    }
}
