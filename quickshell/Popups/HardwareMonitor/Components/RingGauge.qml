import QtQuick
import QtQuick.Shapes
import "../../../Theme"

// A ring of short radial ticks, lit clockwise from 12 o'clock up to `value` (0..1), the rest faintly
// visible, like the dot-matrix digits next to it. With `bolt` set, a lightning bolt sits in the
// middle (plugged in). Each tick is an anti-aliased pill (a Shape's round caps come out blocky at
// this width). The bolt is a Shape on the geometry renderer, which respects the clip of the hardware
// monitor's sliding pages (CurveRenderer does not).
Item {
    id: ring

    property real  value: 0
    property color color: Theme.okay
    property int   ticks: 30
    property real  tickLength: 5 * Theme.monitor_scale
    property real  tickWidth: 2 * Theme.monitor_scale
    property real  offOpacity: 0.15
    property bool  bolt: false

    property real shown: value
    Behavior on shown { NumberAnimation { duration: 600; easing.type: Easing.OutCubic } }

    readonly property int lit: Math.round(Math.max(0, Math.min(1, shown)) * ticks)

    implicitWidth: Theme.monitorPx(44)
    implicitHeight: Theme.monitorPx(44)

    Repeater {
        model: ring.ticks
        Rectangle {
            required property int index
            x: (ring.width - width) / 2
            width: ring.tickWidth
            height: ring.tickLength + ring.tickWidth    // the rounded ends included
            radius: width / 2
            antialiasing: true
            color: ring.color
            opacity: index < ring.lit ? 1 : ring.offOpacity
            transform: Rotation {                       // around the ring's centre
                origin.x: ring.tickWidth / 2
                origin.y: ring.height / 2
                angle: (index + 0.5) * 360 / ring.ticks
            }
        }
    }

    Shape {
        anchors.fill: parent
        preferredRendererType: Shape.GeometryRenderer
        layer.enabled: true                             // anti-aliasing, which the renderer lacks
        layer.samples: 4
        layer.smooth: true
        layer.textureSize: Qt.size(width * 3, height * 3)

        ShapePath {
            id: boltPath
            readonly property real cx: ring.width / 2
            readonly property real cy: ring.height / 2
            readonly property real s: Theme.monitor_scale
            strokeColor: "transparent"
            fillColor: ring.bolt ? ring.color : "transparent"
            PathSvg {
                path: `M ${boltPath.cx + 2 * boltPath.s} ${boltPath.cy - 8 * boltPath.s} L ${boltPath.cx - 5 * boltPath.s} ${boltPath.cy + 1 * boltPath.s} L ${boltPath.cx - 0.5 * boltPath.s} ${boltPath.cy + 1 * boltPath.s} `
                    + `L ${boltPath.cx - 2 * boltPath.s} ${boltPath.cy + 8 * boltPath.s} L ${boltPath.cx + 5 * boltPath.s} ${boltPath.cy - 1 * boltPath.s} L ${boltPath.cx + 0.5 * boltPath.s} ${boltPath.cy - 1 * boltPath.s} Z`
            }
        }
    }
}
