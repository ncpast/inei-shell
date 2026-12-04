pragma Singleton
import QtQuick

QtObject {
    readonly property color background:  '#111318'   // hardest bg, bar base
    readonly property color background1: '#1e1f25'   // default bg
    readonly property color background2: '#33353a'   // raised surface

    readonly property color border_light: '#44474f'  // subtle dividers
    readonly property color border:       '#8e9099'  // dividers

    readonly property color surface:      '#111318'  // panels / popovers
    readonly property color text:         '#dbe2f9'  // primary text
    readonly property color accent:       '#adc6ff'  // accent
}
