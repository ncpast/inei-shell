import QtQuick
import "../../../Theme"

// A number drawn on a 5x7 dot matrix, one cell per digit, like a stadium scoreboard or an LED
// panel. Every dot of every cell is always there: lit dots in `color`, the rest faintly visible,
// the same way the thread matrix shows idle threads. The number is right-aligned in `digits` cells.
Row {
    id: dd

    property string text: ""
    property int    digits: 2
    property color  color: "white"
    property real   dot: 3 * Theme.monitor_scale             // px, one dot's side
    property real   gap: Theme.monitor_scale             // px between dots
    property real   offOpacity: 0.1    // unlit dots

    readonly property real pitch: dot + gap
    spacing: pitch                      // one empty column between cells

    // 7 rows of 5 bits each, top to bottom, most significant bit on the left
    readonly property var glyphs: ({
        "0": [14, 17, 19, 21, 25, 17, 14],
        "1": [4, 12, 4, 4, 4, 4, 14],
        "2": [14, 17, 1, 2, 4, 8, 31],
        "3": [31, 2, 4, 2, 1, 17, 14],
        "4": [2, 6, 10, 18, 31, 2, 2],
        "5": [31, 16, 30, 1, 1, 17, 14],
        "6": [6, 8, 16, 30, 17, 17, 14],
        "7": [31, 1, 2, 4, 8, 8, 8],
        "8": [14, 17, 17, 14, 17, 17, 14],
        "9": [14, 17, 17, 15, 1, 2, 12],
        "-": [0, 0, 0, 31, 0, 0, 0],
        " ": [0, 0, 0, 0, 0, 0, 0]
    })
    readonly property string padded: (" ".repeat(digits) + text).slice(-digits)

    Repeater {
        model: dd.digits
        Grid {
            id: cell
            required property int index
            readonly property var rows: dd.glyphs[dd.padded[index]] || dd.glyphs[" "]
            columns: 5
            spacing: dd.gap
            Repeater {
                model: 35
                Rectangle {
                    required property int index
                    readonly property bool on: (cell.rows[Math.floor(index / 5)] >> (4 - index % 5)) & 1
                    width: dd.dot
                    height: dd.dot
                    radius: dd.dot / 4
                    color: dd.color
                    opacity: on ? 1 : dd.offOpacity
                    Behavior on opacity { NumberAnimation { duration: 120 } }
                    Behavior on color { ColorAnimation { duration: 400 } }
                }
            }
        }
    }
}
