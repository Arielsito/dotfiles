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
  // the first event after it shows or its rows change is where the mouse already was
  property bool fresh: true
  onCountChanged: fresh = true
  // rows sliding under a still cursor don't count
  function hover(index, area, mouse) {
    const p = area.mapToItem(list, mouse.x, mouse.y);
    if (fresh || (p.x === cursor.x && p.y === cursor.y)) {
      fresh = false;
      cursor = p;
      return;
    }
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
    // clear of the edge fades, within the content
    const lo = originY, hi = Math.max(lo, originY + contentHeight - height);
    const to = it.y + it.height + fadeH > contentY + height ? Math.min(hi, it.y + it.height + fadeH - height)
             : it.y - fadeH < contentY ? Math.max(lo, it.y - fadeH) : contentY;
    if (scroll.running ? to === scroll.to : to === contentY)
      return;
    scroll.to = to;
    scroll.restart();
  }

  boundsBehavior: Flickable.StopAtBounds
  // rows past the last one never peek into the panel's padding
  clip: true

  // edges fade into the panel while there's more to scroll
  property color fade: Theme.ui.base
  readonly property int fadeH: 24
  Repeater {
    model: 2
    Rectangle {
      required property int index
      readonly property bool head: index === 0
      parent: list
      z: 2
      width: list.width
      height: list.fadeH
      y: head ? 0 : list.height - height
      opacity: (head ? list.contentY > list.originY + 1 : !list.atYEnd && list.contentHeight > list.height) ? 1 : 0
      Behavior on opacity { NumberAnimation { duration: Theme.fast } }
      gradient: Gradient {
        GradientStop { position: 0; color: head ? list.fade : "transparent" }
        GradientStop { position: 1; color: head ? "transparent" : list.fade }
      }
    }
  }
  // only the keyboard animates the scroll; the wheel takes over at once
  NumberAnimation { id: scroll; target: list; property: "contentY"; duration: Theme.morph; easing.type: Easing.OutCubic }
  onMovementStarted: scroll.stop()
  onVisibleChanged: {
    fresh = true;
    if (!visible)
      scroll.stop();
  }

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
    color: Theme.ui.hover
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
