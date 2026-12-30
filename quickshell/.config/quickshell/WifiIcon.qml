import QtQuick
import QtQuick.Shapes

Item {
  id: root
  property int signal: -1
  property bool wifiOff: false
  property color tint: Theme.accent
  property color unlit: Theme.dim
  property color cut: Theme.bg

  width: 18
  height: 15

  readonly property real ox: 9
  readonly property real oy: 13

  // arcs: radius, signal needed
  Repeater {
    model: [[3.4, 0], [6.4, 33], [9.4, 66]]
    Shape {
      required property var modelData
      anchors.fill: parent
      preferredRendererType: Shape.CurveRenderer
      ShapePath {
        strokeColor: root.signal > modelData[1] ? root.tint : root.wifiOff ? Theme.occupied : root.unlit
        Behavior on strokeColor { ColorAnimation { duration: Theme.base } }
        strokeWidth: 2
        fillColor: "transparent"
        capStyle: ShapePath.RoundCap
        PathAngleArc { centerX: root.ox; centerY: root.oy; radiusX: modelData[0]; radiusY: modelData[0]; startAngle: -140; sweepAngle: 100 }
      }
    }
  }

  Rectangle {
    width: 3; height: 3; radius: 1.5
    x: parent.ox - width / 2
    y: parent.oy - height / 2
    color: root.signal >= 0 ? root.tint : root.wifiOff ? Theme.occupied : root.unlit
    Behavior on color { ColorAnimation { duration: Theme.base } }
  }

  Shape {
    opacity: root.wifiOff ? 1 : 0
    visible: opacity > 0
    Behavior on opacity { NumberAnimation { duration: Theme.base } }
    anchors.fill: parent
    preferredRendererType: Shape.CurveRenderer

    ShapePath {
      strokeColor: root.cut
      strokeWidth: 3.5
      capStyle: ShapePath.RoundCap
      startX: 4.5; startY: 3
      PathLine { x: 13.5; y: 13 }
    }
    ShapePath {
      strokeColor: Theme.occupied
      strokeWidth: 1.6
      capStyle: ShapePath.RoundCap
      startX: 4.5; startY: 3
      PathLine { x: 13.5; y: 13 }
    }
  }
}
