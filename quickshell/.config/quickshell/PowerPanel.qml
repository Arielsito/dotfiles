import QtQuick
import Quickshell
import Quickshell.Io

// power menu: circles; the risky ones need a hold
Item {
  id: root
  readonly property int pad: 22
  readonly property int size: 56
  readonly property int gap: 14
  implicitWidth: 2 * pad + row.width
  implicitHeight: 2 * pad + size + 16 + caption.height

  property bool canHibernate: false
  readonly property var actions: [
    { icon: "lock", name: "Lock", cmd: ["sh", "-c", "command -v swaylock >/dev/null && exec swaylock -f || loginctl lock-session"] },
    { icon: "moon", name: "Suspend", cmd: ["systemctl", "suspend"] },
    { icon: "snow", name: "Hibernate", cmd: ["systemctl", "hibernate"], hidden: !canHibernate },
    { icon: "logout", name: "Log out", cmd: ["niri", "msg", "action", "quit", "--skip-confirmation"], hold: true },
    { icon: "reboot", name: "Reboot", cmd: ["systemctl", "reboot"], hold: true },
    { icon: "power", name: "Power off", cmd: ["systemctl", "poweroff"], hold: true }
  ].filter(a => !a.hidden)

  property int sel: -1
  property int held: -1
  readonly property var shown: actions[held >= 0 ? held : sel] ?? null

  function run(i) {
    Shell.close("power", true);
    Quickshell.execDetached(actions[i].cmd);
  }
  function press(i) {
    if (actions[i].hold)
      held = i;
    else
      run(i);
  }

  Process {
    running: true
    command: ["busctl", "call", "org.freedesktop.login1", "/org/freedesktop/login1", "org.freedesktop.login1.Manager", "CanHibernate"]
    stdout: StdioCollector { onStreamFinished: root.canHibernate = text.includes("\"yes\"") }
  }

  onVisibleChanged: if (visible) {
    sel = -1;
    held = -1;
  }

  focus: true
  Keys.onEscapePressed: Shell.close("power")
  Keys.onPressed: e => {
    if (e.isAutoRepeat)
      return;
    if (e.key === Qt.Key_Left || e.key === Qt.Key_H)
      sel = Math.max(0, sel - 1);
    else if (e.key === Qt.Key_Right || e.key === Qt.Key_L)
      sel = Math.min(actions.length - 1, sel + 1);
    else if ((e.key === Qt.Key_Return || e.key === Qt.Key_Enter || e.key === Qt.Key_Space) && sel >= 0)
      press(sel);
  }
  Keys.onReleased: e => {
    if (!e.isAutoRepeat && (e.key === Qt.Key_Return || e.key === Qt.Key_Enter || e.key === Qt.Key_Space))
      held = -1;
  }

  Row {
    id: row
    x: root.pad
    y: root.pad
    spacing: root.gap
    BackButton {
      mode: "power"
      visible: Shell.back === "control"
      anchors.verticalCenter: parent.verticalCenter
    }
    Repeater {
      model: root.actions
      Item {
        id: btn
        required property var modelData
        required property int index
        readonly property bool holding: root.held === index
        width: root.size
        height: root.size

        // hold progress
        property real p: 0
        onHoldingChanged: holding ? fill.restart() : (fill.stop(), empty.restart())
        NumberAnimation { id: fill; target: btn; property: "p"; to: 1; duration: 900; onFinished: root.run(btn.index) }
        NumberAnimation { id: empty; target: btn; property: "p"; to: 0; duration: Theme.fast; easing.type: Easing.OutCubic }

        Rectangle {
          anchors.fill: parent
          radius: width / 2
          color: "transparent"
          border.width: 1
          border.color: btn.modelData.hold && (area.containsMouse || root.sel === btn.index) ? Qt.alpha(Theme.rec, 0.6) : Theme.dim
          Behavior on border.color { ColorAnimation { duration: Theme.fast } }
        }
        Hover { radius: root.size / 2; on: area.containsMouse || root.sel === btn.index }
        Rectangle {
          anchors.centerIn: parent
          width: parent.width
          height: width
          radius: width / 2
          color: Theme.rec
          scale: btn.p
          opacity: btn.p > 0 ? 1 : 0
        }
        Glyph {
          anchors.centerIn: parent
          name: btn.modelData.icon
          color: btn.p > 0.5 ? Theme.barBg : Theme.fg
        }
        MouseArea {
          id: area
          anchors.fill: parent
          hoverEnabled: true
          cursorShape: Qt.PointingHandCursor
          onEntered: root.sel = btn.index
          onPressed: root.press(btn.index)
          onReleased: root.held = -1
          onCanceled: root.held = -1
        }
      }
    }
  }

  Text {
    id: caption
    anchors.horizontalCenter: parent.horizontalCenter
    y: row.y + root.size + 16
    text: !root.shown ? " " : root.shown.hold ? "Hold to " + root.shown.name.toLowerCase() : root.shown.name
    color: root.shown?.hold ? Theme.rec : Theme.muted
    font.family: Theme.font
    font.pixelSize: Theme.fontLabel
    font.weight: Font.Medium
  }
}
