pragma Singleton
import QtQuick

QtObject {
    readonly property color background:  '#1a120d'   // hardest bg, bar base
    readonly property color background1: '#271e19'   // default bg
    readonly property color background2: '#3d332d'   // raised surface

    readonly property color border_light: '#52443c'  // subtle dividers
    readonly property color border:       '#9f8d84'  // dividers

    readonly property color surface:      '#1a120d'  // panels / popovers
    readonly property color text:         '#ffdbc9'  // primary text
    readonly property color accent:       '#ffb68c'  // accent
}
