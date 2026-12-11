import Quickshell
import QtQuick
import Quickshell.Services.UPower
import QtQuick.Controls
import QtQuick.Shapes
import Quickshell.Io
import "../Utils"
import "../Theme"
import "../Popups"

Row {
    visible: name !== "gpu" || Monitors.gpu_available   // no GPU reading (integrated GPU): hidden
    height: parent.height
    anchors.verticalCenter: parent.verticalCenter
    spacing: 4

    property int iconSizeOffset: 0
    property string name: ""
    property string icon: ""
    property bool highlighted: false    // on the button's filled background: drawn dark
    property var stats: {
    if (name.includes('pu')) {
            const temp = Monitors[name + '_temp']
            return { val: temp, display: temp, col: Theme.accent }
        }
        if (name == 'battery') {
            const pct = UPower.displayDevice.percentage
            // red -> yellow -> green. Green is reached at 90%.
            const col = Theme.levelColor(1 - Math.min(pct / 0.9, 1))
            const bat_ico = () => {
                const icons = [
                    ['󰁺', '󰢜'],  // 0-10%
                    ['󰁻', '󰂆'],  // 10-20%
                    ['󰁼', '󰂇'],  // 20-30%
                    ['󰁽', '󰂈'],  // 30-40%
                    ['󰁾', '󰢝'],  // 40-50%
                    ['󰁿', '󰂉'],  // 50-60%
                    ['󰂀', '󰢞'],  // 60-70%
                    ['󰂁', '󰂊'],  // 70-80%
                    ['󰂂', '󰂋'],  // 80-90%
                    ['󰁹', '󰂄'],  // 90-100%
                ]
                const i = Math.min(Math.floor(pct * 10), 9)
                return icons[i][UPower.onBattery ? 0 : 1]
            }

            return { val: pct, display: bat_ico(), col: col }
        }
        return { val: 0, display: '?', col: Theme.accent }
    }

    property real   val:     stats.val
    property string display: parent.height >= 28 ? stats.display : ""
    property color  col:      stats.col
    property color  ink:      highlighted ? Theme.background : col
    Behavior on ink { ColorAnimation { duration: Theme.colorChangeAnimDuration / 2 } }

    Item {
        height: parent.height
        width: height

        Text {
            text: display
            anchors.centerIn: parent
            font.weight: Font.Black
            color: ink
            font.pixelSize: name.includes('pu') ? parent.height - 21 : parent.height - 18
        }

        Item {
            id: root
            property real progress: name.includes('pu') ? Math.pow(val / 90, 2) : val
            property real animatedProgress: 0
            property int  size:     parent.height
            property int  thickness: 3
            property color trackColor: highlighted ? Qt.rgba(ink.r, ink.g, ink.b, 0.25) : Qt.darker(col, 2.75)
            property color progressColor: ink

            width: size
            height: size
            anchors.centerIn: parent
            
            Behavior on animatedProgress {
                NumberAnimation {
                    duration: 600
                    easing.type: Easing.InOutQuad
                }
            }

            onProgressChanged: animatedProgress = progress

            Shape {
                id: ring
                anchors.fill: parent
                preferredRendererType: Shape.CurveRenderer

                readonly property real cx: width / 2
                readonly property real cy: height / 2
                readonly property real r:  (width / 2) - root.thickness

                // Track
                ShapePath {
                    strokeColor: root.trackColor
                    strokeWidth: root.thickness
                    fillColor: "transparent"

                    PathAngleArc {
                        centerX: ring.cx
                        centerY: ring.cy
                        radiusX: ring.r
                        radiusY: ring.r
                        startAngle: 0
                        sweepAngle: 360
                    }
                }

                // Progress
                ShapePath {
                    strokeColor: root.animatedProgress > 0 ? root.progressColor : "transparent"
                    strokeWidth: root.thickness
                    fillColor: "transparent"
                    capStyle: ShapePath.RoundCap

                    PathAngleArc {
                        centerX: ring.cx
                        centerY: ring.cy
                        radiusX: ring.r
                        radiusY: ring.r
                        startAngle: -90
                        sweepAngle: 360 * root.animatedProgress
                    }
                }
            }
        }

    }

    Text {
        visible: icon == "" ? false : (name == "battery" && !UPower.onBattery ? true : false)
        height: parent.height
        text: icon
        //anchors.centerIn: parent
        horizontalAlignment: Text.AlignHLeft
        verticalAlignment: Text.AlignVCenter
        font.weight: Font.Black
        color: ink
        font.pixelSize: parent.height - 10 - iconSizeOffset
    }
}