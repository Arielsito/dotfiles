import QtQuick

// history row
Item {
  id: root
  property var n
  // group size, 0 = none
  property int count: 0
  property bool closable: true
  // last count
  property int shownCount: 0
  onCountChanged: if (count > 1) shownCount = count
  Component.onCompleted: {
    if (count > 1)
      shownCount = count;
    shown = n;
  }
  signal clicked()
  signal closing()
  // on screen
  property var shown: null
  property real fade: 1
  // reflow: no swap
  property bool instant: false
  onNChanged: {
    if (shown && n && n !== shown && !instant)
      return swap.restart();
    swap.stop();
    fade = 1;
    shown = n;
  }
  SequentialAnimation {
    id: swap
    NumberAnimation { target: root; property: "fade"; to: 0; duration: Theme.fast; easing.type: Easing.InCubic }
    ScriptAction { script: root.shown = root.n }
    NumberAnimation { target: root; property: "fade"; to: 1; duration: Theme.fast; easing.type: Easing.OutCubic }
  }

  readonly property bool critical: Notifs.isCritical(shown)
  readonly property string iconSource: shown ? Notifs.iconFor(shown) : ""
  implicitHeight: Math.max(tile.height, lines.height) + 16
  Behavior on implicitHeight {
    enabled: !root.instant
    NumberAnimation { duration: Theme.base; easing.type: Easing.OutCubic }
  }

  // hover and click
  readonly property bool hovered: hover.containsMouse || xArea.containsMouse
  MouseArea {
    id: hover
    anchors.fill: parent
    hoverEnabled: true
    cursorShape: Qt.PointingHandCursor
    onClicked: root.clicked()
  }

  Rectangle {
    anchors.fill: parent
    radius: 12
    color: Qt.alpha(Theme.fg, root.hovered ? 0.06 : 0)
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
      // no app name: the entry, the title, or ?
      text: (root.shown?.appName || root.shown?.desktopEntry || root.shown?.summary || "?").charAt(0).toUpperCase()
      color: root.critical ? Theme.danger : Theme.occupied
      font.family: Theme.font
      font.pixelSize: Theme.fontLarge
      font.weight: Font.DemiBold
    }

    // group count, in the panel color
    Rectangle {
      // count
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
      // clip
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
        font.pixelSize: Theme.fontTiny
        font.weight: Font.Bold
      }
    }
  }

  // text swap
  Item {
    anchors.fill: parent
    opacity: root.fade
    transform: Translate { y: -4 * (1 - root.fade) }

    Column {
      id: lines
      x: tile.x + tile.width + 12
      y: 8 + Math.max(0, (tile.height - height) / 2)
      // room for the time, 12 h too
      width: root.width - x - Math.max(52, time.implicitWidth + 24)
      spacing: 2

      Text {
        id: summary
        width: parent.width
        text: root.shown?.summary ?? ""
        textFormat: Text.PlainText
        color: root.critical ? Theme.danger : Theme.fg
        elide: Text.ElideRight
        font.family: Theme.font
        font.pixelSize: Theme.fontMedium
        font.weight: Font.DemiBold
      }
      Text {
        visible: text !== ""
        width: parent.width
        text: root.shown?.body ?? ""
        textFormat: Text.PlainText
        color: Theme.muted
        wrapMode: Text.Wrap
        font.family: Theme.font
        font.pixelSize: Theme.fontSize
      }
    }

    // time, or x on hover
    Text {
      id: time
      anchors.right: parent.right
      anchors.rightMargin: 14
      anchors.baseline: lines.top
      anchors.baselineOffset: summary.baselineOffset
      opacity: root.hovered && root.closable ? 0 : 1
      Behavior on opacity { NumberAnimation { duration: Theme.fast; easing.type: Easing.OutCubic } }
      text: root.shown ? Notifs.time(root.shown) : ""
      color: Theme.occupied
      font.family: Theme.font
      font.features: { "tnum": 1 }
      font.pixelSize: Theme.fontSmall
    }
  }

  Rectangle {
    // x
    anchors.right: parent.right
    anchors.rightMargin: 10
    y: time.y + time.height / 2 - height / 2
    width: 20
    height: 20
    radius: 10
    opacity: root.hovered && root.closable ? 1 : 0
    visible: opacity > 0
    color: xArea.containsMouse ? Qt.alpha(Theme.fg, 0.16) : Qt.alpha(Theme.fg, 0.08)
    Behavior on opacity { NumberAnimation { duration: Theme.fast; easing.type: Easing.OutCubic } }

    XMark { anchors.centerIn: parent }

    MouseArea {
      id: xArea
      anchors.fill: parent
      hoverEnabled: true
      onClicked: root.closing()
    }
  }
}
