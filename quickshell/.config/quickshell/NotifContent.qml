import QtQuick
import Quickshell

Item {
  id: root

  // shown one; kept while the island closes
  property var n: null
  Connections {
    target: Notifs
    function onCurrentChanged() {
      if (!Notifs.current)
        return;
      // still fading out: the swap will pick the newest anyway
      if (swap.running && !swap.swapped)
        return;
      if (root.n && root.opacity > 0.3)
        swap.restart();
      else
        root.n = Notifs.current;
    }
  }

  // old fades out, new fades in
  property real fade: 1
  SequentialAnimation {
    id: swap
    property bool swapped: false
    onStarted: swapped = false
    NumberAnimation { target: root; property: "fade"; to: 0; duration: Theme.fast; easing.type: Easing.InCubic }
    ScriptAction {
      script: {
        root.n = Notifs.current ?? root.n;
        swap.swapped = true;
      }
    }
    NumberAnimation { target: root; property: "fade"; to: 1; duration: Theme.fast; easing.type: Easing.OutCubic }
  }

  // copy of the shown one, so it survives being dismissed mid fade
  property var d: ({ summary: "", body: "", app: "", icon: "", critical: false })
  onNChanged: take()
  function take() {
    if (n)
      d = { summary: n.summary, body: n.body, app: n.appName, icon: Notifs.iconFor(n), critical: Notifs.isCritical(n) };
  }
  Connections {
    target: root.n
    ignoreUnknownSignals: true
    function onSummaryChanged() { root.take(); }
    function onBodyChanged() { root.take(); }
    function onImageChanged() { root.take(); }
  }

  readonly property bool critical: d.critical
  readonly property int maxText: 300
  readonly property string iconSource: d.icon

  // +N, or x on hover
  readonly property real gutterW: 40
  readonly property int padV: 18

  implicitWidth: tile.width + 12 + Math.min(maxText, Math.max(title.implicitWidth, body.implicitWidth)) + gutterW
  implicitHeight: Math.max(tile.height, lines.height) + 2 * padV

  MouseArea {
    anchors.fill: parent
    enabled: Notifs.active
    acceptedButtons: Qt.LeftButton | Qt.MiddleButton
    onClicked: e => e.button === Qt.MiddleButton ? Notifs.dismiss() : Notifs.activate()
  }

  Item {
    anchors.fill: parent
    opacity: root.fade

    // icon
    Rectangle {
      id: tile
      width: 36
      height: 36
      y: root.padV
      radius: 9
      color: root.critical ? Qt.alpha(Theme.danger, 0.18) : Theme.dim

      Image {
        visible: root.iconSource !== ""
        anchors.centerIn: parent
        width: 22
        height: 22
        source: root.iconSource
        sourceSize: Qt.size(44, 44)
        smooth: true
        mipmap: true
      }

      Text {
        visible: root.iconSource === ""
        anchors.centerIn: parent
        text: root.d.app.charAt(0).toUpperCase()
        color: root.critical ? Theme.danger : Theme.occupied
        font.family: Theme.font
        font.pixelSize: 15
        font.weight: Font.DemiBold
      }
    }

    Column {
      id: lines
      x: tile.width + 12
      y: root.padV + Math.max(0, (tile.height - height) / 2)
      width: root.width - x - root.gutterW
      spacing: 2

      Text {
        id: title
        width: parent.width
        text: root.d.summary
        textFormat: Text.PlainText
        color: root.critical ? Theme.danger : Theme.fg
        elide: Text.ElideRight
        font.family: Theme.font
        font.pixelSize: 14
        font.weight: Font.DemiBold
      }
      Text {
        id: body
        visible: text !== ""
        width: parent.width
        text: root.d.body
        textFormat: Text.PlainText
        color: Theme.muted
        wrapMode: Text.Wrap
        maximumLineCount: Notifs.hovered ? 5 : 2
        elide: Text.ElideRight
        font.family: Theme.font
        font.pixelSize: 13
      }
    }
  }

  // dismiss: click, Shift+click clears the burst
  Rectangle {
    x: root.width - root.gutterW / 2 - width / 2 + 8
    y: (root.height - height) / 2
    width: 20
    height: 20
    radius: 10
    opacity: Notifs.hovered ? 1 : 0
    visible: opacity > 0
    color: closeArea.containsMouse ? Qt.alpha(Theme.fg, 0.16) : Qt.alpha(Theme.fg, 0.08)
    Behavior on opacity { NumberAnimation { duration: Theme.fast; easing.type: Easing.OutCubic } }

    XMark { anchors.centerIn: parent }

    MouseArea {
      id: closeArea
      anchors.fill: parent
      hoverEnabled: true
      onClicked: e => e.modifiers & Qt.ShiftModifier ? Notifs.dismissAll() : Notifs.dismiss()
    }
  }

  Counter {
    x: root.width - root.gutterW / 2 - width / 2 + 8
    y: (root.height - height) / 2
    value: Notifs.others
    opacity: Notifs.others > 0 && !Notifs.hovered ? 1 : 0
    visible: opacity > 0
    Behavior on opacity { NumberAnimation { duration: Theme.fast; easing.type: Easing.OutCubic } }
  }
}
