import QtQuick
import QtQuick.Effects
import Quickshell
import Quickshell.Wayland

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
  WlrLayershell.keyboardFocus: picking ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None
  mask: Region {
    item: mid
    Region { item: leftCircle }
    Region { item: rightCircle }
  }

  SystemClock {
    id: clock
    precision: SystemClock.Minutes
  }

  // themes
  readonly property bool picking: Themes.open && Themes.output === screen.name
  property bool viaThemes: false
  onPickingChanged: {
    if (picking) {
      viaThemes = true;
      picker.forceActiveFocus();
    }
  }
  Connections {
    target: Osd
    function onActiveChanged() {
      if (Osd.active && !root.picking)
        root.viaThemes = false;
    }
  }

  readonly property bool opened: Osd.active || picking
  property real split: opened ? 1 : 0
  Behavior on split { NumberAnimation { duration: 300; easing.type: Easing.InOutCubic } }

  // bounce
  property real pop: 1
  readonly property real grow: opened ? pop - 1 : 0
  onOpenedChanged: bounce.restart()
  SequentialAnimation {
    id: bounce
    PauseAnimation { duration: 170 }
    NumberAnimation { target: root; property: "pop"; to: root.opened ? 1.03 : 0.965; duration: 130; easing.type: Easing.OutQuad }
    NumberAnimation { target: root; property: "pop"; to: 1; duration: 320; easing.type: Easing.OutBack; easing.overshoot: 2 }
  }

  readonly property real h: Theme.barHeight
  readonly property real sideWidth: Math.max(h, statusArea.implicitWidth + 22)
  readonly property real osdHeight: viaThemes ? picker.implicitHeight : 44
  readonly property real osdDrop: 5
  readonly property real hide: viaThemes ? split : 0
  readonly property real side: sideWidth * (1 - hide)
  readonly property real gap: 8 * split * (1 - hide)
  readonly property real overlap: (h / 2) * (1 - split)
  readonly property real idleWidth: clockText.implicitWidth + 2 * Theme.spacing
  property real osdWidth: viaThemes ? picker.implicitWidth : (Osd.kind === "notice" ? notice.implicitWidth : osd.implicitWidth) + 2 * 20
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
    width: 2 * root.side + 2 * root.gap + root.midWidth + 2 * root.pad
    scale: root.opened ? 1 : root.pop
    transformOrigin: Item.Top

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
      property real radB: Math.min(mid.height / 2, 28) * root.split
      property real radC: root.h / 2
      property real k: root.goo
      property vector4d ceiling: Theme.attached ? Qt.vector4d(0, root.pad - root.top - 100, shape.width, 100)
                                                : Qt.vector4d(0, -10000, 0, 0)
      property real kTop: root.kTop
      property color color: Theme.barBg
    }

    // middle
    Item {
      id: mid
      readonly property real baseW: root.midWidth + 2 * root.overlap
      x: root.pad + root.side + root.gap - root.overlap - baseW * root.grow / 2
      y: root.pad + root.osdDrop * root.split
      width: baseW * (1 + root.grow)
      height: (root.h + (root.osdHeight - root.h) * root.split) * (1 + root.grow)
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
        opacity: Osd.kind === "notice" || root.viaThemes ? 0 : Math.max(0, 2 * root.split - 1)
        visible: opacity > 0
      }

      ThemePicker {
        id: picker
        anchors.fill: parent
        opacity: root.viaThemes ? Math.max(0, (root.split - 0.7) / 0.3) : 0
        visible: opacity > 0
      }

      NoticeContent {
        id: notice
        anchors.centerIn: parent
        opacity: Osd.kind === "notice" && !root.viaThemes ? Math.max(0, 2 * root.split - 1) : 0
        visible: opacity > 0
      }
    }

    // left circle
    Item {
      id: leftCircle
      x: root.pad
      y: root.pad + root.h / 2 * root.hide
      width: root.side
      height: root.h * (1 - root.hide)

      Workspaces {
        output: root.screen.name
        opacity: Math.max(0, 1 - 3 * root.hide)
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
      y: root.pad + root.h / 2 * root.hide
      width: root.side
      height: root.h * (1 - root.hide)

      StatusSplit {
        id: statusArea
        opacity: Math.max(0, 1 - 3 * root.hide)
        anchors.centerIn: parent
      }
    }
  }
}
