import QtQuick
import QtQuick.Effects
import Quickshell

Item {
  id: root
  property string output
  // the unlock copy: no field, no input
  property bool curtain: false
  // 0 = only the bar clock, 1 = the whole lock
  property real t: 1
  // the field only on the focused screen
  readonly property bool main: !curtain && (!Niri.focusedOutput || Niri.focusedOutput === output)

  SystemClock { id: clock; precision: SystemClock.Minutes }

  // wallpaper, blurred and darkened, rendered once
  Image {
    id: wall
    anchors.fill: parent
    source: Themes.current ? "file://" + Themes.current : ""
    sourceSize.width: 960
    fillMode: Image.PreserveAspectCrop
    asynchronous: false
    visible: false
  }
  MultiEffect {
    anchors.fill: parent
    opacity: root.t
    source: wall
    blurEnabled: true
    blur: 1
    blurMax: 64
    brightness: -0.2
    layer.enabled: true
  }

  // centerpiece: clock, date, message, then the field
  Column {
    id: col
    anchors.centerIn: parent
    opacity: Math.max(0, root.t * 2 - 1)
    spacing: 0

    // the clock's place; the clock itself flies
    Item {
      id: slot
      anchors.horizontalCenter: parent.horizontalCenter
      width: big.width
      height: big.height
    }
    Text {
      anchors.horizontalCenter: parent.horizontalCenter
      text: Qt.formatDate(clock.date, "dddd, MMMM d")
      color: Qt.alpha(Theme.fg, 0.7)
      font.family: Theme.font
      font.pixelSize: Theme.fontLarge
      font.weight: Font.Medium
    }
    Text {
      anchors.horizontalCenter: parent.horizontalCenter
      visible: !!Lock.message
      topPadding: 6
      text: Lock.message
      color: Theme.muted
      font.family: Theme.font
      font.pixelSize: Theme.fontSize
    }

    // privacy: only a count
    Text {
      anchors.horizontalCenter: parent.horizontalCenter
      visible: Notifs.waiting.length > 0
      topPadding: 10
      text: Notifs.waiting.length + (Notifs.waiting.length === 1 ? " notification" : " notifications")
      color: Theme.muted
      font.family: Theme.font
      font.pixelSize: Theme.fontLabel
    }
  }

  // the clock: the bar's sans clock grows into the serif one
  Text {
    id: small
    visible: false
    text: big.text
    font.family: Theme.font
    font.features: { "tnum": 1 }
    font.pixelSize: Theme.fontSize
    font.weight: Font.DemiBold
  }
  Item {
    id: fly
    readonly property real s0: big.width > 0 ? small.width / big.width : 1
    width: big.width
    height: big.height
    x: Math.round((root.width - width) / 2)
    y: (1 - root.t) * ((Theme.attached ? 0 : Theme.barMargin) + Theme.barHeight / 2 - height / 2) + root.t * (col.y + slot.y)
    scale: s0 + (1 - s0) * root.t
    Text {
      id: big
      anchors.centerIn: parent
      opacity: Math.min(1, root.t * 1.6)
      text: Qt.formatDateTime(clock.date, "hh:mm")
      color: Qt.alpha(Theme.fg, 0.94)
      font.family: Theme.lockFont
      font.pixelSize: Math.round(root.height * 0.24)
    }
    Text {
      id: bar
      anchors.centerIn: parent
      opacity: Math.max(0, 1 - root.t * 1.6)
      text: big.text
      color: Theme.fg
      font.family: Theme.font
      font.features: { "tnum": 1 }
      // drawn big and scaled down, so it stays sharp
      font.pixelSize: Math.max(1, Math.round(Theme.fontSize / fly.s0))
      font.weight: Font.DemiBold
    }
  }

  // password: the bar's island, only while typing; grows with each dot on the island spring
  Rectangle {
    id: pill
    // a wrong password's dots linger through the shake
    property int ghost: 0
    readonly property int count: Lock.buffer.length || ghost
    readonly property real goal: count ? Math.min(Theme.barHeight + count * 14, root.width - 2 * Theme.barMargin) : 0
    property real w: 0
    property real vel: 0
    property real shake: 0
    property real shakeGoal: 0
    property real shakeVel: 0
    visible: root.main && w > 0.5
    x: Math.round((root.width - w) / 2 + shake)
    y: Theme.barMargin
    width: Math.round(w)
    height: Theme.barHeight
    radius: height / 2
    color: Theme.barBg
    clip: true

    Row {
      id: dots
      anchors.centerIn: parent
      opacity: Lock.checking ? 0.45 : 1
      Behavior on opacity { NumberAnimation { duration: Theme.fast } }
      // fixed dots; each opens its slot smoothly and pushes the others
      Repeater {
        model: root.main ? 128 : 0
        Item {
          required property int index
          readonly property bool on: index < pill.count
          visible: width > 0.01
          width: on ? 14 : 0
          height: 7
          Behavior on width { NumberAnimation { duration: Theme.base; easing.type: Easing.OutCubic } }
          Rectangle {
            anchors.centerIn: parent
            width: 7; height: 7; radius: 3.5
            color: Theme.fg
            scale: parent.on ? 1 : 0
            Behavior on scale { NumberAnimation { duration: Theme.base; easing.type: Easing.OutBack } }
          }
        }
      }
    }

    // width and shake share the island's spring
    FrameAnimation {
      running: root.main && (Math.abs(pill.w - pill.goal) > 0.3 || Math.abs(pill.vel) > 1 || step.running
               || Math.abs(pill.shake - pill.shakeGoal) > 0.1 || Math.abs(pill.shakeVel) > 1)
      onTriggered: {
        const dt = Math.min(frameTime, 1 / 30);
        const k = Theme.stiffness, c = 2 * Theme.damping * Math.sqrt(k);
        for (let n = 0; n < 4; n++) {
          pill.vel += (k * (pill.goal - pill.w) - c * pill.vel) * dt / 4;
          pill.w += pill.vel * dt / 4;
          if (pill.w <= 0 && pill.vel < 0) {
            pill.w = 0;
            pill.vel = 0;
          }
          pill.shakeVel += (k * (pill.shakeGoal - pill.shake) - c * pill.shakeVel) * dt / 4;
          pill.shake += pill.shakeVel * dt / 4;
        }
      }
    }

    // wrong password: a short shake, then it empties
    property var steps: []
    Timer {
      id: step
      interval: 60
      repeat: true
      onTriggered: {
        if (pill.steps.length) {
          pill.shakeGoal = pill.steps[0];
          pill.steps = pill.steps.slice(1);
        } else {
          stop();
          pill.ghost = 0;
        }
      }
    }
    Connections {
      target: Lock
      function onFailed(dots) {
        if (!root.main)
          return;
        pill.ghost = dots;
        pill.steps = [-14, 11, -7, 4, 0];
        step.restart();
      }
    }
  }

  focus: !curtain
  Keys.onPressed: e => {
    e.accepted = true;
    if (curtain || Lock.checking)
      return;
    if (e.key === Qt.Key_Return || e.key === Qt.Key_Enter)
      Lock.submit();
    else if (e.key === Qt.Key_Escape)
      Lock.buffer = "";
    else if (e.key === Qt.Key_Backspace)
      Lock.buffer = Lock.buffer.slice(0, -1);
    else if (e.text.length === 1 && e.text >= " " && !(e.modifiers & (Qt.ControlModifier | Qt.AltModifier)) && Lock.buffer.length < 128)
      Lock.buffer += e.text;
  }
}
