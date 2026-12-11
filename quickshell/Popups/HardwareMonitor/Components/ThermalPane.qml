import QtQuick
import "../../../Theme"

// temperature readout + meter with its range, then the load meter
TuiPane {
    id: tp
    property int  temp: 0
    property int  tempMin: 0
    property int  tempMax: 100
    property real load: 0
    property var  history: []          // for the chart recorder
    property string gauge: "sticks"    // the temperature's screen: "sticks" (StickReadout) or "tach" (TachReadout)
    readonly property real tempLevel: (temp - tempMin) / Math.max(1, tempMax - tempMin)

    // the temperature screen: "sticks" draws a stick per second of the last minute, "tach" a row
    // of exponentially rising bars
    StickReadout {
        // nearly the card's width, so its corners can follow the card's
        x: -(tp.padding - Theme.monitor_screen_inset)
        visible: tp.gauge === "sticks"
        width: parent.width + 2 * (tp.padding - Theme.monitor_screen_inset)
        value: tp.temp
        history: tp.history
        min: tp.tempMin
        max: tp.tempMax
    }
    TachReadout {
        x: -(tp.padding - Theme.monitor_screen_inset)
        visible: tp.gauge === "tach"
        width: parent.width + 2 * (tp.padding - Theme.monitor_screen_inset)
        value: Math.min(99, tp.temp)
        level: tp.tempLevel
        lit: Theme.tempColor(tp.temp)
        minLabel: `${tp.tempMin}°`
        maxLabel: `${tp.tempMax}°`
    }
    Item { width: 1; height: Theme.monitorPx(8) }
    Item {
        width: parent.width
        height: Theme.monitorPx(16)
        Label { text: "load"; font.weight: Font.Normal }
        Label {
            anchors.right: parent.right
            text: `${Math.round(tp.load * 100)}%`
            color: Theme.alertColor(tp.load)
        }
    }
    SegmentMeter {
        width: parent.width
        value: tp.load
    }
}
