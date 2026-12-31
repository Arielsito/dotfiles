import QtQuick

// a network or device: click opens its details and actions; Forget asks in the row
Item {
  id: root
  property string title
  property string sub
  property bool line: true
  // the card's last row: rounder bottom corners
  property bool last: false
  property bool open: false
  property bool confirming: false
  // in use: forgetting it disconnects
  property bool inUse: false
  signal toggle()
  signal forget()
  signal cancel()
  property alias icon: tile.data
  default property alias body: bodyCol.data
  // found after the page opened: grows in, in a cascade
  property bool grow: false
  property int order: 0
  property real born: 1
  SequentialAnimation {
    id: bornAnim
    PauseAnimation { duration: Settings.reduced ? 0 : Math.max(0, Math.min(root.order, 8)) * Theme.cascade }
    NumberAnimation { target: root; property: "born"; to: 1; duration: Theme.base; easing.type: Easing.OutCubic }
    ScriptAction { script: root.still = true }
  }
  // the height eases only when opening details, not while growing or leaving
  property bool still: true
  Component.onCompleted: {
    keptTitle = title;
    keptSub = sub;
    if (grow) {
      still = false;
      born = 0;
      bornAnim.start();
    }
  }
  // gone from the list: folds away, then gone() lets it go; its thing may no longer exist, so it keeps its last words
  property bool leaving: false
  signal gone()
  property string keptTitle
  property string keptSub
  onTitleChanged: if (!leaving && title) keptTitle = title
  onSubChanged: if (!leaving && sub) keptSub = sub
  readonly property string shownTitle: leaving ? keptTitle : title
  readonly property string shownSub: leaving ? keptSub : sub
  NumberAnimation {
    id: leaveAnim
    target: root
    property: "born"
    duration: Theme.base
    easing.type: Easing.OutCubic
    onFinished: root.leaving ? root.gone() : (root.still = true)
  }
  onLeavingChanged: {
    still = false;
    bornAnim.stop();
    leaveAnim.to = leaving ? 0 : 1;
    leaveAnim.restart();
  }
  // took another place in the list: slides from where it was; a row growing in nearby only nudges it
  property bool reordering: false
  onOrderChanged: { reordering = true; reorderEnd.restart(); }
  Timer { id: reorderEnd; interval: Theme.base; onTriggered: root.reordering = false }
  property real lastY: 0
  property real slide: 0
  onYChanged: {
    if (reordering && !Settings.reduced && Math.abs(y - lastY) > head.height / 2) {
      slide += lastY - y;
      slideAnim.restart();
    }
    lastY = y;
  }
  NumberAnimation { id: slideAnim; target: root; property: "slide"; to: 0; duration: Theme.base; easing.type: Easing.InOutCubic }
  // reduced motion: only the fade
  readonly property real move: Settings.reduced ? 1 : born
  width: parent?.width ?? 0
  height: (head.height + (open ? panel.height : 0)) * move
  clip: true
  // reduced motion: the space at once, the panel fades
  Behavior on height { enabled: root.still && !Settings.reduced; NumberAnimation { duration: Theme.base; easing.type: Easing.OutCubic } }
  opacity: born
  transform: [
    Translate { y: -10 * (1 - root.move) },
    Translate { y: root.slide },
    Scale { origin.x: root.width / 2; xScale: 0.96 + 0.04 * root.move; yScale: xScale }
  ]

  Item {
    id: head
    width: parent.width
    height: 58
    activeFocusOnTab: !root.leaving
    Keys.onSpacePressed: root.toggle()
    Keys.onReturnPressed: root.toggle()
    Keys.onEnterPressed: root.toggle()
    // follows the card's corners at the first and last row
    Hover {
      color: Theme.ui.hover
      anchors.margins: 6
      on: headArea.containsMouse || head.activeFocus
      topLeftRadius: root.line ? 12 : 18
      topRightRadius: topLeftRadius
      bottomLeftRadius: root.last && !root.open ? 18 : 12
      bottomRightRadius: bottomLeftRadius
    }
    Rectangle {
      visible: root.line
      x: 18
      width: parent.width - 36
      height: 1
      color: Theme.ui.dim
    }
    Rectangle {
      id: tile
      x: 18
      anchors.verticalCenter: parent.verticalCenter
      width: 34
      height: 34
      radius: 10
      color: root.inUse ? Qt.alpha(Theme.ui.accent, 0.16) : Theme.ui.dim
      Behavior on color { ColorAnimation { duration: Theme.fast } }
    }
    Column {
      x: tile.x + tile.width + 12
      width: chev.x - x - 22
      anchors.verticalCenter: parent.verticalCenter
      spacing: 2
      Text {
        width: parent.width
        text: root.shownTitle
        color: Theme.ui.fg
        elide: Text.ElideRight
        font.family: Theme.font
        font.pixelSize: Theme.fontSize
        font.weight: Font.Medium
      }
      Text {
        width: parent.width
        visible: !!root.shownSub
        text: root.shownSub
        color: root.inUse ? Theme.ui.accent : Theme.ui.muted
        elide: Text.ElideRight
        font.family: Theme.font
        font.pixelSize: Theme.fontSmall
      }
    }
    Glyph {
      id: chev
      anchors.right: parent.right
      anchors.rightMargin: 18
      anchors.verticalCenter: parent.verticalCenter
      name: "chevron"
      scale: 0.8
      rotation: root.open ? 90 : 0
      color: Theme.ui.muted
      Behavior on rotation { NumberAnimation { duration: Theme.base; easing.type: Easing.OutCubic } }
    }
    MouseArea {
      id: headArea
      enabled: !root.leaving
      anchors.fill: parent
      hoverEnabled: true
      cursorShape: Qt.PointingHandCursor
      onClicked: root.toggle()
    }
  }

  // details, or the forget question in their place
  Item {
    id: panel
    y: head.height
    x: tile.x + tile.width + 12
    width: parent.width - x - 18
    height: (root.confirming ? ask.height : bodyCol.height) + 16
    opacity: root.open ? 1 : 0
    visible: opacity > 0
    Behavior on opacity { NumberAnimation { duration: Theme.fast } }
    Column {
      id: bodyCol
      width: parent.width
      spacing: 10
      opacity: root.confirming ? 0 : 1
      visible: opacity > 0
      Behavior on opacity { NumberAnimation { duration: Theme.fast } }
    }
    Column {
      id: ask
      width: parent.width
      spacing: 10
      opacity: root.confirming ? 1 : 0
      visible: opacity > 0
      Behavior on opacity { NumberAnimation { duration: Theme.fast } }
      Text {
        width: parent.width
        text: "Forget " + root.shownTitle + "?" + (root.inUse ? " You'll be disconnected." : "")
        color: Theme.ui.fg
        wrapMode: Text.Wrap
        font.family: Theme.font
        font.pixelSize: Theme.fontSmall
      }
      Row {
        spacing: 8
        Pill { text: "Cancel"; enabled: root.confirming; onClicked: root.cancel() }
        Pill { text: "Forget"; strong: true; enabled: root.confirming; onClicked: root.forget() }
      }
    }
  }
}
