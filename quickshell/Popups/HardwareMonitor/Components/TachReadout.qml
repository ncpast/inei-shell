import QtQuick
import "../../../Theme"

// Digital speedometer: dot-matrix digits (DotDigits) in the top-left corner over a row of bars that
// rise exponentially from left to right. Bars light up to `level` (0..1) in the digits' colour, fading
// in from dim on the left like the load meter's first segments. Unlit bars stay faintly visible, as
// do the digits' unlit dots.
Rectangle {
    id: tach

    property string value: ""
    property int    digits: 2
    property string unit: "°C"
    property real   level: 0           // 0..1, how many bars are lit
    property string minLabel: ""
    property string maxLabel: ""
    property int    bars: 16
    property real   barGap: Theme.monitorPx(3)
    property real   minBar: Theme.monitorPx(4)          // px, the first bar's height
    property real   growth: 4          // exponential rise: height ~ e^(growth * position); 0 would be a straight line

    property color lit: Theme.text   // digits, unit and lit bars
    property real shown: level
    Behavior on shown { NumberAnimation { duration: 500; easing.type: Easing.OutCubic } }
    readonly property int litBars: Math.round(Math.max(0, Math.min(1, shown)) * bars)

    implicitHeight: Theme.monitorPx(92)
    // concentric with the pane card it sits in, Theme.monitor_screen_inset from its edge
    radius: Theme.monitor_radius - Theme.monitor_margin - Theme.monitor_screen_inset
    color: Qt.rgba(0, 0, 0, 0.45)
    clip: true

    // digits, top left
    Row {
        x: Theme.monitorPx(8)
        y: Theme.monitorPx(8)
        spacing: Theme.monitorPx(4)
        z: 1
        DotDigits {
            text: String(tach.value)
            digits: tach.digits
            color: tach.lit
        }
        Text {
            text: tach.unit
            font.family: "Hack"
            font.pixelSize: Theme.monitorFont(13)
            font.weight: Font.Bold
            color: tach.lit
        }
    }

    // bars, rising to the right, bottoms aligned
    Item {
        id: barArea
        x: Theme.monitorPx(8)
        width: tach.width - 2 * Theme.monitorPx(8)
        y: Theme.monitorPx(8)
        height: tach.height - 2 * Theme.monitorPx(8) - Theme.monitorPx(12)          // room for the range labels underneath
        readonly property real barWidth: (width - tach.barGap * (tach.bars - 1)) / tach.bars

        Repeater {
            model: tach.bars
            Rectangle {
                required property int index
                readonly property real pos: index / Math.max(1, tach.bars - 1)
                readonly property real ramp: Theme.meter_dark_floor + (1 - Theme.meter_dark_floor) * pos
                readonly property color own: Qt.rgba(tach.lit.r * ramp, tach.lit.g * ramp, tach.lit.b * ramp, 1)
                x: index * (barArea.barWidth + tach.barGap)
                width: barArea.barWidth
                height: tach.minBar + (barArea.height - tach.minBar)
                    * (tach.growth > 0 ? (Math.exp(tach.growth * pos) - 1) / (Math.exp(tach.growth) - 1) : pos)
                anchors.bottom: parent.bottom
                radius: 1
                color: index < tach.litBars ? own : Qt.rgba(Theme.text.r, Theme.text.g, Theme.text.b, 0.1)
                Behavior on color { ColorAnimation { duration: 150 } }
            }
        }
    }

    component Small: Text {
        font.family: "Hack"
        font.pixelSize: Theme.monitorFont(10)
        color: Theme.border
        opacity: 0.75
        y: tach.height - Theme.monitorPx(8) - Theme.monitorPx(9)
    }
    Small { x: Theme.monitorPx(8); text: tach.minLabel }
    Small { anchors.right: parent.right; anchors.rightMargin: Theme.monitorPx(8); text: tach.maxLabel }
}
