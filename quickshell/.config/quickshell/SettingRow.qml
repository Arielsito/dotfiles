import QtQuick

// title and a line on the left, the control on the right
Item {
  id: root
  property string title
  property string sub
  // a problem: takes the sub's place, cross-fading
  property string warning
  // an app icon before the title; iconSlot keeps the place with the generic one
  property string icon
  property bool iconSlot: icon !== ""
  // the line above it; the first row in a card has none
  property bool line: true
  default property alias control: slot.data
  width: parent?.width ?? 0
  implicitHeight: Math.max(58, texts.height + 24)
  // a search landed here: lights up, then fades
  property real glow: 0
  function flash() { lit.restart(); }
  SequentialAnimation {
    id: lit
    NumberAnimation { target: root; property: "glow"; to: 1; duration: Theme.fast }
    PauseAnimation { duration: Theme.hold }
    NumberAnimation { target: root; property: "glow"; to: 0; duration: Theme.base }
  }
  Rectangle {
    x: 8
    y: 4
    width: parent.width - 16
    height: parent.height - 8
    radius: 12
    color: Qt.alpha(Theme.ui.accent, 0.1)
    opacity: root.glow
  }

  Rectangle {
    visible: root.line
    x: 18
    width: parent.width - 36
    height: 1
    color: Theme.ui.dim
  }
  ModeIcon {
    visible: root.iconSlot
    opacity: 1 - lead.opacity
    anchors.centerIn: lead
    mode: "grid"
    pal: Theme.ui
    color: Theme.ui.muted
  }
  Image {
    id: lead
    visible: root.iconSlot
    opacity: status === Image.Ready ? 1 : 0
    Behavior on opacity { NumberAnimation { duration: Theme.fast } }
    x: 18
    anchors.verticalCenter: parent.verticalCenter
    width: 22
    height: 22
    source: root.icon
    sourceSize: Qt.size(44, 44)
    asynchronous: true
    mipmap: true
  }
  Column {
    id: texts
    x: root.iconSlot ? lead.x + lead.width + 12 : 18
    width: parent.width - slot.width - 36 - x
    anchors.verticalCenter: parent.verticalCenter
    spacing: 2
    Text {
      width: parent.width
      text: root.title
      color: Theme.ui.fg
      elide: Text.ElideRight
      font.family: Theme.font
      font.pixelSize: Theme.fontSize
      font.weight: Font.Medium
    }
    Item {
      width: parent.width
      visible: !!root.sub || !!root.warning
      height: Math.max(subText.height, warnText.height)
      Text {
        id: subText
        width: parent.width
        text: root.sub
        opacity: root.warning ? 0 : 1
        Behavior on opacity { NumberAnimation { duration: Theme.fast } }
        color: Theme.ui.muted
        wrapMode: Text.Wrap
        font.family: Theme.font
        font.pixelSize: Theme.fontSmall
      }
      Text {
        id: warnText
        width: parent.width
        // keeps its text while it fades out
        property string shown
        readonly property string want: root.warning
        onWantChanged: if (want) shown = want
        Component.onCompleted: shown = want
        text: shown
        opacity: root.warning ? 1 : 0
        Behavior on opacity { NumberAnimation { duration: Theme.fast } }
        color: Theme.ui.danger
        wrapMode: Text.Wrap
        font.family: Theme.font
        font.pixelSize: Theme.fontSmall
      }
    }
  }
  Item {
    id: slot
    anchors.right: parent.right
    anchors.rightMargin: 18
    anchors.verticalCenter: parent.verticalCenter
    width: childrenRect.width
    height: childrenRect.height
  }
}
