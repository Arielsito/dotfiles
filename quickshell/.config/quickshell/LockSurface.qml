import QtQuick
import QtQuick.Effects
import Quickshell

Item {
  id: root
  property string output
  // the unlock copy: no field, no input
  property bool curtain: false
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
    source: wall
    blurEnabled: true
    blur: 1
    blurMax: 64
    brightness: -0.35
    layer.enabled: true
  }

  // centerpiece: clock, date, message, then the field
  Column {
    anchors.centerIn: parent
    spacing: 0

    Text {
      anchors.horizontalCenter: parent.horizontalCenter
      text: Qt.formatDateTime(clock.date, "hh:mm")
      color: Qt.alpha(Theme.fg, 0.94)
      font.family: Theme.lockFont
      font.pixelSize: Math.round(root.height * 0.24)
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

    Item { width: 1; height: 44 }

    // password pill, island style
    Rectangle {
      id: pill
      anchors.horizontalCenter: parent.horizontalCenter
      opacity: root.main ? 1 : 0
      property real shake: 0
      transform: Translate { x: pill.shake }
      width: Math.max(120, dots.width + 36)
      height: 36
      radius: 18
      color: Theme.barBg
      border.width: 1
      border.color: pill.wrong ? Theme.rec : Lock.checking ? Qt.alpha(Theme.accent, 0.6) : Theme.dim
      Behavior on width { NumberAnimation { duration: Theme.fast; easing.type: Easing.OutCubic } }
      Behavior on border.color { ColorAnimation { duration: Theme.fast } }

      Row {
        id: dots
        anchors.centerIn: parent
        spacing: 7
        Repeater {
          model: Lock.buffer.length
          Rectangle {
            width: 7; height: 7; radius: 3.5
            color: Theme.fg
            scale: 0
            Component.onCompleted: scale = 1
            Behavior on scale { NumberAnimation { duration: Theme.fast; easing.type: Easing.OutBack } }
          }
        }
      }

      // wrong password: a short shake, each step eased by the island's spring
      property bool wrong: false
      property var steps: []
      property real goal: 0
      property real vel: 0
      Timer {
        id: step
        interval: 60
        repeat: true
        onTriggered: {
          if (pill.steps.length) {
            pill.goal = pill.steps[0];
            pill.steps = pill.steps.slice(1);
          } else {
            stop();
            pill.wrong = false;
          }
        }
      }
      FrameAnimation {
        id: spring
        running: step.running || Math.abs(pill.shake - pill.goal) > 0.1 || Math.abs(pill.vel) > 1
        onTriggered: {
          const dt = Math.min(frameTime, 1 / 30);
          const k = Theme.stiffness, c = 2 * Theme.damping * Math.sqrt(k);
          for (let n = 0; n < 4; n++) {
            pill.vel += (k * (pill.goal - pill.shake) - c * pill.vel) * dt / 4;
            pill.shake += pill.vel * dt / 4;
          }
        }
      }
      Connections {
        target: Lock
        function onFailed() {
          pill.wrong = true;
          pill.steps = [-14, 11, -7, 4, 0];
          step.restart();
        }
      }
    }

    Item { width: 1; height: 12 }

    // privacy: only a count
    Text {
      anchors.horizontalCenter: parent.horizontalCenter
      opacity: root.main && Notifs.waiting.length > 0 ? 1 : 0
      text: Notifs.waiting.length + (Notifs.waiting.length === 1 ? " notification" : " notifications")
      color: Theme.muted
      font.family: Theme.font
      font.pixelSize: Theme.fontLabel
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
