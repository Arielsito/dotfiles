import QtQuick
import QtQuick.Effects
import Quickshell

PanelWindow {
  id: root
  required property var modelData
  screen: modelData

  anchors {
    top: true
    left: true
    right: true
  }

  implicitHeight: Theme.barMargin + root.osdDrop + root.osdHeight + 12
  exclusiveZone: Theme.attached ? Theme.barHeight : Theme.barHeight + Theme.barMargin
  color: "transparent"
  mask: Region {
    item: mid
    Region { item: leftCircle }
    Region { item: rightCircle }
  }

  SystemClock {
    id: clock
    precision: SystemClock.Minutes
  }

  property real split: Osd.active ? 1 : 0
  Behavior on split { NumberAnimation { duration: 450; easing.type: Easing.InOutCubic } }

  readonly property real h: Theme.barHeight
  readonly property real sideWidth: Math.max(h, statusArea.implicitWidth + 22)
  readonly property real osdHeight: 44
  readonly property real osdDrop: 5
  readonly property real gap: 8 * split
  readonly property real overlap: (h / 2) * (1 - split)
  readonly property real idleWidth: clockText.implicitWidth + 2 * Theme.spacing
  property real osdWidth: (Osd.kind === "notice" ? notice.implicitWidth : osd.implicitWidth) + 2 * 20
  Behavior on osdWidth { NumberAnimation { duration: 250; easing.type: Easing.OutCubic } }
  readonly property real midWidth: idleWidth + (osdWidth - idleWidth) * split
  readonly property real goo: 14 * Math.sin(Math.PI * split)
  readonly property real top: Theme.attached ? Theme.barMargin * split : Theme.barMargin
  readonly property real kTop: Theme.attached ? 12 * (1 - split) : 0
  readonly property real pad: 24

  Item {
    id: shape
    anchors.horizontalCenter: parent.horizontalCenter
    y: root.top - root.pad
    height: root.osdDrop + root.osdHeight + 2 * root.pad
    width: 2 * root.sideWidth + 2 * root.gap + root.midWidth + 2 * root.pad

    layer.enabled: true
    layer.effect: MultiEffect {
      shadowEnabled: true
      shadowColor: Theme.shadow
      shadowBlur: 0.8
      shadowVerticalOffset: 2
    }

    ShaderEffect {
      anchors.fill: parent
      fragmentShader: Qt.resolvedUrl("shaders/goo.frag.qsb")

      property size size: Qt.size(width, height)
      property vector4d boxA: Qt.vector4d(leftCircle.x, leftCircle.y, leftCircle.width, leftCircle.height)
      property vector4d boxB: Qt.vector4d(mid.x, mid.y, mid.width, mid.height)
      property vector4d boxC: Qt.vector4d(rightCircle.x, rightCircle.y, rightCircle.width, rightCircle.height)
      property real radA: root.h / 2
      property real radB: (mid.height / 2) * root.split
      property real radC: root.h / 2
      property real k: root.goo
      property vector4d ceiling: Theme.attached ? Qt.vector4d(0, root.pad - root.top - 100, shape.width, 100)
                                                : Qt.vector4d(0, -10000, 0, 0)
      property real kTop: root.kTop
      property color color: Theme.bg
    }

    // middle
    Item {
      id: mid
      x: root.pad + root.sideWidth + root.gap - root.overlap
      y: root.pad + root.osdDrop * root.split
      width: root.midWidth + 2 * root.overlap
      height: root.h + (root.osdHeight - root.h) * root.split
      clip: true

      HoverHandler { onHoveredChanged: Osd.hovered = hovered }

      Text {
        id: clockText
        anchors.centerIn: parent
        opacity: Math.max(0, 1 - 2 * root.split)
        text: Qt.formatDateTime(clock.date, "hh:mm")
        color: Theme.fg
        font.family: Theme.font
        font.features: { "tnum": 1 }
        font.pixelSize: Theme.fontSize
        font.weight: Font.DemiBold
      }

      OsdContent {
        id: osd
        anchors.centerIn: parent
        opacity: Osd.kind === "notice" ? 0 : Math.max(0, 2 * root.split - 1)
        visible: opacity > 0
      }

      NoticeContent {
        id: notice
        anchors.centerIn: parent
        opacity: Osd.kind === "notice" ? Math.max(0, 2 * root.split - 1) : 0
        visible: opacity > 0
      }
    }

    // left circle
    Item {
      id: leftCircle
      x: root.pad
      y: root.pad
      width: root.sideWidth
      height: root.h

      Workspaces {
        output: root.screen.name
        anchors.centerIn: parent
      }

      WheelHandler {
        property real acc: 0
        acceptedDevices: PointerDevice.Mouse | PointerDevice.TouchPad
        onWheel: e => {
          acc += e.angleDelta.y;
          while (Math.abs(acc) >= 120) {
            const dir = acc > 0 ? "up" : "down";
            acc -= acc > 0 ? 120 : -120;
            if (Niri.focusedOutput === root.screen.name)
              Quickshell.execDetached(["niri", "msg", "action", `focus-workspace-${dir}`]);
            else
              Quickshell.execDetached(["sh", "-c", `niri msg action focus-monitor '${root.screen.name}' && niri msg action focus-workspace-${dir}`]);
          }
        }
      }
    }

    // right piece
    Item {
      id: rightCircle
      x: shape.width - root.pad - width
      y: root.pad
      width: root.sideWidth
      height: root.h

      StatusSplit {
        id: statusArea
        anchors.centerIn: parent
      }
    }
  }
}
