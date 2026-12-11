pragma Singleton
import QtQuick

QtObject {
    readonly property color background:  '#111318'   // hardest bg, bar base
    readonly property color background1: '#1e2025'   // default bg
    readonly property color background2: '#33353a'   // raised surface

    readonly property color border_light: '#44474e'  // subtle dividers
    readonly property color border:       '#8e9099'  // dividers

    readonly property color surface:      '#111318'  // panels / popovers
    readonly property color text:         '#dae2f9'  // primary text
    readonly property color accent:       '#acc7ff'  // accent
}
