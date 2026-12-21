import QtQuick

// timer: ruler, start, big time
Item {
  id: root
  readonly property int pad: 22
  readonly property int step: 7
  implicitWidth: 2 * pad + 60 * step + 1
  implicitHeight: 196

  // typed digits fill from the right (h h m m s s)
  property string digits: ""
  readonly property int typed: {
    const d = digits.padStart(6, "0");
    return Math.min(99 * 3600 + 59 * 60 + 59, +d.slice(0, 2) * 3600 + +d.slice(2, 4) * 60 + +d.slice(4, 6));
  }
  readonly property int shown: Countdown.active ? Countdown.left : typed
  readonly property real minutes: shown / 60

  function setMinutes(m) {
    const n = Math.max(0, Math.min(60, Math.round(m)));
    digits = n ? String(n * 100) : "";
  }
  function go() {
    if (Countdown.active)
      Countdown.toggle();
    else if (typed > 0)
      Countdown.start(typed);
  }

  focus: true
  Keys.onEscapePressed: Shell.close("timer")
  Keys.onPressed: e => {
    if (Countdown.active) {
      if (e.key === Qt.Key_Space || e.key === Qt.Key_Return || e.key === Qt.Key_Enter)
        Countdown.toggle();
      return;
    }
    if (e.text >= "0" && e.text <= "9" && e.text.length === 1)
      digits = (digits + e.text).replace(/^0+/, "").slice(-6);
    else if (e.key === Qt.Key_Backspace)
      digits = digits.slice(0, -1);
    else if (e.key === Qt.Key_Return || e.key === Qt.Key_Enter || e.key === Qt.Key_Space)
      go();
  }

  component Label: Text {
    color: Theme.fg
    font.family: Theme.font
    font.pixelSize: Theme.fontMedium
    font.weight: Font.DemiBold
    font.features: { "tnum": 1 }
  }

  // ruler labels
  Repeater {
    model: 7
    Label {
      required property int index
      x: root.pad + index * 10 * root.step - width / 2
      y: root.pad
      text: index * 10
      font.pixelSize: Theme.fontLabel
      color: index * 10 <= root.minutes && root.shown > 0 ? Theme.fg : Theme.occupied
    }
  }

  // ruler
  Item {
    id: ruler
    x: root.pad
    y: root.pad + 24
    width: 60 * root.step + 1
    height: 40
    Repeater {
      model: 61
      Rectangle {
        required property int index
        x: index * root.step
        width: 2
        radius: 1
        height: index % 5 ? 26 : 36
        anchors.bottom: parent.bottom
        color: index <= root.minutes && root.shown > 0 ? Theme.accent : Theme.dim
        Behavior on color { enabled: root.visible; ColorAnimation { duration: Theme.quick } }
      }
    }
    MouseArea {
      anchors.fill: parent
      enabled: !Countdown.active
      cursorShape: enabled ? Qt.PointingHandCursor : Qt.ArrowCursor
      onPressed: e => root.setMinutes(e.x / root.step)
      onPositionChanged: e => { if (pressed) root.setMinutes(e.x / root.step); }
      onWheel: e => root.setMinutes(Math.round(root.minutes) + (e.angleDelta.y > 0 ? 1 : -1))
    }
  }
  // caret
  Text {
    x: root.pad + Math.min(60, root.minutes) * root.step + 1 - width / 2
    y: ruler.y + ruler.height + 2
    text: "▲"
    color: Theme.accent
    font.pixelSize: 9
    opacity: root.shown > 0 ? 1 : 0
    Behavior on x { enabled: root.visible; NumberAnimation { duration: Theme.fast; easing.type: Easing.OutCubic } }
  }

  // pill button
  component Button: Rectangle {
    id: btn
    property string label
    property bool strong: false
    signal clicked()
    width: text.implicitWidth + 36
    height: 40
    radius: 20
    color: strong ? Qt.alpha(Theme.accent, 0.16) : "transparent"
    border.width: strong ? 0 : 1
    border.color: Theme.dim
    Hover { radius: btn.radius; on: area.containsMouse }
    Label {
      id: text
      anchors.centerIn: parent
      text: btn.label
      color: btn.strong ? Theme.accent : Theme.fg
    }
    MouseArea {
      id: area
      anchors.fill: parent
      hoverEnabled: true
      cursorShape: Qt.PointingHandCursor
      onClicked: btn.clicked()
    }
  }

  // controls
  Row {
    x: root.pad
    anchors.bottom: parent.bottom
    anchors.bottomMargin: root.pad + 4
    spacing: 10
    // back to the hub
    Rectangle {
      visible: Shell.back === "hub"
      anchors.verticalCenter: parent.verticalCenter
      width: 34; height: 34; radius: 17
      color: "transparent"
      border.width: 1
      border.color: Theme.dim
      Hover { radius: 17; on: backArea.containsMouse }
      Glyph { anchors.centerIn: parent; name: "chevron"; rotation: 180 }
      MouseArea {
        id: backArea
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: Shell.close("timer")
      }
    }
    Button {
      strong: true
      enabled: Countdown.active || root.typed > 0
      opacity: enabled ? 1 : 0.4
      label: !Countdown.active ? "Start Timer" : Countdown.paused ? "Resume" : "Pause"
      onClicked: root.go()
    }
    Button {
      visible: Countdown.active || root.digits !== ""
      label: "Reset"
      onClicked: {
        Countdown.cancel();
        root.digits = "";
      }
    }
  }

  // time
  Label {
    anchors.right: parent.right
    anchors.rightMargin: root.pad
    anchors.bottom: parent.bottom
    anchors.bottomMargin: root.pad - 8
    text: Countdown.format(root.shown)
    color: root.shown === 0 ? Theme.occupied : Countdown.paused ? Theme.muted : Theme.accent
    Behavior on color { enabled: root.visible; ColorAnimation { duration: Theme.fast } }
    font.pixelSize: root.shown >= 3600 ? 40 : 56
    font.weight: Font.Bold
  }
}
