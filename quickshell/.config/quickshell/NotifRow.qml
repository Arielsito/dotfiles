import QtQuick

// one notification in the history: icon, title + body, time (x on hover)
Item {
  id: root
  property var n
  // size of the collapsed group it heads (0 = not a group)
  property int count: 0
  property bool closable: true
  // last real count, so the bubble never shows 0 while it fades out
  property int shownCount: 0
  onCountChanged: if (count > 1) shownCount = count
  Component.onCompleted: if (count > 1) shownCount = count
  signal clicked()
  readonly property bool critical: Notifs.isCritical(n)
  readonly property string iconSource: n ? Notifs.iconFor(n) : ""
  implicitHeight: Math.max(tile.height, lines.height) + 16

  HoverHandler { id: hover }

  MouseArea {
    anchors.fill: parent
    cursorShape: root.count > 1 ? Qt.PointingHandCursor : Qt.ArrowCursor
    onClicked: root.clicked()
  }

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
      text: (root.n?.appName || "").charAt(0).toUpperCase()
      color: root.critical ? Theme.danger : Theme.occupied
      font.family: Theme.font
      font.pixelSize: 15
      font.weight: Font.DemiBold
    }

    // group count, in the panel color
    Rectangle {
      // shows once the group's other rows have folded away, leaves at once
      opacity: root.count > 1 ? 1 : 0
      scale: 0.6 + 0.4 * opacity
      visible: opacity > 0
      Behavior on opacity {
        SequentialAnimation {
          PauseAnimation { duration: root.count > 1 ? Theme.base : 0 }
          NumberAnimation { duration: Theme.fast; easing.type: Easing.OutCubic }
        }
      }
      // centered on the icon's top-right corner
      x: parent.width - width / 2
      // the row clips at its top edge, 1 px above the tile's corner
      y: -height / 2 + 1
      width: Math.max(height, countText.implicitWidth + 8)
      height: 18
      radius: 9
      color: Theme.barBg

      Text {
        id: countText
        anchors.centerIn: parent
        text: root.shownCount
        color: Theme.fg
        font.family: Theme.font
        font.features: { "tnum": 1 }
        font.pixelSize: 10
        font.weight: Font.Bold
      }
    }
  }

  Column {
    id: lines
    x: tile.x + tile.width + 12
    y: 8 + Math.max(0, (tile.height - height) / 2)
    width: root.width - x - 52
    spacing: 2

    Text {
      id: summary
      width: parent.width
      text: root.n?.summary ?? ""
      textFormat: Text.PlainText
      color: root.critical ? Theme.danger : Theme.fg
      elide: Text.ElideRight
      font.family: Theme.font
      font.pixelSize: 14
      font.weight: Font.DemiBold
    }
    Text {
      visible: text !== ""
      width: parent.width
      text: root.n?.body ?? ""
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
    opacity: hover.hovered && root.closable ? 0 : 1
    Behavior on opacity { NumberAnimation { duration: Theme.fast; easing.type: Easing.OutCubic } }
    text: root.n ? Notifs.time(root.n) : ""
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
    opacity: hover.hovered && root.closable ? 1 : 0
    visible: opacity > 0
    color: xArea.containsMouse ? Qt.alpha(Theme.fg, 0.16) : Qt.alpha(Theme.fg, 0.08)
    Behavior on opacity { NumberAnimation { duration: Theme.fast; easing.type: Easing.OutCubic } }

    XMark { anchors.centerIn: parent }

    MouseArea {
      id: xArea
      anchors.fill: parent
      hoverEnabled: true
      onClicked: root.n?.dismiss()
    }
  }
}
