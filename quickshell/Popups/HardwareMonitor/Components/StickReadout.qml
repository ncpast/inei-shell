import QtQuick
import "../../../Theme"

// The last `samples` readings of a temperature as a row of thin rounded sticks, one a reading: each
// spans from the previous reading to this one (at least a short dash), so a steady temperature reads
// as a dotted line and a jump as a long stroke. Dot-matrix digits on top. Sticks are text-coloured
// and only take colour where they run hot (Theme.tempColor). `history` is kept by its owner
// (Monitors), so it survives this being unloaded. Same screen as TachReadout.
Rectangle {
    id: scr

    property real   value: 0
    property int    digits: 2
    property string unit: "°C"
    property real   min: 0
    property real   max: 100
    property var    history: []
    property int    samples: Theme.cpu_history_samples

    readonly property color lit: Theme.tempColor(value)

    implicitHeight: Theme.monitorPx(104)
    radius: Theme.monitor_radius - Theme.monitor_margin - Theme.monitor_screen_inset
    color: Qt.rgba(0, 0, 0, 0.45)
    clip: true

    Row {
        x: Theme.monitorPx(8)
        y: Theme.monitorPx(8)
        spacing: Theme.monitorPx(4)
        DotDigits {
            text: String(Math.round(Math.min(99, scr.value)))
            digits: scr.digits
            color: scr.lit
        }
        Text {
            text: scr.unit
            font.family: "Hack"
            font.pixelSize: Theme.monitorFont(13)
            font.weight: Font.Bold
            color: scr.lit
        }
    }

    component Small: Text {
        font.family: "Hack"
        font.pixelSize: Theme.monitorFont(10)
        color: Theme.border
        opacity: 0.75
    }
    Small { anchors.right: parent.right; anchors.rightMargin: Theme.monitorPx(8); y: Theme.monitorPx(8); text: `last ${Theme.cpu_history_seconds} s` }
    Small { anchors.right: parent.right; anchors.rightMargin: Theme.monitorPx(8); y: plot.y - Theme.monitorPx(5); text: `${Math.round(scr.max)}°` }
    Small { anchors.right: parent.right; anchors.rightMargin: Theme.monitorPx(8); y: plot.y + plot.height - Theme.monitorPx(7); text: `${Math.round(scr.min)}°` }

    Canvas {
        id: plot
        x: Theme.monitorPx(8)
        width: scr.width - Theme.monitorPx(8) - Theme.monitorPx(30)
        height: Theme.monitorPx(48)
        anchors.bottom: parent.bottom
        anchors.bottomMargin: Theme.monitorPx(8)
        renderStrategy: Canvas.Cooperative

        onWidthChanged: requestPaint()
        Connections { target: scr; function onHistoryChanged() { plot.requestPaint() } }

        function css(c, a) { return `rgba(${Math.round(c.r * 255)}, ${Math.round(c.g * 255)}, ${Math.round(c.b * 255)}, ${a})` }

        onPaint: {
            const g = getContext("2d")
            g.reset()
            const s = Theme.monitor_scale          // drawn in design units, then scaled
            g.scale(s, s)
            const W = width / s, H = height / s

            // dotted max / min lines
            g.strokeStyle = css(Theme.border, 0.3)
            g.lineWidth = 1
            g.setLineDash([1, 3])
            g.beginPath()
            g.moveTo(0, 0.5); g.lineTo(W, 0.5)
            g.moveTo(0, H - 0.5); g.lineTo(W, H - 0.5)
            g.stroke()
            g.setLineDash([])

            const h = scr.history
            const n = scr.samples
            const step = W / n
            const y = t => H - 2 - Math.max(0, Math.min(1, (t - scr.min) / Math.max(1, scr.max - scr.min))) * (H - 4)
            g.lineWidth = Math.max(1.5, Math.min(2, step - 1.5))
            g.lineCap = "round"
            for (let i = 0; i < h.length; i++) {
                const x = (n - h.length + i + 0.5) * step
                const y1 = y(h[i]), y0 = i > 0 ? y(h[i - 1]) : y1
                const lo = Math.max(y0, y1), hi = Math.min(y0, y1)
                const mid = (lo + hi) / 2, half = Math.max(1.5, (lo - hi) / 2)
                g.beginPath()
                g.moveTo(x, mid - half)
                g.lineTo(x, mid + half)
                g.strokeStyle = css(Theme.tempColor(h[i]), i === h.length - 1 ? 1 : 0.85)
                g.stroke()
            }
        }
    }
}
