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

  Shape {
    anchors.fill: parent
    preferredRendererType: Shape.CurveRenderer

    ShapePath {
      strokeColor: root.signal > 0 ? root.tint : root.wifiOff ? Theme.occupied : root.unlit
      strokeWidth: 2
      fillColor: "transparent"
      capStyle: ShapePath.RoundCap
      PathAngleArc { centerX: 9; centerY: 13; radiusX: 3.4; radiusY: 3.4; startAngle: -140; sweepAngle: 100 }
    }
    ShapePath {
      strokeColor: root.signal > 33 ? root.tint : root.wifiOff ? Theme.occupied : root.unlit
      strokeWidth: 2
      fillColor: "transparent"
      capStyle: ShapePath.RoundCap
      PathAngleArc { centerX: 9; centerY: 13; radiusX: 6.4; radiusY: 6.4; startAngle: -140; sweepAngle: 100 }
    }
    ShapePath {
      strokeColor: root.signal > 66 ? root.tint : root.wifiOff ? Theme.occupied : root.unlit
      strokeWidth: 2
      fillColor: "transparent"
      capStyle: ShapePath.RoundCap
      PathAngleArc { centerX: 9; centerY: 13; radiusX: 9.4; radiusY: 9.4; startAngle: -140; sweepAngle: 100 }
    }
  }

  Rectangle {
    width: 3; height: 3; radius: 1.5
    x: parent.ox - width / 2
    y: parent.oy - height / 2
    color: root.signal >= 0 ? root.tint : root.wifiOff ? Theme.occupied : root.unlit
  }

  Shape {
    visible: root.wifiOff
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
