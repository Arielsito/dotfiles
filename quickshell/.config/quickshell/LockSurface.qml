import QtQuick
import QtQuick.Effects
import Quickshell

Item {
  id: root
  property string output
  // the field only on the focused screen
  readonly property bool main: !Niri.focusedOutput || Niri.focusedOutput === output

  SystemClock { id: clock; precision: SystemClock.Minutes }

  // wallpaper, blurred and darkened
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
  }

  // content: fades in, slides up on unlock
  Item {
    id: content
    width: parent.width
    height: parent.height
    y: Lock.leaving ? -parent.height * 0.08 : 0
    opacity: Lock.leaving ? 0 : 1
    Behavior on y { NumberAnimation { duration: Theme.morph; easing.type: Easing.InCubic } }
    Behavior on opacity { NumberAnimation { duration: Theme.morph; easing.type: Easing.InCubic } }

    Column {
      anchors.horizontalCenter: parent.horizontalCenter
      y: Math.round(parent.height * 0.16)
      spacing: 4
      Text {
        anchors.horizontalCenter: parent.horizontalCenter
        text: Qt.formatDateTime(clock.date, "hh:mm")
        color: Qt.alpha(Theme.fg, 0.92)
        font.family: Theme.lockFont
        font.pixelSize: 150
      }
      Text {
        anchors.horizontalCenter: parent.horizontalCenter
        text: Qt.formatDate(clock.date, "dddd, MMMM d")
        color: Qt.alpha(Theme.fg, 0.75)
        font.family: Theme.font
        font.pixelSize: Theme.fontTitle
        font.weight: Font.Medium
      }
      Text {
        anchors.horizontalCenter: parent.horizontalCenter
        visible: !!Lock.message
        topPadding: 8
        text: Lock.message
        color: Theme.muted
        font.family: Theme.font
        font.pixelSize: Theme.fontSize
      }
    }

    // password pill
    Column {
      anchors.horizontalCenter: parent.horizontalCenter
      y: Math.round(parent.height * 0.72)
      spacing: 12
      visible: root.main

      Rectangle {
        id: pill
        anchors.horizontalCenter: parent.horizontalCenter
        // shake on a wrong password
        property real shake: 0
        transform: Translate { x: pill.shake }
        width: Math.max(180, dots.width + 40)
        height: 40
        radius: 20
        color: Theme.barBg
        border.width: 1
        border.color: Lock.checking ? Qt.alpha(Theme.accent, 0.6) : Theme.dim
        Behavior on width { NumberAnimation { duration: Theme.fast; easing.type: Easing.OutCubic } }
        Behavior on border.color { ColorAnimation { duration: Theme.fast } }

        Text {
          anchors.centerIn: parent
          opacity: Lock.buffer ? 0 : 1
          Behavior on opacity { NumberAnimation { duration: Theme.fast } }
          text: "Password"
          color: Theme.muted
          font.family: Theme.font
          font.pixelSize: Theme.fontSize
        }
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

        // spring kick: same stiffness as the island, light damping so it wobbles
        property real vel: 0
        FrameAnimation {
          id: wobble
          onTriggered: {
            const dt = Math.min(frameTime, 1 / 30);
            const k = Theme.stiffness, c = 2 * 0.18 * Math.sqrt(k);
            pill.vel += (-k * pill.shake - c * pill.vel) * dt;
            pill.shake += pill.vel * dt;
            if (Math.abs(pill.shake) < 0.2 && Math.abs(pill.vel) < 4) {
              pill.shake = 0;
              pill.vel = 0;
              stop();
            }
          }
        }
        Connections {
          target: Lock
          function onFailed() {
            pill.vel = 900;
            wobble.restart();
          }
        }
      }

      Text {
        anchors.horizontalCenter: parent.horizontalCenter
        visible: Notifs.waiting.length > 0
        text: Notifs.waiting.length + (Notifs.waiting.length === 1 ? " notification" : " notifications")
        color: Theme.muted
        font.family: Theme.font
        font.pixelSize: Theme.fontLabel
      }
    }
  }

  focus: true
  Keys.onPressed: e => {
    if (Lock.checking || Lock.leaving)
      return;
    if (e.key === Qt.Key_Return || e.key === Qt.Key_Enter)
      Lock.submit();
    else if (e.key === Qt.Key_Escape)
      Lock.buffer = "";
    else if (e.key === Qt.Key_Backspace)
      Lock.buffer = Lock.buffer.slice(0, -1);
    else if (e.text && !(e.modifiers & Qt.ControlModifier))
      Lock.buffer += e.text;
    e.accepted = true;
  }
}
