import QtQuick
import QtQuick.Shapes

// Battery: solid body + tip, fill = level (red under 15% unless charging), bolt when charging.
// Used by the bar (StatusSplit) and by the notices (NoticeContent).
Item {
  id: root
  property real level: 0      // 0-1
  property bool charging: false

  width: 25
  height: 12

  Rectangle {
    id: body
    width: parent.width - 3
    height: parent.height
    radius: 4
    color: Theme.dim
    clip: true

    Rectangle {
      width: Math.max(body.radius * 2, body.width * root.level)
      height: parent.height
      radius: parent.radius
      color: root.level < 0.15 && !root.charging ? Theme.danger : Theme.accent
      Behavior on width { NumberAnimation { duration: Theme.anim; easing.type: Easing.OutCubic } }
      Behavior on color { ColorAnimation { duration: Theme.anim } }
    }
  }

  Rectangle {
    x: body.width + 1
    anchors.verticalCenter: parent.verticalCenter
    width: 2
    height: 5
    radius: 1
    color: Theme.dim
  }

  // bolt centered on the body: a bg-colored halo drawn *behind* a solid white fill,
  // so it reads on any fill level (reviewer: an outline on top ate the fill)
  Shape {
    visible: root.charging
    anchors.centerIn: body
    width: 8
    height: 13
    preferredRendererType: Shape.CurveRenderer

    ShapePath {
      strokeColor: Theme.bg
      strokeWidth: 2.4
      joinStyle: ShapePath.RoundJoin
      fillColor: Theme.bg
      startX: 5.5; startY: 0
      PathLine { x: 0.5; y: 7.2 }
      PathLine { x: 3.8; y: 7.2 }
      PathLine { x: 2.6; y: 13 }
      PathLine { x: 7.6; y: 5.4 }
      PathLine { x: 4.3; y: 5.4 }
      PathLine { x: 5.5; y: 0 }
    }
    ShapePath {
      strokeColor: "transparent"
      fillColor: Theme.fg
      startX: 5.5; startY: 0
      PathLine { x: 0.5; y: 7.2 }
      PathLine { x: 3.8; y: 7.2 }
      PathLine { x: 2.6; y: 13 }
      PathLine { x: 7.6; y: 5.4 }
      PathLine { x: 4.3; y: 5.4 }
      PathLine { x: 5.5; y: 0 }
    }
  }
}
