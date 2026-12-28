import QtQuick
import Quickshell

// settings window: sidebar of sections, the section on the right
FloatingWindow {
  id: win
  title: "Settings"
  implicitWidth: 900
  implicitHeight: 620
  minimumSize: Qt.size(900, 620)
  maximumSize: Qt.size(900, 620)
  color: Theme.barBg
  visible: Settings.open
  // closed by niri
  onVisibleChanged: {
    if (!visible) {
      Settings.open = false;
      reset.held = false;
    }
    shown = 0;
    if (visible) {
      enter.restart();
      root.forceActiveFocus();
    }
  }

  readonly property var sections: [
    { icon: "palette", name: "Appearance", sub: "Dark or light, the terminal and the wallpapers.", keys: ["appearance"] },
    { icon: "clock", name: "Bar and Hub", sub: "The clock, the week and the weather.", keys: ["clock", "weather"] },
    { icon: "motion", name: "Motion", sub: "How fast things move, and the bounces.", keys: ["motion"] },
    { icon: "bell", name: "Notifications", sub: "How long they stay, grouping and rules per app.", keys: ["notifications"] },
    { icon: "lock", name: "Power and lock", sub: "When the screen dims, locks, turns off and sleeps.", keys: ["idle"] },
    { icon: "keyboard", name: "Shortcuts", sub: "Your keys, read from niri.", keys: [] },
    { icon: "info", name: "About", sub: "Versions and the dotfiles.", keys: [] }
  ]
  property int sel: 0
  // the page on screen; follows sel after the fade
  property int page: 0
  onSelChanged: {
    reset.held = false;
    swap.restart();
  }

  property real shown: 0
  NumberAnimation { id: enter; target: win; property: "shown"; from: 0; to: 1; duration: Theme.base; easing.type: Easing.OutCubic }

  component Label: Text {
    color: Theme.fg
    font.family: Theme.font
    font.pixelSize: Theme.fontSize
    font.weight: Font.Medium
    elide: Text.ElideRight
  }

  Item {
    id: root
    anchors.fill: parent
    opacity: win.shown
    focus: true
    Keys.onEscapePressed: Settings.open = false
    Keys.onPressed: e => {
      if (e.key === Qt.Key_Up || e.key === Qt.Key_K) {
        win.sel = Math.max(0, win.sel - 1);
        e.accepted = true;
      } else if (e.key === Qt.Key_Down || e.key === Qt.Key_J) {
        win.sel = Math.min(win.sections.length - 1, win.sel + 1);
        e.accepted = true;
      }
    }

    // sidebar
    Item {
      id: side
      x: 14
      y: 14
      width: 230
      height: parent.height - 28

      Label {
        x: 14
        y: 10
        text: "Settings"
        font.pixelSize: Theme.fontTitle
        font.weight: Font.DemiBold
      }

      // active pill, slides between rows
      Rectangle {
        y: list.y + win.sel * (list.rowH + list.spacing)
        width: side.width
        height: list.rowH
        radius: height / 2
        color: Theme.dim
        Behavior on y { NumberAnimation { duration: Theme.base; easing.type: Easing.OutCubic } }
      }

      Column {
        id: list
        readonly property int rowH: 44
        y: 52
        width: side.width
        spacing: 4
        Repeater {
          model: win.sections
          Item {
            id: row
            required property var modelData
            required property int index
            readonly property bool active: win.sel === index
            width: list.width
            height: list.rowH
            Hover { radius: height / 2; on: rowArea.containsMouse && !row.active }
            Rectangle {
              x: 8
              anchors.verticalCenter: parent.verticalCenter
              width: 28
              height: 28
              radius: 14
              color: row.active ? Qt.alpha(Theme.accent, 0.18) : Theme.dim
              Behavior on color { ColorAnimation { duration: Theme.fast } }
              Glyph {
                anchors.centerIn: parent
                scale: 0.8
                name: row.modelData.icon
                color: row.active ? Theme.accent : Theme.fg
                Behavior on color { ColorAnimation { duration: Theme.fast } }
              }
            }
            Label {
              x: 46
              width: parent.width - 56
              anchors.verticalCenter: parent.verticalCenter
              text: row.modelData.name
              color: row.active ? Theme.fg : Theme.muted
              Behavior on color { ColorAnimation { duration: Theme.fast } }
            }
            MouseArea {
              id: rowArea
              anchors.fill: parent
              hoverEnabled: true
              cursorShape: Qt.PointingHandCursor
              onClicked: win.sel = row.index
            }
          }
        }
      }
      // wheel moves through the sections
      WheelHandler {
        acceptedDevices: PointerDevice.Mouse
        onWheel: e => {
          if (e.angleDelta.y !== 0)
            win.sel = Math.max(0, Math.min(win.sections.length - 1, win.sel + (e.angleDelta.y < 0 ? 1 : -1)));
        }
      }
    }

    // page: fades out, swaps, fades in; never moves
    Item {
      id: pageArea
      readonly property var s: win.sections[win.page]
      x: side.x + side.width + 14
      y: 14
      width: parent.width - x - 14
      height: parent.height - 28

      SequentialAnimation {
        id: swap
        NumberAnimation { target: pageArea; property: "opacity"; to: 0; duration: Theme.fast; easing.type: Easing.InCubic }
        ScriptAction { script: win.page = win.sel }
        NumberAnimation { target: pageArea; property: "opacity"; to: 1; duration: Theme.fast; easing.type: Easing.OutCubic }
      }

      // header card
      Rectangle {
        id: card
        width: parent.width
        height: 168
        radius: 24
        color: "transparent"
        border.width: 1
        border.color: Theme.dim

        Rectangle {
          id: big
          anchors.horizontalCenter: parent.horizontalCenter
          y: 24
          width: 56
          height: 56
          radius: 28
          color: Qt.alpha(Theme.accent, 0.14)
          Glyph {
            anchors.centerIn: parent
            scale: 1.3
            name: pageArea.s.icon
            color: Theme.accent
          }
        }
        Label {
          id: title
          anchors.horizontalCenter: parent.horizontalCenter
          y: big.y + big.height + 14
          text: pageArea.s.name
          font.pixelSize: Theme.fontTitle
          font.weight: Font.DemiBold
        }
        Label {
          anchors.horizontalCenter: parent.horizontalCenter
          y: title.y + title.height + 4
          width: Math.min(implicitWidth, parent.width - 40)
          text: pageArea.s.sub
          color: Theme.muted
        }
      }

      // reset: hold to confirm
      Item {
        id: reset
        visible: pageArea.s.keys.length > 0
        anchors.right: parent.right
        y: card.height + 14
        width: resetText.implicitWidth + 32
        height: 34
        activeFocusOnTab: visible
        property bool held: false
        readonly property bool lit: resetArea.containsMouse || activeFocus
        property real p: 0
        onHeldChanged: held ? (empty.stop(), fill.restart()) : (fill.stop(), empty.restart())
        NumberAnimation { id: fill; target: reset; property: "p"; to: 1; duration: Theme.hold; onFinished: if (reset.held && reset.visible && win.visible && win.page === win.sel) { Settings.reset(pageArea.s.keys); reset.held = false; } }
        NumberAnimation { id: empty; target: reset; property: "p"; to: 0; duration: Theme.fast; easing.type: Easing.OutCubic }
        Keys.onPressed: e => {
          if (!e.isAutoRepeat && (e.key === Qt.Key_Space || e.key === Qt.Key_Return || e.key === Qt.Key_Enter)) {
            held = true;
            e.accepted = true;
          }
        }
        Keys.onReleased: e => {
          if (!e.isAutoRepeat && (e.key === Qt.Key_Space || e.key === Qt.Key_Return || e.key === Qt.Key_Enter))
            held = false;
        }
        onActiveFocusChanged: if (!activeFocus) held = false
        // Shortcuts and About have none: focus goes back to the window
        onVisibleChanged: if (!visible) {
          held = false;
          if (activeFocus)
            root.forceActiveFocus();
        }

        Rectangle {
          id: resetBox
          anchors.fill: parent
          radius: height / 2
          color: "transparent"
          border.width: 1
          border.color: reset.lit || reset.p > 0 ? Qt.alpha(Theme.accent, 0.6) : Theme.dim
          Behavior on border.color { ColorAnimation { duration: Theme.fast } }
          // progress: a rounded fill grows from the left, inside the pill
          Rectangle {
            width: parent.height + (parent.width - parent.height) * reset.p
            height: parent.height
            radius: height / 2
            opacity: Math.min(1, reset.p * 4)
            color: Qt.alpha(Theme.accent, 0.18)
          }
        }
        Label {
          id: resetText
          anchors.centerIn: parent
          // hover: says how
          text: "Reset to default"
          opacity: reset.lit ? 0 : 1
          color: Theme.fg
          Behavior on opacity { NumberAnimation { duration: Theme.fast } }
        }
        Label {
          anchors.centerIn: parent
          text: "Hold to reset"
          opacity: reset.lit ? 1 : 0
          color: Theme.accent
          Behavior on opacity { NumberAnimation { duration: Theme.fast } }
        }
        MouseArea {
          id: resetArea
          anchors.fill: parent
          hoverEnabled: true
          cursorShape: Qt.PointingHandCursor
          onPressed: reset.held = true
          onReleased: reset.held = false
          onCanceled: reset.held = false
          // dragged off: no reset
          onContainsMouseChanged: if (!containsMouse && pressed) reset.held = false
        }
      }
    }
  }
}
