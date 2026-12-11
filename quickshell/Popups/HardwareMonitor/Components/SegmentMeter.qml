import QtQuick
import "../../../Theme"

// A bar split into rounded segments, in monochrome: `value` (0..1) lights that share of them in the
// text colour, turning yellow -> red only once the value needs attention (Theme.alertColor). The
// first Theme.meter_dark_segments are darker, ramping up to full; unlit segments stay faint.
Item {
    id: meter

    property real value: 0
    property int  segments: Theme.meter_segments
    property real gap: Theme.monitorPx(2)
    implicitHeight: Theme.monitorPx(10)

    property real shown: value
    Behavior on shown { NumberAnimation { duration: 400; easing.type: Easing.OutCubic } }

    readonly property color level: Theme.alertColor(shown)
    readonly property int   lit: Math.round(Math.max(0, Math.min(1, shown)) * segments)
    readonly property real  segWidth: (width - gap * (segments - 1)) / segments

    Row {
        spacing: meter.gap
        Repeater {
            model: meter.segments
            Rectangle {
                required property int index
                width: meter.segWidth
                height: meter.height
                radius: 2
                readonly property real ramp: index >= Theme.meter_dark_segments ? 1
                    : Theme.meter_dark_floor + (1 - Theme.meter_dark_floor) * index / Theme.meter_dark_segments
                // no Behavior: `level` changes every frame while `shown` moves, which would keep
                // restarting a colour animation before it got anywhere
                color: index < meter.lit
                    ? Qt.rgba(meter.level.r * ramp, meter.level.g * ramp, meter.level.b * ramp, 1)
                    : Qt.rgba(meter.level.r, meter.level.g, meter.level.b, 0.1)
            }
        }
    }
}
