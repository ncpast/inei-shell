import QtQuick
import "../../../Theme"

// one line of an info card: dim key, bright value (elided when long)
Item {
    property alias key: keyLabel.text
    property alias value: valueLabel.text
    width: parent.width
    height: Theme.monitorPx(16)
    Label { id: keyLabel; width: Theme.monitorPx(48); anchors.verticalCenter: parent.verticalCenter; font.weight: Font.Normal }
    Label {
        id: valueLabel
        anchors.left: keyLabel.right
        anchors.right: parent.right
        anchors.verticalCenter: parent.verticalCenter
        horizontalAlignment: Text.AlignRight
        elide: Text.ElideRight
        color: Theme.text
    }
}
