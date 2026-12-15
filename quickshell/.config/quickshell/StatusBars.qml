// Saved variant: wifi signal bars + battery pill. To use it, swap StatusRing for StatusBars in Bar.qml.
import QtQuick
import Quickshell.Io
import Quickshell.Services.UPower

Row {
  id: root
  spacing: 10

  property int signal: -1

  // wifi
  Row {
    anchors.verticalCenter: parent.verticalCenter
    spacing: 2
    Repeater {
      model: 4
      Rectangle {
        required property int index
        anchors.bottom: parent.bottom
        width: 3
        height: 4 + index * 3
        radius: 1
        color: root.signal > index * 25 ? Theme.accent : Theme.dim
        Behavior on color { ColorAnimation { duration: Theme.anim } }
      }
    }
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

  // battery: solid rounded body + tip, no outline
  Item {
    id: battery
    readonly property var dev: UPower.displayDevice
    readonly property real level: dev.energyCapacity > 0 ? dev.energy / dev.energyCapacity : 0
    readonly property bool charging: dev.state === UPowerDeviceState.Charging

    visible: dev.ready && dev.isLaptopBattery
    anchors.verticalCenter: parent.verticalCenter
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
        width: Math.max(body.radius * 2, body.width * battery.level)
        height: parent.height
        radius: parent.radius
        color: battery.charging ? Theme.accent : battery.level < 0.15 ? Theme.danger : Theme.fg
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
  }
}
