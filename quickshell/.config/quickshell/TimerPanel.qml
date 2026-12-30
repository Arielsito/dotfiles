import QtQuick

// timer: ruler, start, big time
Item {
  id: root
  readonly property int pad: 22
  readonly property real step: 6.8
  // widens only when the time doesn't fit
  implicitWidth: Math.round(2 * pad + Math.max(50 * step, controls.width + 16 + time.implicitWidth * timeScale))
  // smaller past one hour
  readonly property real timeScale: shown >= 3600 ? 0.75 : 1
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
    const n = Math.max(0, Math.min(5999, Math.round(m)));
    digits = n ? String(Math.floor(n / 60) * 10000 + n % 60 * 100) : "";
  }
  function reset() {
    Countdown.cancel();
    digits = "";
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
      else if (e.key === Qt.Key_Backspace || e.key === Qt.Key_Delete || e.key === Qt.Key_R)
        root.reset();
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

  // dial
  property real pos: minutes
  Behavior on pos { enabled: root.visible && !drag.pressed; NumberAnimation { duration: Theme.base; easing.type: Easing.OutCubic } }
  function fade(off) { return Math.max(0, 1 - Math.pow(Math.abs(off) / 25, 1.6)); }

  Item {
    id: ruler
    x: Math.round((root.width - width) / 2)
    y: root.pad
    width: 50 * root.step
    height: 66
    Repeater {
      model: 51
      Item {
        id: tick
        required property int index
        // stable minute per tick
        readonly property int base: Math.round(root.pos) - 25
        readonly property int m: base + ((index - base) % 51 + 51) % 51
        // no fades on a wrapped tick
        readonly property bool eased: root.visible && Math.abs(off) < 20
        readonly property real off: m - root.pos
        readonly property bool here: m === Math.round(root.pos) && root.shown > 0
        // 0 to the 99:59:59 cap
        visible: m >= 0 && m <= 6000 && opacity > 0
        opacity: root.fade(off)
        x: ruler.width / 2 + off * root.step - 1
        width: 2
        height: ruler.height
        Text {
          visible: parent.m % 10 === 0
          anchors.horizontalCenter: parent.horizontalCenter
          text: parent.m
          color: parent.m <= root.pos + 0.5 && root.shown > 0 ? Theme.fg : Theme.occupied
          Behavior on color { enabled: tick.eased; ColorAnimation { duration: Theme.base } }
          font.family: Theme.font
          font.pixelSize: Theme.fontLabel
          font.weight: Font.DemiBold
          font.features: { "tnum": 1 }
        }
        Rectangle {
          anchors.bottom: parent.bottom
          width: 2
          radius: 1
          height: parent.here ? 40 : parent.m % 5 ? 20 : 26
          color: parent.here || parent.m <= root.pos + 0.5 && root.shown > 0 ? (Countdown.paused ? Theme.muted : Theme.accent) : Theme.dim
          Behavior on color { enabled: tick.eased; ColorAnimation { duration: Theme.base } }
          Behavior on height { enabled: tick.eased; NumberAnimation { duration: Theme.base; easing.type: Easing.OutCubic } }
        }
      }
    }
    // drag / wheel
    MouseArea {
      id: drag
      anchors.fill: parent
      enabled: !Countdown.active
      cursorShape: enabled ? Qt.SizeHorCursor : Qt.ArrowCursor
      property real startX
      property real startPos
      onPressed: e => { startX = e.x; startPos = root.pos; }
      onPositionChanged: e => {
        root.pos = Math.max(0, Math.min(5999, startPos - (e.x - startX) / root.step));
        root.setMinutes(root.pos);
      }
      onPressedChanged: if (!pressed) root.pos = Qt.binding(() => root.minutes)
      // a notch is 120: a touchpad sends many small ones
      property real acc: 0
      onWheel: e => {
        acc += e.angleDelta.y;
        while (Math.abs(acc) >= 120) {
          root.setMinutes(Math.round(root.minutes) + (acc > 0 ? 1 : -1));
          acc -= acc > 0 ? 120 : -120;
        }
      }
    }
  }

  // caret under the selected tick
  Text {
    x: ruler.x + ruler.width / 2 + (Math.round(root.pos) - root.pos) * root.step - width / 2
    y: ruler.y + ruler.height + 4
    text: "▲"
    color: Countdown.paused ? Theme.muted : Theme.accent
    Behavior on color { enabled: root.visible; ColorAnimation { duration: Theme.fast } }
    font.pixelSize: 9
    opacity: root.shown > 0 ? 1 : 0
    Behavior on opacity { enabled: root.visible; NumberAnimation { duration: Theme.fast } }
  }

  // pill button
  component Button: Rectangle {
    id: btn
    property string label
    property bool strong: false
    // 1: a round icon button, the label faded out
    property real iconT: 0
    signal clicked()
    width: (text.implicitWidth + 30) * (1 - iconT) + height * iconT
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
      // gone by halfway, while it still fits the shrinking pill
      opacity: Math.max(0, 1 - 2 * btn.iconT)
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
    id: controls
    x: root.pad
    anchors.bottom: parent.bottom
    anchors.bottomMargin: root.pad + 4
    spacing: 8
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
      Behavior on opacity { enabled: root.visible; NumberAnimation { duration: Theme.fast } }
      label: "Start Timer"
      // running: play/pause icons, as in the hub
      iconT: Countdown.active ? 1 : 0
      Behavior on iconT { enabled: root.visible; NumberAnimation { duration: Theme.base; easing.type: Easing.OutCubic } }
      property real p: Countdown.paused ? 0 : 1
      Behavior on p { enabled: root.visible; NumberAnimation { duration: Theme.base; easing.type: Easing.OutCubic } }
      onClicked: root.go()
      Glyph { anchors.centerIn: parent; name: "pause"; color: Theme.accent; opacity: Math.max(0, 2 * parent.iconT - 1) * parent.p; scale: 0.6 + 0.4 * parent.p }
      Glyph { anchors.centerIn: parent; name: "play"; color: Theme.accent; opacity: Math.max(0, 2 * parent.iconT - 1) * (1 - parent.p); scale: 1 - 0.4 * parent.p }
    }
    Button {
      opacity: Countdown.active ? 1 : 0
      visible: opacity > 0
      Behavior on opacity { enabled: root.visible; NumberAnimation { duration: Theme.fast } }
      label: "Reset"
      onClicked: root.reset()
    }
  }

  // time
  Label {
    id: time
    anchors.right: parent.right
    anchors.rightMargin: root.pad
    anchors.verticalCenter: controls.verticalCenter
    scale: root.timeScale
    transformOrigin: Item.Right
    Behavior on scale { enabled: root.visible; NumberAnimation { duration: Theme.base; easing.type: Easing.OutCubic } }
    text: Countdown.format(root.shown)
    color: root.shown === 0 ? Theme.occupied : Countdown.paused ? Theme.muted : Theme.accent
    Behavior on color { enabled: root.visible; ColorAnimation { duration: Theme.fast } }
    font.pixelSize: 48
    font.weight: Font.DemiBold
  }
}
