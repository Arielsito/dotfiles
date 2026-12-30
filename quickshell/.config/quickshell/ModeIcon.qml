import QtQuick
import QtQuick.Shapes

Item {
  id: root
  property string mode: "apps"
  // the launcher passes Theme.ui
  property var pal: Theme
  property color color: pal.fg

  width: 16
  height: 16

  // all apps: four rounded squares
  Repeater {
    model: root.mode === "grid" ? 4 : 0
    Rectangle {
      required property int index
      x: 1.5 + (index % 2) * 7.5
      y: 1.5 + Math.floor(index / 2) * 7.5
      width: 5.5
      height: 5.5
      radius: 1.6
      color: "transparent"
      border.width: 1.6
      border.color: root.color
    }
  }

  // apps: magnifier
  Shape {
    visible: root.mode === "apps"
    anchors.fill: parent
    preferredRendererType: Shape.CurveRenderer
    ShapePath {
      strokeColor: root.color
      strokeWidth: 1.8
      fillColor: "transparent"
      capStyle: ShapePath.RoundCap
      PathAngleArc { centerX: 7; centerY: 7; radiusX: 5; radiusY: 5; startAngle: 0; sweepAngle: 360 }
      PathMove { x: 10.8; y: 10.8 }
      PathLine { x: 14.5; y: 14.5 }
    }
  }

  // run: prompt
  Shape {
    visible: root.mode === "run"
    anchors.fill: parent
    preferredRendererType: Shape.CurveRenderer
    ShapePath {
      strokeColor: root.color
      strokeWidth: 1.8
      fillColor: "transparent"
      capStyle: ShapePath.RoundCap
      joinStyle: ShapePath.RoundJoin
      startX: 2.5; startY: 3
      PathLine { x: 7; y: 7 }
      PathLine { x: 2.5; y: 11 }
      PathMove { x: 9; y: 11.5 }
      PathLine { x: 14; y: 11.5 }
    }
  }

  // calc: equals in a tile
  Item {
    visible: root.mode === "calc"
    anchors.fill: parent
    Rectangle { x: 1; y: 1; width: 14; height: 14; radius: 4; color: root.color }
    Rectangle { x: 4.5; y: 5.6; width: 7; height: 1.6; radius: 0.8; color: root.pal.bg }
    Rectangle { x: 4.5; y: 8.8; width: 7; height: 1.6; radius: 0.8; color: root.pal.bg }
  }

  // files: folder
  Item {
    visible: root.mode === "files" || root.mode === "dir"
    anchors.fill: parent
    Rectangle { x: 1; y: 2.5; width: 6.5; height: 4; radius: 1.5; color: root.color }
    Rectangle { x: 1; y: 4.5; width: 14; height: 9.5; radius: 2.2; color: root.color }
  }

  // file: page with a folded corner
  Item {
    visible: root.mode === "file"
    anchors.fill: parent
    Rectangle { x: 2.5; y: 1; width: 11; height: 14; radius: 2.2; color: root.color }
    Rectangle { x: 9; y: 1; width: 4.5; height: 4.5; color: root.pal.dim }
    Rectangle { x: 8.6; y: 0.6; width: 5.3; height: 5.3; radius: 1.4; color: root.pal.dim }
    Rectangle { x: 9.2; y: 1.2; width: 3.4; height: 3.4; radius: 1; color: Qt.darker(root.color, 1.35) }
  }

  // web: globe
  Shape {
    visible: root.mode === "web"
    anchors.fill: parent
    preferredRendererType: Shape.CurveRenderer
    ShapePath {
      strokeColor: root.color
      strokeWidth: 1.6
      fillColor: "transparent"
      PathAngleArc { centerX: 8; centerY: 8; radiusX: 6.5; radiusY: 6.5; startAngle: 0; sweepAngle: 360 }
    }
    ShapePath {
      strokeColor: root.color
      strokeWidth: 1.4
      fillColor: "transparent"
      PathAngleArc { centerX: 8; centerY: 8; radiusX: 2.8; radiusY: 6.5; startAngle: 0; sweepAngle: 360 }
      PathMove { x: 1.5; y: 8 }
      PathLine { x: 14.5; y: 8 }
    }
  }

  // clip: a board with its clip
  Shape {
    visible: root.mode === "clip"
    anchors.fill: parent
    preferredRendererType: Shape.CurveRenderer
    ShapePath {
      strokeColor: root.color
      strokeWidth: 1.6
      fillColor: "transparent"
      joinStyle: ShapePath.RoundJoin
      PathSvg { path: "M5.5 3.5 h-1 a1.8 1.8 0 0 0 -1.8 1.8 v8 a1.8 1.8 0 0 0 1.8 1.8 h7 a1.8 1.8 0 0 0 1.8 -1.8 v-8 a1.8 1.8 0 0 0 -1.8 -1.8 h-1" }
    }
    ShapePath {
      strokeColor: root.color
      strokeWidth: 1.6
      fillColor: "transparent"
      joinStyle: ShapePath.RoundJoin
      PathSvg { path: "M6.2 2.2 h3.6 a0.8 0.8 0 0 1 0.8 0.8 v1 a0.8 0.8 0 0 1 -0.8 0.8 h-3.6 a0.8 0.8 0 0 1 -0.8 -0.8 v-1 a0.8 0.8 0 0 1 0.8 -0.8 z" }
    }
  }
}
