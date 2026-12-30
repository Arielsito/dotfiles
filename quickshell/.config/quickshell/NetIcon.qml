import QtQuick
import QtQuick.Shapes
import Quickshell.Networking

// network: ethernet when wired, else the wifi antenna
Item {
  id: root
  readonly property var wiredDevice: (Networking.devices?.values ?? []).find(d => d?.type === DeviceType.Wired) ?? null
  readonly property bool ethernet: wiredDevice?.connected ?? false
  property int signal: Osd.wifiSignal
  property bool wifiOff: Osd.wifiOff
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
