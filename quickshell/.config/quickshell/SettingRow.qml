import QtQuick

// title and a line on the left, the control on the right
Item {
  id: root
  property string title
  property string sub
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
  Column {
    id: texts
    x: 18
    width: parent.width - slot.width - 54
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
    Text {
      width: parent.width
      visible: !!root.sub
      text: root.sub
      color: Theme.ui.muted
      wrapMode: Text.Wrap
      font.family: Theme.font
      font.pixelSize: Theme.fontSmall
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
