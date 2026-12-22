import QtQuick

// launcher list: highlight glued to its row, hover never scrolls
ListView {
  id: list
  required property int rowH
  required property color accent
  // the panel it sits in: rows round concentric with it
  required property real outerRadius
  // a real mouse move over a row
  signal hovered(int index)

  property bool byMouse: false
  property point cursor: Qt.point(-1, -1)
  // rows sliding under a still cursor don't count
  function hover(index, area, mouse) {
    const p = area.mapToItem(list, mouse.x, mouse.y);
    if (p.x === cursor.x && p.y === cursor.y)
      return;
    cursor = p;
    if (index === currentIndex)
      return;
    byMouse = true;
    hovered(index);
    byMouse = false;
  }

  // the current row stays fully in view
  function ensure() {
    const it = currentItem;
    if (!it || moving)
      return;
    const to = it.y + it.height > contentY + height ? it.y + it.height - height : it.y < contentY ? it.y : contentY;
    if (scroll.running ? to === scroll.to : to === contentY)
      return;
    scroll.to = to;
    scroll.restart();
  }

  boundsBehavior: Flickable.StopAtBounds
  // rows past the last one never peek into the panel's padding
  clip: true
  // only the keyboard animates the scroll; the wheel takes over at once
  NumberAnimation { id: scroll; target: list; property: "contentY"; duration: Theme.morph; easing.type: Easing.OutCubic }
  onMovementStarted: scroll.stop()
  onVisibleChanged: if (!visible) scroll.stop()

  // slides between rows, then follows the row as it grows or moves
  highlightFollowsCurrentItem: false
  property real dy: 0
  property real dh: 0
  NumberAnimation on dy { id: slideY; to: 0; duration: Theme.quick; easing.type: Easing.OutCubic; running: false }
  NumberAnimation on dh { id: slideH; to: 0; duration: Theme.quick; easing.type: Easing.OutCubic; running: false }
  property Item last: null
  onCurrentItemChanged: {
    if (last && highlightItem && currentItem) {
      dy = highlightItem.y - currentItem.y;
      dh = highlightItem.height - currentItem.height;
      slideY.restart();
      slideH.restart();
    }
    last = currentItem;
    if (!byMouse)
      ensure();
  }
  highlight: Rectangle {
    visible: !!list.currentItem
    y: (list.currentItem?.y ?? 0) + list.dy
    width: list.width
    height: (list.currentItem?.height ?? list.rowH) + list.dh
    radius: Math.max(0, list.outerRadius - list.x)
    color: Theme.hover
    Rectangle {
      x: 3
      y: list.rowH / 4
      width: 3
      height: list.rowH / 2
      radius: 1.5
      color: list.accent
    }
  }
}
