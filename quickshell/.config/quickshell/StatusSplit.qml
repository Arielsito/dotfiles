import QtQuick
import QtQuick.Shapes
import Quickshell.Networking
import Quickshell.Services.Pipewire
import Quickshell.Services.UPower

Row {
  id: root
  spacing: 0

  // wifi
  readonly property var wifiDevice: Networking.devices.values.find(d => d.type === DeviceType.Wifi) ?? null
  readonly property var wifiNetwork: wifiDevice ? (wifiDevice.networks.values.find(n => n.connected) ?? null) : null
  readonly property int signal: Networking.wifiEnabled && wifiNetwork ? Math.round(wifiNetwork.signalStrength * 100) : -1
  readonly property bool wifiOff: !Networking.wifiEnabled
  readonly property var wiredDevice: Networking.devices.values.find(d => d.type === DeviceType.Wired) ?? null
  readonly property bool ethernet: wiredDevice ? wiredDevice.connected : false

  readonly property PwNode mic: Pipewire.defaultAudioSource
  readonly property bool micMuted: mic?.audio?.muted ?? false
  readonly property bool sharing: Niri.casts > 0
  PwObjectTracker { objects: [root.mic] }

  readonly property var dev: UPower.displayDevice
  readonly property bool hasBattery: dev.ready && dev.isLaptopBattery
  readonly property real level: dev.energyCapacity > 0 ? dev.energy / dev.energyCapacity : 0
  readonly property bool charging: !UPower.onBattery

  // screen sharing
  Reveal {
    anchors.verticalCenter: parent.verticalCenter
    shown: root.sharing
    full: 16
    Item {
      anchors.verticalCenter: parent.verticalCenter
      width: 16
      height: 14
      Rectangle { x: 0.5; y: 0.5; width: 15; height: 10.5; radius: 2.2; color: Theme.danger }
      Rectangle { x: 5; y: 12.2; width: 6; height: 1.8; radius: 0.9; color: Theme.danger }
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
  }

  // mic muted
  Reveal {
    anchors.verticalCenter: parent.verticalCenter
    shown: root.micMuted
    full: 14
    Item {
      anchors.verticalCenter: parent.verticalCenter
      width: 14
      height: 15
      Rectangle { x: 4; y: 0.5; width: 6; height: 9; radius: 3; color: Theme.occupied }
      Shape {
        anchors.fill: parent
        preferredRendererType: Shape.CurveRenderer
        ShapePath {
          strokeColor: Theme.occupied
          strokeWidth: 1.6
          fillColor: "transparent"
          capStyle: ShapePath.RoundCap
          PathAngleArc { centerX: 7; centerY: 6.3; radiusX: 5.3; radiusY: 5.3; startAngle: 10; sweepAngle: 160 }
          PathMove { x: 7; y: 11.8 }
          PathLine { x: 7; y: 14.3 }
        }
        ShapePath { // slash halo
          strokeColor: Theme.bg
          strokeWidth: 3.5
          capStyle: ShapePath.RoundCap
          startX: 1.5; startY: 1.5
          PathLine { x: 12.5; y: 13 }
        }
        ShapePath { // slash
          strokeColor: Theme.occupied
          strokeWidth: 1.6
          capStyle: ShapePath.RoundCap
          startX: 1.5; startY: 1.5
          PathLine { x: 12.5; y: 13 }
        }
      }
    }
  }

  // focus
  Reveal {
    anchors.verticalCenter: parent.verticalCenter
    shown: Notifs.focusMode
    full: 13
    Item {
      anchors.verticalCenter: parent.verticalCenter
      width: 13
      height: 13
      // crescent: a disc with an offset disc of the bar color cut out of it
      Rectangle { x: 0.5; y: 0.5; width: 12; height: 12; radius: 6; color: Theme.occupied }
      Rectangle { x: 4.6; y: -2.2; width: 11; height: 11; radius: 5.5; color: Theme.barBg }
    }
  }

  // network
  Item {
    anchors.verticalCenter: parent.verticalCenter
    width: 18
    height: 15

    // ethernet
    Item {
      anchors.fill: parent
      opacity: root.ethernet ? 1 : 0
      Behavior on opacity { NumberAnimation { duration: Theme.base; easing.type: Easing.OutCubic } }
      Rectangle { x: 0.8; y: 0.5; width: 3.4; height: 4; radius: 0.6; color: Theme.accent } // plug
      Rectangle { x: 6.2; y: 1; width: 11.3; height: 8.6; radius: 2; color: Theme.accent } // screen
      Shape {
        anchors.fill: parent
        preferredRendererType: Shape.CurveRenderer
        ShapePath { // cable + neck
          strokeColor: Theme.accent
          strokeWidth: 1.6
          fillColor: "transparent"
          capStyle: ShapePath.RoundCap
          joinStyle: ShapePath.RoundJoin
          startX: 2.5; startY: 4
          PathLine { x: 2.5; y: 13.6 }
          PathLine { x: 15; y: 13.6 }
          PathMove { x: 11.85; y: 9.4 }
          PathLine { x: 11.85; y: 13.6 }
        }
      }
    }

    // wifi antenna
    WifiIcon {
      anchors.fill: parent
      opacity: root.ethernet ? 0 : 1
      Behavior on opacity { NumberAnimation { duration: Theme.base; easing.type: Easing.OutCubic } }
      signal: root.signal
      wifiOff: root.wifiOff
    }

  }

  // gap
  Item { width: 9; height: 1 }

  // battery
  BatteryIcon {
    visible: root.hasBattery
    anchors.verticalCenter: parent.verticalCenter
    level: root.level
    charging: root.charging
  }
}
