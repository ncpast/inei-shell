import QtQuick
import "../../../Theme"

// The battery screen: a tick ring and the charge in dot-matrix digits on top, the uptime chart
// (BatteryChart) under them. Same screen as StickReadout and TachReadout.
Rectangle {
    id: scr

    property real   level: 0           // 0..1
    property color  lit: Theme.okay
    property bool   plugged: false
    property var    history: []        // Monitors.battery_history
    property color  charging: Theme.charging_color

    implicitHeight: top.height + Theme.monitorPx(8) + Theme.monitorPx(6) + chart.height + Theme.monitorPx(8)
    // concentric with the pane card it sits in, Theme.monitor_screen_inset from its edge
    radius: Theme.monitor_radius - Theme.monitor_margin - Theme.monitor_screen_inset
    color: Qt.rgba(0, 0, 0, 0.45)
    clip: true

    Row {
        id: top
        x: Theme.monitorPx(8)
        y: Theme.monitorPx(8)
        spacing: Theme.monitorPx(10)
        RingGauge {
            anchors.verticalCenter: parent.verticalCenter
            width: Theme.monitorPx(44)
            height: Theme.monitorPx(44)
            value: scr.level
            color: scr.lit
            bolt: scr.plugged
        }
        Row {
            anchors.verticalCenter: parent.verticalCenter
            spacing: Theme.monitorPx(4)
            DotDigits {
                text: String(Math.round(scr.level * 100))
                digits: 3                   // always room for 100, right-aligned, so the % sign never moves
                color: scr.lit
            }
            Text {
                text: "%"
                font.family: "Hack"
                font.pixelSize: Theme.monitorFont(13)
                font.weight: Font.Bold
                color: scr.lit
            }
        }
    }
    Text {
        anchors.right: parent.right
        anchors.rightMargin: Theme.monitorPx(8)
        y: Theme.monitorPx(8)
        text: `last ${Theme.battery_history_hours} h`
        font.family: "Hack"
        font.pixelSize: Theme.monitorFont(10)
        color: Theme.border
        opacity: 0.75
    }

    BatteryChart {
        id: chart
        x: Theme.monitorPx(8)
        width: scr.width - 2 * Theme.monitorPx(8)
        anchors.bottom: parent.bottom
        anchors.bottomMargin: Theme.monitorPx(8)
        history: scr.history
        charging: scr.charging
    }
}
