import QtQuick
import QtQuick.Shapes

// screen sharing
Item {
  width: 16
  height: 14
  Rectangle { x: 0.5; y: 0.5; width: 15; height: 10.5; radius: 2.2; color: Theme.rec }
  Rectangle { x: 5; y: 12.2; width: 6; height: 1.8; radius: 0.9; color: Theme.rec }
  Shape {
    anchors.fill: parent
    preferredRendererType: Shape.CurveRenderer
    ShapePath {
      strokeColor: Theme.bg
      strokeWidth: 1.6
      fillColor: "transparent"
      capStyle: ShapePath.RoundCap
      joinStyle: ShapePath.RoundJoin
      startX: 8; startY: 8.4
      PathLine { x: 8; y: 3.2 }
      PathMove { x: 5.6; y: 5.5 }
      PathLine { x: 8; y: 3.1 }
      PathLine { x: 10.4; y: 5.5 }
    }
  }
}
