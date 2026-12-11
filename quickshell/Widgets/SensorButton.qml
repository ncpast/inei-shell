import QtQuick
import "../Theme"
import "../Utils"

Rectangle {
    id: button

    property int ringSize: 23
    readonly property bool highlighted: (mouseArea.containsMouse || PopupStates.monitor_open) && !mouseArea.pressed

    implicitWidth: rings.width + 10
    implicitHeight: 24
    radius: 4
    color: Qt.rgba(Theme.accent.r, Theme.accent.g, Theme.accent.b, highlighted ? 1 : 0)

    Behavior on color {
        ColorAnimation { duration: Theme.colorChangeAnimDuration / 2 }
    }

    Row {
        id: rings
        anchors.centerIn: parent
        height: button.ringSize
        spacing: 7

        Sensor {
            name: "battery"
            icon: ""
            highlighted: button.highlighted
        }

        Sensor {
            name: "cpu"
            iconSizeOffset: 5
            highlighted: button.highlighted
        }

        Sensor {
            name: "gpu"
            highlighted: button.highlighted
        }
    }

    MouseArea {
        id: mouseArea
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: PopupStates.toggleMonitor()
    }
}
