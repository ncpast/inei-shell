import QtQuick
import "../../../Theme"

// A pane card: rounded, faintly lit, with a header row (superscript pane number, a space and the title in Inter SemiBold, an
// optional label at the right, btop-style) and optional key hints under the content.
// Children go into a column inside the card.
Rectangle {
    id: pane

    property int    number: 0
    property string title: ""
    property string label: ""          // right side of the header
    property var    hints: []          // key hints under the content: [["tab", "switch"], ["esc", "close"]], keys bright
    property int    padding: Theme.monitor_pane_padding
    property string fontFamily: "Hack"

    default property alias content: inner.data
    readonly property int innerWidth: width - 2 * padding

    width: parent ? parent.width : 0
    // concentric with the window, which it is inset from by monitor_margin
    radius: Theme.monitor_radius - Theme.monitor_margin
    color: Qt.rgba(Theme.background1.r, Theme.background1.g, Theme.background1.b, Theme.monitor_opacity / 2)

    WideGlassRim { radius: pane.radius }

    implicitHeight: padding + header.height + Theme.monitorPx(6) + inner.implicitHeight
        + (hint.visible ? Theme.monitorPx(4) + hint.height : 0) + padding

    Item {
        id: header
        x: pane.padding
        y: pane.padding
        width: pane.innerWidth
        height: Theme.monitorPx(13)

        Row {
            spacing: Theme.monitorPx(4)
            height: parent.height
            Text {
                text: pane.number > 0 ? pane.number : ""
                font.family: pane.fontFamily
                font.pixelSize: Theme.monitorFont(9)
                font.weight: Font.Bold
                color: Theme.okay
            }
            Text {
                text: pane.title
                font.family: "Inter"
                font.pixelSize: Theme.monitorFont(13)
                font.weight: Font.DemiBold
                color: Theme.text
                anchors.bottom: parent.bottom
            }
        }
        Text {
            anchors.right: parent.right
            anchors.bottom: parent.bottom
            text: pane.label
            font.family: pane.fontFamily
            font.pixelSize: Theme.monitorFont(12)
            color: Theme.border
        }
    }

    Column {
        id: inner
        x: pane.padding
        y: header.y + header.height + Theme.monitorPx(6)
        width: pane.innerWidth
        spacing: 0
    }

    Row {
        id: hint
        visible: pane.hints.length > 0
        anchors.right: parent.right
        anchors.rightMargin: pane.padding
        y: inner.y + inner.implicitHeight + Theme.monitorPx(4)
        height: Theme.monitorPx(11)
        spacing: Theme.monitorPx(10)
        Repeater {
            model: pane.hints
            Row {
                spacing: Theme.monitorPx(4)
                height: Theme.monitorPx(11)
                Text { text: modelData[0]; font.family: pane.fontFamily; font.pixelSize: Theme.monitorFont(10); font.weight: Font.Bold; color: Theme.text; anchors.verticalCenter: parent.verticalCenter }
                Text { text: modelData[1]; font.family: pane.fontFamily; font.pixelSize: Theme.monitorFont(10); color: Theme.border; anchors.verticalCenter: parent.verticalCenter }
            }
        }
    }
}
