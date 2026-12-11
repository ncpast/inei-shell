import QtQuick
import "../../../Theme"

// The wide liquid glass rim (Widgets/shaders/wide_glass_rim.frag), lit from the top-left and bottom-right
// corners, around a rounded rectangle: fills its parent, drawn from a hidden copy of its shape and supersampled so it's anti-aliased.
Item {
    id: rim

    property real radius: 0            // the parent's corner radius
    property real reach: Theme.wide_rim_reach / 2   // how far the highlights extend, in short sides

    property real strength: Theme.monitor_rim_opacity

    anchors.fill: parent

    Rectangle {
        id: shape
        anchors.fill: parent
        radius: rim.radius
        visible: false
        layer.enabled: true
        layer.smooth: true
        layer.textureSize: Qt.size(width * 4, height * 4)
    }
    ShaderEffect {
        anchors.fill: parent
        property variant source: shape
        property size texel: Qt.size(1 / Math.max(1, width), 1 / Math.max(1, height))
        property real rimPx: Theme.wide_rim_width
        property real strength: rim.strength
        property real reach: rim.reach
        fragmentShader: Qt.resolvedUrl("../../../Widgets/shaders/wide_glass_rim.frag.qsb")
        layer.enabled: true
        layer.smooth: true
        layer.mipmap: true
        layer.textureSize: Qt.size(width * 4, height * 4)
    }
}
