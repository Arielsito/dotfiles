import QtQuick
import QtQuick.Shapes

// "something arrived": accent dot that pulses a few times, then rests with a faint halo
Item {
  id: root
  property bool lit: false
  property int count: 0
  width: 7
  height: 7

  onCountChanged: if (lit && count > 0) pulse.restart()
  onLitChanged: lit ? pulse.restart() : pulse.stop()

  // soft glow: bright at the center, clear at the edge
  Shape {
    id: halo
    anchors.centerIn: parent
    width: parent.width * 2
    height: parent.height * 2
    opacity: 0
    scale: 1
    preferredRendererType: Shape.CurveRenderer
    ShapePath {
      strokeWidth: 0
      strokeColor: "transparent"
      fillGradient: RadialGradient {
        centerX: halo.width / 2
        centerY: halo.height / 2
        centerRadius: halo.width / 2
        focalX: centerX
        focalY: centerY
        GradientStop { position: 0; color: Theme.accent }
        GradientStop { position: 1; color: Qt.alpha(Theme.accent, 0) }
      }
      PathAngleArc {
        centerX: halo.width / 2
        centerY: halo.height / 2
        radiusX: halo.width / 2
        radiusY: halo.height / 2
        sweepAngle: 360
      }
    }
  }

  SequentialAnimation {
    id: pulse
    loops: 3
    ParallelAnimation {
      NumberAnimation { target: halo; property: "scale"; from: 1; to: 2.2; duration: Theme.pulse; easing.type: Easing.OutCubic }
      NumberAnimation { target: halo; property: "opacity"; from: 0.6; to: 0; duration: Theme.pulse; easing.type: Easing.OutCubic }
    }
    onFinished: rest.start()
  }

  ParallelAnimation {
    id: rest
    NumberAnimation { target: halo; property: "scale"; to: 1.2; duration: Theme.base; easing.type: Easing.OutCubic }
    NumberAnimation { target: halo; property: "opacity"; to: 0.25; duration: Theme.base; easing.type: Easing.OutCubic }
  }

  Rectangle {
    anchors.fill: parent
    radius: width / 2
    color: Theme.accent
  }

  scale: lit ? 1 : 0
  opacity: lit ? 1 : 0
  Behavior on scale { NumberAnimation { duration: Theme.base; easing.type: Easing.OutBack; easing.overshoot: 2 } }
  Behavior on opacity { NumberAnimation { duration: Theme.fast; easing.type: Easing.OutCubic } }
}
