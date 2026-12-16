import QtQuick
import Quickshell

Item {
  id: root

  readonly property int headerH: 58
  implicitWidth: 440
  implicitHeight: headerH + (Notifs.history.length ? Math.min(list.contentHeight, 420) : 52) + 14

  focus: true
  Keys.onEscapePressed: Shell.close("history")

  // clear all: visible rows slide out, bottom first
  property bool clearing: false
  property int firstRow: 0
  property int lastRow: 0
  readonly property int stagger: 50

  function clearAll() {
    if (clearing)
      return;
    firstRow = Math.max(0, list.indexAt(10, list.contentY + 1));
    lastRow = list.indexAt(10, list.contentY + list.height - 1);
    if (lastRow < 0)
      lastRow = list.count - 1;
    clearing = true;
    done.interval = (lastRow - firstRow) * stagger + Theme.base + 20;
    done.restart();
  }

  Timer {
    id: done
    onTriggered: {
      Notifs.clear();
      root.clearing = false;
    }
  }

  // header
  Text {
    x: 22
    y: 18
    text: "Notifications"
    color: Theme.fg
    font.family: Theme.font
    font.pixelSize: 15
    font.weight: Font.DemiBold
  }

  Rectangle {
    visible: Notifs.history.length > 0
    anchors.right: parent.right
    // leaves the top-right corner to the badge
    anchors.rightMargin: 42
    y: 14
    width: clearText.implicitWidth + 20
    height: 26
    radius: 13
    color: Qt.alpha(Theme.fg, clearArea.containsMouse ? 0.14 : 0.07)
    Behavior on color { ColorAnimation { duration: Theme.quick } }

    Text {
      id: clearText
      anchors.centerIn: parent
      text: "Clear all"
      color: clearArea.containsMouse ? Theme.fg : Theme.muted
      font.family: Theme.font
      font.pixelSize: 12
      font.weight: Font.DemiBold
    }

    MouseArea {
      id: clearArea
      anchors.fill: parent
      hoverEnabled: true
      onClicked: root.clearAll()
    }
  }

  Text {
    visible: Notifs.history.length === 0
    anchors.horizontalCenter: parent.horizontalCenter
    y: root.headerH + 14
    text: "No notifications"
    color: Theme.occupied
    font.family: Theme.font
    font.pixelSize: 13
  }

  // spring at the edges: the rows slide past the end and settle back
  property real kick: 0
  SequentialAnimation {
    id: kickAnim
    property real dir: 1
    NumberAnimation { target: root; property: "kick"; to: kickAnim.dir; duration: Theme.quick; easing.type: Easing.OutQuad }
    NumberAnimation { target: root; property: "kick"; to: 0; duration: 450; easing.type: Easing.OutCubic }
  }
  function bump(dir) {
    if (kickAnim.running)
      return;
    kickAnim.dir = dir;
    kickAnim.restart();
  }

  ListView {
    id: list
    x: 10
    y: root.headerH
    width: parent.width - 20
    height: parent.height - y - 14
    clip: true
    spacing: 2
    boundsBehavior: Flickable.DragAndOvershootBounds
    rebound: Transition {
      NumberAnimation { properties: "x,y"; duration: 450; easing.type: Easing.OutCubic }
    }
    model: Notifs.history

    Translate {
      id: shift
      y: root.kick * 28
    }
    Component.onCompleted: contentItem.transform = [shift]

    WheelHandler {
      target: null
      blocking: false
      onWheel: e => {
        if (e.angleDelta.y > 0 && list.atYBeginning)
          root.bump(1);
        else if (e.angleDelta.y < 0 && list.atYEnd)
          root.bump(-1);
      }
    }

    delegate: Item {
      id: row
      required property var modelData
      required property int index
      readonly property var n: modelData
      readonly property bool critical: Notifs.isCritical(n)
      readonly property string iconSource: Notifs.iconFor(n)
      width: ListView.view.width
      height: Math.max(tile.height, lines.height) + 16

      property real out: 0
      opacity: 1 - out
      transform: Translate { x: row.out * 80 }

      SequentialAnimation {
        running: root.clearing
        PauseAnimation { duration: Math.max(0, root.lastRow - row.index) * root.stagger }
        NumberAnimation { target: row; property: "out"; to: 1; duration: Theme.base; easing.type: Easing.InCubic }
      }

      HoverHandler { id: hover }

      Rectangle {
        anchors.fill: parent
        radius: 12
        color: Qt.alpha(Theme.fg, hover.hovered ? 0.06 : 0)
        Behavior on color { ColorAnimation { duration: Theme.quick } }
      }

      // icon
      Rectangle {
        id: tile
        x: 12
        y: 8
        width: 36
        height: 36
        radius: 9
        color: row.critical ? Qt.alpha(Theme.danger, 0.18) : Theme.dim

        Image {
          visible: row.iconSource !== ""
          anchors.centerIn: parent
          width: 22
          height: 22
          source: row.iconSource
          sourceSize: Qt.size(44, 44)
          smooth: true
          mipmap: true
        }

        Text {
          visible: row.iconSource === ""
          anchors.centerIn: parent
          text: (row.n.appName || "").charAt(0).toUpperCase()
          color: row.critical ? Theme.danger : Theme.occupied
          font.family: Theme.font
          font.pixelSize: 15
          font.weight: Font.DemiBold
        }
      }

      Column {
        id: lines
        x: tile.x + tile.width + 12
        y: 8 + Math.max(0, (tile.height - height) / 2)
        width: row.width - x - 52
        spacing: 2

        Text {
          id: summary
          width: parent.width
          text: row.n.summary ?? ""
          textFormat: Text.PlainText
          color: row.critical ? Theme.danger : Theme.fg
          elide: Text.ElideRight
          font.family: Theme.font
          font.pixelSize: 14
          font.weight: Font.DemiBold
        }
        Text {
          visible: text !== ""
          width: parent.width
          text: row.n.body ?? ""
          textFormat: Text.PlainText
          color: Theme.muted
          wrapMode: Text.Wrap
          font.family: Theme.font
          font.pixelSize: 13
        }
      }

      // time, or x on hover
      Text {
        anchors.right: parent.right
        anchors.rightMargin: 14
        anchors.baseline: lines.top
        anchors.baselineOffset: summary.baselineOffset
        opacity: hover.hovered ? 0 : 1
        Behavior on opacity { NumberAnimation { duration: Theme.fast; easing.type: Easing.OutCubic } }
        text: Notifs.time(row.n)
        color: Theme.occupied
        font.family: Theme.font
        font.features: { "tnum": 1 }
        font.pixelSize: 11
      }

      Rectangle {
        anchors.right: parent.right
        anchors.rightMargin: 12
        y: lines.y + summary.height / 2 - height / 2
        width: 20
        height: 20
        radius: 10
        opacity: hover.hovered ? 1 : 0
        visible: opacity > 0
        color: xArea.containsMouse ? Qt.alpha(Theme.fg, 0.16) : Qt.alpha(Theme.fg, 0.08)
        Behavior on opacity { NumberAnimation { duration: Theme.fast; easing.type: Easing.OutCubic } }

        XMark { anchors.centerIn: parent }

        MouseArea {
          id: xArea
          anchors.fill: parent
          hoverEnabled: true
          onClicked: row.n.dismiss()
        }
      }
    }
  }
}
