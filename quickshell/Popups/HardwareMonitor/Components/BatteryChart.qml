import QtQuick
import "../../../Theme"

// The last Theme.battery_history_hours of uptime, read left to right along the clock: a bar per
// Theme.battery_bar_minutes, as tall as the charge then (the last of the daemon's readings in it, one
// every Theme.battery_log_minutes), green while on battery, orange while plugged in (in any of them), with an orange line and a bolt under the
// charging stretches. Readings only exist while the machine is up, so time it was off stays an empty
// stretch of the axis. 100% / 0% lines with labels on the right, the hours along the bottom.
Item {
    id: chart

    property var  history: []                 // [{ t: ms, p: 0..100, c: plugged in }], oldest first
    property int  hours: Theme.battery_history_hours
    property int  binMinutes: Theme.battery_bar_minutes
    readonly property int bins: Math.max(1, Math.round(hours * 60 / binMinutes))
    // an hour mark every this many hours: about four along the chart (3 h over 12 h, 6 h over 24 h)
    readonly property int markHours: Math.max(1, Math.round(hours / 4))
    property color onBattery: Theme.okay
    property color charging: Theme.charging_color
    property string fontFamily: "Hack"

    implicitHeight: Theme.monitorPx(84)

    Timer {                                   // the bins move on every binMinutes
        interval: 60 * 1000
        running: chart.visible
        repeat: true
        onTriggered: paper.requestPaint()
    }
    onHistoryChanged: paper.requestPaint()

    Canvas {
        id: paper
        anchors.fill: parent
        renderStrategy: Canvas.Cooperative
        onWidthChanged: requestPaint()

        function css(c, a) { return `rgba(${Math.round(c.r * 255)}, ${Math.round(c.g * 255)}, ${Math.round(c.b * 255)}, ${a})` }

        onPaint: {
            const g = getContext("2d")
            g.reset()
            const s = Theme.monitor_scale          // drawn in design units, then scaled
            g.scale(s, s)
            const W = width / s - 1, H = height / s
            const left = 0, top = 6, bottom = H - 26, plotW = W - 30, plotH = bottom - top
            const binMs = chart.binMinutes * 60 * 1000
            // bins end at the next bin boundary, so they line up with the clock
            const end = Math.ceil(Date.now() / binMs) * binMs
            const start = end - chart.bins * binMs
            const bw = plotW / chart.bins

            g.font = `${Theme.monitorFont(10)}px "${chart.fontFamily}"`
            const label = (text, x, y) => { g.save(); g.scale(1 / s, 1 / s); g.fillText(text, x * s, y * s); g.restore() }
            g.textBaseline = "middle"

            // the hour marks (every markHours) falling inside the chart
            const marks = []
            for (let k = 0; k <= chart.bins; k++) {
                const d = new Date(start + k * binMs)
                if (d.getMinutes() === 0 && d.getHours() % chart.markHours === 0) marks.push({ x: left + k * bw, hour: d.getHours() })
            }

            // Dotted 100% / 0% lines and hour lines, on one grid: the pitch divides the hours between
            // marks (and the height), so the dots meet where lines cross. (Dashed strokes can't: each
            // starts its own pattern.)
            const apart = bw * chart.markHours * 3600 * 1000 / binMs
            const dx = apart / Math.round(apart / 4)
            const rows = Math.round(plotH / 4), dy = plotH / rows
            const dot = (x, y) => { g.moveTo(x + 0.7, y); g.arc(x, y, 0.7, 0, 2 * Math.PI) }
            g.fillStyle = css(Theme.border, 0.4)
            g.beginPath()
            for (let x = marks[0].x % dx; x <= left + plotW + 0.01; x += dx) { dot(x, top); dot(x, bottom) }
            for (const m of marks)
                for (let j = 1; j <= rows + 1; j++)           // one dot past the 0% line, towards the label
                    if (j !== rows) dot(m.x, top + j * dy)
            g.fill()

            // labels
            g.fillStyle = css(Theme.border, 0.9)
            g.textAlign = "right"
            label("100%", W, top)
            label("0%", W, bottom)
            g.textAlign = "center"
            g.textBaseline = "top"
            for (const m of marks)
                if (m.x > left + 14 && m.x < left + plotW - 14)
                    label(`${String(m.hour).padStart(2, "0")}:00`, m.x, bottom + 14)

            // bars: each bin's last reading; plugged in if any reading in it was
            const bars = []
            for (const s of chart.history) {
                const i = Math.floor((s.t - start) / binMs)
                if (i < 0 || i >= chart.bins) continue
                bars[i] = { p: s.p, c: (bars[i] && bars[i].c) || s.c }
            }
            // A gap between bars only while they're wide enough to keep one; thinner, they touch (each
            // overlapping the next by half a unit, so no faint seams show between them).
            const gap = bw >= 3 ? 1 : 0
            for (let i = 0; i < chart.bins; i++) {
                const b = bars[i]
                if (!b) continue
                const h = Math.max(1, plotH * b.p / 100)
                g.fillStyle = css(b.c ? chart.charging : chart.onBattery, 1)
                g.fillRect(left + i * bw + gap / 2, bottom - h, gap ? Math.max(1, bw - gap) : bw + 0.5, h)
            }

            // charging stretches: a rounded orange line under the bars; the longest gets a bolt, set in a
            // gap in its line
            const runs = []
            for (let i = 0; i < chart.bins; i++) {
                if (!(bars[i] && bars[i].c)) continue
                let j = i
                while (j + 1 < chart.bins && bars[j + 1] && bars[j + 1].c) j++
                runs.push({ x0: left + i * bw + 1.5, x1: left + (j + 1) * bw - 1.5 })
                i = j
            }
            // the bolt goes on the longest run with room for it beside its gap in the line
            let best = null
            for (const r of runs) if (r.x1 - r.x0 >= 30 && (!best || r.x1 - r.x0 > best.x1 - best.x0)) best = r
            const y = bottom + 6
            g.strokeStyle = css(chart.charging, 1)
            g.fillStyle = css(chart.charging, 1)
            g.lineWidth = 3
            g.lineCap = "round"
            for (const r of runs) {
                const segs = r === best ? [[r.x0, (r.x0 + r.x1) / 2 - 7], [(r.x0 + r.x1) / 2 + 7, r.x1]] : [[r.x0, r.x1]]
                for (const sg of segs) {
                    g.beginPath(); g.moveTo(sg[0], y); g.lineTo(Math.max(sg[0], sg[1]), y); g.stroke()
                }
            }
            if (best) {
                const x = (best.x0 + best.x1) / 2
                g.beginPath()
                g.moveTo(x + 1.5, y - 5); g.lineTo(x - 3, y + 1); g.lineTo(x, y + 1)
                g.lineTo(x - 1.5, y + 5); g.lineTo(x + 3, y - 1); g.lineTo(x, y - 1)
                g.closePath()
                g.fill()
            }
        }
    }
}
