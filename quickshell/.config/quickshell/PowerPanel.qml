import QtQuick
import Quickshell
import Quickshell.Io
import QtQuick.Shapes

// power menu: circles; the risky ones need a hold
Item {
  id: root
  readonly property int pad: 22
  readonly property int size: 56
  readonly property int gap: 14
  implicitWidth: 2 * pad + row.width
  implicitHeight: 2 * pad + size + 16 + caption.height

  readonly property var actions: [
    { icon: "lock", name: "Lock", lock: true },
    { icon: "moon", name: "Suspend", cmd: ["systemctl", "suspend"] },
    { icon: "snow", name: "Hibernate", cmd: ["systemctl", "hibernate"], hidden: !Control.canHibernate },
    { icon: "logout", name: "Log out", cmd: ["niri", "msg", "action", "quit", "--skip-confirmation"], hold: true },
    { icon: "reboot", name: "Reboot", cmd: ["systemctl", "reboot"], hold: true, danger: true },
    { icon: "power", name: "Power off", cmd: ["systemctl", "poweroff"], hold: true, danger: true }
  ].filter(a => !a.hidden)

  property int sel: -1
  property int held: -1
  readonly property var shown: actions[held >= 0 ? held : sel] ?? null

  function run(i) {
    Shell.close("power", true);
    if (actions[i].lock)
      Lock.lock();
    else
      Quickshell.execDetached(actions[i].cmd);
  }
  function press(i) {
    if (actions[i].hold)
      held = i;
    else
      run(i);
  }

  // a hold never survives closing or losing focus
  onVisibleChanged: {
    sel = -1;
    held = -1;
    if (visible)
      up.reload();
  }
  onActiveFocusChanged: if (!activeFocus) held = -1

  focus: true
  Keys.onEscapePressed: {
    held = -1;
    Shell.close("power");
  }
  Keys.onPressed: e => {
    if (e.isAutoRepeat)
      return;
    // moving lets go of a hold
    if (e.key === Qt.Key_Left || e.key === Qt.Key_H) {
      held = -1;
      sel = Math.max(0, sel - 1);
    } else if (e.key === Qt.Key_Right || e.key === Qt.Key_L) {
      held = -1;
      sel = Math.min(actions.length - 1, sel + 1);
    }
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
    Repeater {
      model: root.actions
      Item {
        id: btn
        required property var modelData
        required property int index
        readonly property bool holding: root.held === index
        readonly property color tint: modelData.danger ? Theme.rec : Theme.accent
        readonly property bool lit: area.containsMouse || root.sel === index
        width: root.size
        height: root.size

        // hold progress
        property real p: 0
        onHoldingChanged: holding ? (empty.stop(), fill.restart()) : (fill.stop(), empty.restart())
        NumberAnimation { id: fill; target: btn; property: "p"; to: 1; duration: Theme.hold; onFinished: if (btn.holding && root.visible) root.run(btn.index) }
        NumberAnimation { id: empty; target: btn; property: "p"; to: 0; duration: Theme.fast; easing.type: Easing.OutCubic }

        // faint tint on hover
        Rectangle {
          anchors.fill: parent
          radius: width / 2
          color: btn.lit ? Qt.alpha(btn.tint, 0.14) : "transparent"
          border.width: 1
          border.color: btn.lit ? Qt.alpha(btn.tint, 0.6) : Theme.dim
          Behavior on color { enabled: root.visible; ColorAnimation { duration: Theme.fast } }
          Behavior on border.color { enabled: root.visible; ColorAnimation { duration: Theme.fast } }
        }
        Glyph {
          anchors.centerIn: parent
          name: btn.modelData.icon
          color: btn.lit || btn.p > 0 ? btn.tint : Theme.fg
          Behavior on color { enabled: root.visible; ColorAnimation { duration: Theme.fast } }
        }
        // hold: a ring draws around
        Shape {
          anchors.fill: parent
          visible: btn.p > 0
          preferredRendererType: Shape.CurveRenderer
          ShapePath {
            strokeColor: btn.tint
            strokeWidth: 2.5
            fillColor: "transparent"
            capStyle: ShapePath.RoundCap
            PathAngleArc {
              centerX: root.size / 2
              centerY: root.size / 2
              radiusX: root.size / 2 - 1.25
              radiusY: root.size / 2 - 1.25
              startAngle: -90
              sweepAngle: 360 * btn.p
            }
          }
        }
        MouseArea {
          id: area
          anchors.fill: parent
          hoverEnabled: true
          cursorShape: Qt.PointingHandCursor
          onEntered: root.sel = btn.index
          onExited: if (root.sel === btn.index) root.sel = -1
          onPressed: root.press(btn.index)
          onReleased: root.held = -1
          onCanceled: root.held = -1
          // dragging off cancels
          onContainsMouseChanged: if (!containsMouse && root.held === btn.index) root.held = -1
        }
      }
    }
  }

  // caption: fades out, swaps, slides back in
  readonly property string label: !shown ? uptime : held >= 0 ? "Hold to " + shown.name.toLowerCase() : shown.name
  // idle caption: time since boot
  property string uptime: ""
  FileView {
    id: up
    path: "/proc/uptime"
    onLoaded: {
      const m = Math.floor(parseFloat(text()) / 60);
      root.uptime = "Up " + (m >= 60 ? Math.floor(m / 60) + " h " : "") + m % 60 + " min";
    }
  }
  onLabelChanged: swap.restart()
  SequentialAnimation {
    id: swap
    NumberAnimation { target: caption; property: "opacity"; to: 0; duration: Theme.quick / 2 }
    ScriptAction { script: caption.text = root.label || " " }
    ParallelAnimation {
      NumberAnimation { target: caption; property: "opacity"; to: root.label ? 1 : 0; duration: Theme.quick; easing.type: Easing.OutCubic }
      NumberAnimation { target: caption; property: "shift"; from: 4; to: 0; duration: Theme.quick; easing.type: Easing.OutCubic }
    }
  }
  Text {
    id: caption
    property real shift: 0
    anchors.horizontalCenter: parent.horizontalCenter
    y: row.y + root.size + 16 + shift
    text: " "
    opacity: 0
    // held: the button's color
    color: root.held < 0 ? Theme.muted : root.shown?.danger ? Theme.rec : Theme.accent
    Behavior on color { ColorAnimation { duration: Theme.quick } }
    font.family: Theme.font
    font.pixelSize: Theme.fontLabel
    font.weight: Font.Medium
  }
}
