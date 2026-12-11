import Quickshell
import QtQuick
import Quickshell.Hyprland
import Qt5Compat.GraphicalEffects
import Quickshell.Io
import QtQuick.Layouts
import Quickshell.Wayland
import "../Theme" 
import "../Widgets"
import "../Utils"
import "../Widgets/MenuBar"
import "../Popups/HardwareMonitor"

PanelWindow {
    id: topBar
    color: "transparent"
    WlrLayershell.layer: WlrLayer.Top;

    anchors {
        top: true
        left: true
        right: true
    }

    implicitHeight: 33

    // The hardware monitor only exists while it's open, plus long enough to slide away
    property bool monitorLoaded: false
    LazyLoader {
        active: topBar.monitorLoaded
        HardwareMonitor { bar: topBar }
    }
    Timer {
        id: monitorUnload
        interval: Theme.monitor_slide_out_duration + 30
        onTriggered: topBar.monitorLoaded = false
    }
    Connections {
        target: PopupStates
        function onMonitor_openChanged() {
            if (PopupStates.monitor_open) {
                monitorUnload.stop()
                topBar.monitorLoaded = true
            } else monitorUnload.restart()
        }
    }

    ActiveWindow {
        anchors.centerIn: parent
        //anchors.verticalCenterOffset: -Theme.active_window_name_offset - 3
    }

    Row {
        x: ( Theme.leftBarHidden ? 0 : Theme.left_panel_width) + Theme.concave_radius - 5
        id: sensors
        anchors.verticalCenter: parent.verticalCenter
        height: parent.height - 10
        spacing: 5      // as between the system buttons

        Behavior on x {
            SpringAnimation {
                spring: Theme.springStiffness
                damping: Theme.springDamping
                mass: Theme.springMass
                epsilon: Theme.springEpsilon
            }
        }

        SensorButton {
            anchors.verticalCenter: parent.verticalCenter
            ringSize: sensors.height
        }

        SystemButtons {}
    }

    Row {
        anchors.right: parent.right
        padding: Theme.concave_radius
        height: parent.height
        spacing: 20

        // Power Profile

        Text {
            anchors.verticalCenter: parent.verticalCenter
            font.family: 'JetBrainsMono Nerd Font'
            font.pixelSize: 16
            text: PowerProfiles.icon;
            color: Theme.accent

            MouseArea {
                id: mouseArea
                anchors.fill: parent
                hoverEnabled: true
                onClicked: PowerProfiles.switchProfile();
                cursorShape: Qt.PointingHandCursor
            }
        }

        // Wifi

        Text {
            anchors.verticalCenter: parent.verticalCenter
            font.family: 'JetBrainsMono Nerd Font'
            font.pixelSize: 16
            text: Monitors.network_icon
            color: Theme.accent
        }

        // Sound

        Text {
            anchors.verticalCenter: parent.verticalCenter
            font.family: 'JetBrainsMono Nerd Font'
            font.pixelSize: 14
            text: Audio.icon
            color: Theme.accent
        }  

        // Language layout
        
        Text {
            id: languageLayout
            text: "??"
            color: Theme.accent
            font.family: "Hack"
            font.weight: Font.Bold
            font.pixelSize: 12
            anchors.verticalCenter: parent.verticalCenter

            Process {
                command: ["bash", "-c", "hyprctl devices -j | jq -r '[.keyboards[] | select(.main == true)] | .[0].active_keymap'"]
                running: true
                stdout: SplitParser {
                    onRead: data => languageLayout.text = data.trim().substring(0, 2).toUpperCase()
                }
            }

            Connections {
                target: Hyprland
                function onRawEvent(event) {
                    if (event.name === "activelayout")
                        languageLayout.text = event.data.split(",")[1].substring(0, 2).toUpperCase()
                }
            }
        }


        // Date

        Text {
            id: dateText
            anchors.verticalCenter: parent.verticalCenter
            
            // Uses Qt's built-in formatting tool. Examples: 
            // "dd-MM-yyyy" -> 08-07-2026
            // "dd MMM yyyy" -> 08 Jul 2026
            text: Qt.formatDateTime(new Date(), "ddd d MMM h:mm")
            
            color: Theme.accent
            font.weight: Font.DemiBold
            font.pixelSize: 13
            font.family: "Inter"

            Timer {
                interval: 10000 
                running: true
                repeat: true
                onTriggered: dateText.text = Qt.formatDateTime(new Date(), "ddd d MMM h:mm")
            }
        }

        //InfoSlider {}

        // Right margin

        Component.onCompleted: {
            Monitors.updateTemp()
        }
    }
}