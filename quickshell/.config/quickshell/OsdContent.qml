import QtQuick
import QtQuick.Shapes

Row {
  id: root
  spacing: 12

  readonly property real value: Osd.value
  readonly property bool silent: Osd.muted || value <= 0

  // icon
  Item {
    width: 18
    height: 18
    anchors.verticalCenter: parent.verticalCenter

    MouseArea {
      anchors.fill: parent
      anchors.margins: -6
      enabled: Osd.kind === "volume"
      cursorShape: Qt.PointingHandCursor
      onClicked: Osd.toggleMute()
    }

    // speaker
    Shape {
      visible: Osd.kind === "volume"
      anchors.fill: parent
      preferredRendererType: Shape.CurveRenderer

      ShapePath {
        strokeColor: "transparent"
        fillColor: Theme.fg
        startX: 2; startY: 7
        PathLine { x: 5; y: 7 }
        PathLine { x: 9; y: 3.5 }
        PathLine { x: 9; y: 14.5 }
        PathLine { x: 5; y: 11 }
        PathLine { x: 2; y: 11 }
        PathLine { x: 2; y: 7 }
      }
    }

    // waves
    Shape {
      visible: Osd.kind === "volume" && !root.silent
      anchors.fill: parent
      preferredRendererType: Shape.CurveRenderer

      ShapePath {
        strokeColor: Theme.fg
        strokeWidth: 1.8
        fillColor: "transparent"
        capStyle: ShapePath.RoundCap
        PathAngleArc { centerX: 9; centerY: 9; radiusX: 3.5; radiusY: 3.5; startAngle: -45; sweepAngle: 90 }
      }
      ShapePath {
        strokeColor: root.value > 0.5 ? Theme.fg : Theme.dim
        strokeWidth: 1.8
        fillColor: "transparent"
        capStyle: ShapePath.RoundCap
        PathAngleArc { centerX: 9; centerY: 9; radiusX: 6.8; radiusY: 6.8; startAngle: -45; sweepAngle: 90 }
      }
    }

    // mute
    Shape {
      visible: Osd.kind === "volume" && root.silent
      anchors.fill: parent
      preferredRendererType: Shape.CurveRenderer

      ShapePath {
        strokeColor: Theme.fg
        strokeWidth: 1.8
        capStyle: ShapePath.RoundCap
        startX: 11.6; startY: 6.6
        PathLine { x: 16.4; y: 11.4 }
        PathMove { x: 16.4; y: 6.6 }
        PathLine { x: 11.6; y: 11.4 }
      }
    }

    // sun
    Item {
      visible: Osd.kind === "brightness"
      anchors.fill: parent

      Rectangle {
        anchors.centerIn: parent
        anchors.alignWhenCentered: false
        width: 7; height: 7; radius: 3.5
        color: Theme.fg
      }
      Repeater {
        model: 8
        Rectangle {
          required property int index
          width: 1.8; height: 3; radius: 0.9
          color: root.value > (index + 0.5) / 8 ? Theme.fg : Theme.dim
          x: 9 - width / 2
          y: 0.5
          transform: Rotation { origin.x: 0.9; origin.y: 8.5; angle: index * 45 }
          Behavior on color { ColorAnimation { duration: Theme.quick } }
        }
      }
    }
  }

  WheelHandler {
    acceptedDevices: PointerDevice.Mouse | PointerDevice.TouchPad
    onWheel: e => Osd.set(Osd.value + (e.angleDelta.y > 0 ? 0.05 : -0.05))
  }

  // slider
  Rectangle {
    anchors.verticalCenter: parent.verticalCenter
    width: 150
    height: 5
    radius: 2.5
    color: Theme.dim

    MouseArea {
      anchors.fill: parent
      anchors.margins: -10
      cursorShape: Qt.PointingHandCursor
      function apply(mx) { Osd.set((mx - 10) / parent.width); }
      onPressed: m => apply(m.x)
      onPositionChanged: m => { if (pressed) apply(m.x); }
    }

    Rectangle {
      width: Math.max(parent.height, parent.width * Math.min(1, root.value))
      height: parent.height
      radius: parent.radius
      color: Theme.accent
      Behavior on width { NumberAnimation { duration: Theme.quick; easing.type: Easing.OutCubic } }
    }
  }

  // percent
  Text {
    anchors.verticalCenter: parent.verticalCenter
    width: 32
    horizontalAlignment: Text.AlignRight
    text: Math.round(root.value * 100) + "%"
    color: Theme.fg
    font.family: Theme.font
    font.features: { "tnum": 1 }
    font.pixelSize: Theme.fontSize
    font.weight: Font.DemiBold
  }
}
