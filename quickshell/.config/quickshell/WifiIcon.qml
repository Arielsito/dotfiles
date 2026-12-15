import QtQuick
import QtQuick.Shapes

// Wifi antenna: dot + 3 arcs lit by signal; dim when disconnected, crossed out when off.
// Used by the bar (StatusSplit) and by the notices (NoticeContent).
Item {
  id: root
  property int signal: -1        // 0-100, -1 = off / disconnected
  property bool wifiOff: false

  width: 18
  height: 15

  readonly property real ox: 9   // antenna origin (its dot)
  readonly property real oy: 13

  Shape {
    anchors.fill: parent
    preferredRendererType: Shape.CurveRenderer

    ShapePath {
      strokeColor: root.signal > 0 ? Theme.accent : root.wifiOff ? Theme.occupied : Theme.dim
      strokeWidth: 2
      fillColor: "transparent"
      capStyle: ShapePath.RoundCap
      PathAngleArc { centerX: 9; centerY: 13; radiusX: 3.4; radiusY: 3.4; startAngle: -140; sweepAngle: 100 }
    }
    ShapePath {
      strokeColor: root.signal > 33 ? Theme.accent : root.wifiOff ? Theme.occupied : Theme.dim
      strokeWidth: 2
      fillColor: "transparent"
      capStyle: ShapePath.RoundCap
      PathAngleArc { centerX: 9; centerY: 13; radiusX: 6.4; radiusY: 6.4; startAngle: -140; sweepAngle: 100 }
    }
    ShapePath {
      strokeColor: root.signal > 66 ? Theme.accent : root.wifiOff ? Theme.occupied : Theme.dim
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
    color: root.signal >= 0 ? Theme.accent : root.wifiOff ? Theme.occupied : Theme.dim
  }

  // wifi off: a slash across the antenna, with a bg-colored halo behind it
  Shape {
    visible: root.wifiOff
    anchors.fill: parent
    preferredRendererType: Shape.CurveRenderer

    ShapePath {
      strokeColor: Theme.bg
      strokeWidth: 3.5
      capStyle: ShapePath.RoundCap
      startX: 4.5; startY: 3
      PathLine { x: 13.5; y: 13 }
    }
    ShapePath {
      strokeColor: Theme.occupied // same tone as the off arcs: the slash shouldn't shout
      strokeWidth: 1.6
      capStyle: ShapePath.RoundCap
      startX: 4.5; startY: 3
      PathLine { x: 13.5; y: 13 }
    }
  }
}
