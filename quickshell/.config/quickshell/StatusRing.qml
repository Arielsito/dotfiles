import QtQuick
import QtQuick.Shapes
import Quickshell.Io
import Quickshell.Services.UPower

Item {
  id: root

  property int signal: -1

  readonly property var dev: UPower.displayDevice
  readonly property bool hasBattery: dev.ready && dev.isLaptopBattery
  readonly property real level: dev.energyCapacity > 0 ? dev.energy / dev.energyCapacity : 0
  readonly property bool charging: dev.state === UPowerDeviceState.Charging

  property real shownLevel: level
  Behavior on shownLevel { NumberAnimation { duration: Theme.anim; easing.type: Easing.OutCubic } }

  readonly property real size: 24
  readonly property real stroke: 2
  readonly property real c: size / 2
  readonly property real ringR: c - stroke / 2
  readonly property real ringStart: 90 // bottom
  readonly property real batAngle: ringStart + 360 * shownLevel
  readonly property color batColor: level < 0.15 && !charging ? Theme.danger : Theme.accent
  readonly property real gap: 2
  readonly property real gapAngle: (stroke + gap) / ringR * 180 / Math.PI

  readonly property real wy: c + 4

  implicitWidth: size
  implicitHeight: size

  Shape {
    anchors.fill: parent
    preferredRendererType: Shape.CurveRenderer

    // battery ring
    ShapePath {
      strokeColor: root.hasBattery ? Theme.dim : "transparent"
      strokeWidth: root.stroke
      fillColor: "transparent"
      PathAngleArc { centerX: root.c; centerY: root.c; radiusX: root.ringR; radiusY: root.ringR; startAngle: 0; sweepAngle: 360 }
    }
    ShapePath {
      strokeColor: root.hasBattery ? root.batColor : "transparent"
      strokeWidth: root.stroke
      fillColor: "transparent"
      capStyle: ShapePath.RoundCap
      PathAngleArc { centerX: root.c; centerY: root.c; radiusX: root.ringR; radiusY: root.ringR; startAngle: root.ringStart; sweepAngle: Math.max(0, root.batAngle - root.ringStart - root.gapAngle) }
    }

    // wifi antenna
    ShapePath {
      strokeColor: root.signal > 0 ? Theme.accent : Theme.dim
      strokeWidth: 2
      fillColor: "transparent"
      capStyle: ShapePath.RoundCap
      PathAngleArc { centerX: root.c; centerY: root.wy; radiusX: 2.8; radiusY: 2.8; startAngle: -140; sweepAngle: 100 }
    }
    ShapePath {
      strokeColor: root.signal > 33 ? Theme.accent : Theme.dim
      strokeWidth: 2
      fillColor: "transparent"
      capStyle: ShapePath.RoundCap
      PathAngleArc { centerX: root.c; centerY: root.wy; radiusX: 5.2; radiusY: 5.2; startAngle: -140; sweepAngle: 100 }
    }
    ShapePath {
      strokeColor: root.signal > 66 ? Theme.accent : Theme.dim
      strokeWidth: 2
      fillColor: "transparent"
      capStyle: ShapePath.RoundCap
      PathAngleArc { centerX: root.c; centerY: root.wy; radiusX: 7.6; radiusY: 7.6; startAngle: -140; sweepAngle: 100 }
    }
  }

  // antenna dot
  Rectangle {
    width: 3; height: 3; radius: 1.5
    x: root.c - width / 2
    y: root.wy - height / 2
    color: root.signal >= 0 ? Theme.accent : Theme.dim
  }

  Item {
    visible: root.hasBattery && root.charging
    width: 9
    height: 9
    x: root.c - width / 2
    y: root.c + root.ringR - height / 2

    Rectangle {
      anchors.fill: parent
      radius: width / 2
      color: Theme.bg
    }

    Shape {
      anchors.centerIn: parent
      width: 6
      height: 8
      preferredRendererType: Shape.CurveRenderer

      ShapePath {
        strokeColor: "transparent"
        fillColor: Theme.accent
        startX: 4; startY: 0
        PathLine { x: 0; y: 4.6 }
        PathLine { x: 2.7; y: 4.6 }
        PathLine { x: 2; y: 8 }
        PathLine { x: 6; y: 3.4 }
        PathLine { x: 3.3; y: 3.4 }
        PathLine { x: 4; y: 0 }
      }
    }
  }

  Rectangle {
    visible: root.hasBattery && root.shownLevel < 0.98
    width: root.stroke; height: root.stroke; radius: root.stroke / 2
    x: root.c + root.ringR * Math.cos(root.batAngle * Math.PI / 180) - width / 2
    y: root.c + root.ringR * Math.sin(root.batAngle * Math.PI / 180) - height / 2
    color: root.batColor
  }

  Process {
    id: nmcli
    command: ["nmcli", "-t", "-f", "ACTIVE,SIGNAL", "dev", "wifi"]
    stdout: StdioCollector {
      onStreamFinished: {
        const line = text.split("\n").find(l => l.startsWith("yes:"));
        root.signal = line ? parseInt(line.split(":")[1]) : -1;
      }
    }
  }

  Timer {
    interval: 10000
    running: true
    repeat: true
    triggeredOnStart: true
    onTriggered: nmcli.running = true
  }
}
