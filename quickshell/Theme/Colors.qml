pragma Singleton
import QtQuick

QtObject {
    readonly property color background:  '#1a110e'   // hardest bg, bar base
    readonly property color background1: '#271d1a'   // default bg
    readonly property color background2: '#3d322f'   // raised surface

    readonly property color border_light: '#53433e'  // subtle dividers
    readonly property color border:       '#a08d86'  // dividers

    readonly property color surface:      '#1a110e'  // panels / popovers
    readonly property color text:         '#ffdbcf'  // primary text
    readonly property color accent:       '#ffb59b'  // accent
}
