import QtQuick
import "../../../Theme"

// columns: rank, program, cpu%, kill
Item {
    width: parent.width
    height: Theme.monitorPx(17)
    property alias rankText: rankLabel.text
    property alias nameText: nameLabel.text
    property alias usageText: usageLabel.text
    property color usageColor: Theme.text
    property bool  header: false
    property bool  selected: false
    property bool  killable: true
    property bool  empty: false       // a placeholder row
    signal kill()

    // the hovered row turns into btop's inverted selection bar
    Rectangle {
        anchors.fill: parent
        radius: 2
        color: Qt.rgba(Theme.text.r, Theme.text.g, Theme.text.b, 0.88)
        visible: parent.selected
    }
    Label {
        id: rankLabel
        x: Theme.monitorPx(2); width: Theme.monitorPx(12)
        anchors.verticalCenter: parent.verticalCenter
        font.weight: parent.header ? Font.Bold : Font.Normal
        color: parent.selected ? "#444444" : Theme.border
    }
    Label {
        id: nameLabel
        anchors.left: parent.left
        anchors.leftMargin: Theme.monitorPx(18)
        anchors.right: usageLabel.left
        anchors.rightMargin: Theme.monitorPx(4)
        anchors.verticalCenter: parent.verticalCenter
        elide: Text.ElideRight
        font.weight: parent.header ? Font.Bold : Font.Normal
        color: parent.header || parent.empty ? Theme.border : parent.selected ? Theme.background : Theme.text
    }
    Label {
        id: usageLabel
        anchors.right: parent.right
        anchors.rightMargin: Theme.monitorPx(22)
        anchors.verticalCenter: parent.verticalCenter
        font.weight: parent.header || parent.selected ? Font.Bold : Font.Normal
        color: parent.header ? Theme.border : parent.selected ? Theme.background : parent.usageColor
    }
    Rectangle {
        visible: !parent.header && parent.killable
        anchors.right: parent.right
        anchors.rightMargin: Theme.monitorPx(2)
        anchors.verticalCenter: parent.verticalCenter
        width: Theme.monitorPx(16)
        height: Theme.monitorPx(15)
        radius: 2
        color: killArea.containsMouse ? "#cc0000" : "transparent"
        Label {
            anchors.centerIn: parent
            text: "×"
            font.pixelSize: Theme.monitorFont(14)
            font.weight: Font.Normal
            color: killArea.containsMouse ? "#ffffff" : parent.parent.selected ? "#cc0000" : Theme.border
        }
        MouseArea {
            id: killArea
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: parent.parent.kill()
        }
    }
}
