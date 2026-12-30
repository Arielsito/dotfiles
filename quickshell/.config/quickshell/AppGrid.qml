import QtQuick
import Quickshell

// all apps: icon + name, A-Z; highlight slides, hover only on real mouse motion
GridView {
  id: grid
  required property int cols
  required property int cellH
  required property int rows
  required property color accent
  // the panel it sits in: the highlight rounds concentric with it
  required property real outerRadius

  height: Math.min(Math.ceil(count / cols), rows) * cellH
  cellWidth: width / cols
  cellHeight: cellH
  // by id: a hidden app leaves alone, the rest slide into place
  model: ScriptModel { values: Launcher.allApps; objectProp: "id" }
  currentIndex: Launcher.gridSel
  // a changed list can reset the view's index: back to the selection
  onCountChanged: currentIndex = Qt.binding(() => Launcher.gridSel)
  remove: Transition { NumberAnimation { property: "opacity"; to: 0; duration: Theme.fast } }
  add: Transition { NumberAnimation { property: "opacity"; from: 0; to: 1; duration: Theme.fast } }
  displaced: Transition { NumberAnimation { properties: "x,y"; duration: Settings.reduced ? 0 : Theme.base; easing.type: Easing.OutCubic } }
  boundsBehavior: Flickable.StopAtBounds
  clip: true
  // icons load as cells show; a row past the edge is ready before it scrolls in
  cacheBuffer: cellH

  // a real mouse move over a cell
  property point cursor: Qt.point(-1, -1)
  // the first event after it shows is where the mouse already was
  property bool fresh: true
  function hover(index, area, mouse) {
    const p = area.mapToItem(grid, mouse.x, mouse.y);
    if (fresh || (p.x === cursor.x && p.y === cursor.y)) {
      fresh = false;
      cursor = p;
      return;
    }
    cursor = p;
    byMouse = true;
    Launcher.gridSel = index;
    byMouse = false;
  }
  property bool byMouse: false

  // the keyboard keeps the selected cell clear of the edge fades; hover never scrolls
  onCurrentIndexChanged: if (!byMouse) ensure()
  // reopens at the top
  onVisibleChanged: {
    fresh = true;
    // the highlight starts on its cell, then slides
    settled = false;
    if (visible)
      Qt.callLater(() => settled = grid.visible);
    if (!visible) {
      scroll.stop();
      contentY = originY;
    }
  }
  NumberAnimation { id: scroll; target: grid; property: "contentY"; duration: Settings.reduced ? 0 : Theme.fast; easing.type: Easing.OutCubic }
  onMovementStarted: scroll.stop()
  function ensure() {
    // by index: a cell far off has no item yet
    if (currentIndex < 0 || moving)
      return;
    const y = originY + Math.floor(currentIndex / cols) * cellH;
    const lo = originY, hi = Math.max(lo, originY + contentHeight - height);
    const to = y + cellH + fadeH > contentY + height ? Math.min(hi, y + cellH + fadeH - height)
             : y - fadeH < contentY ? Math.max(lo, y - fadeH) : contentY;
    if (scroll.running ? to === scroll.to : to === contentY)
      return;
    scroll.to = to;
    scroll.restart();
  }

  property bool settled: false
  // moved by hand: the view's own follow scrolls on hover
  highlightFollowsCurrentItem: false
  highlight: Rectangle {
    x: (Math.max(0, grid.currentIndex) % grid.cols) * grid.cellWidth
    y: grid.originY + Math.floor(Math.max(0, grid.currentIndex) / grid.cols) * grid.cellH
    Behavior on x { enabled: grid.settled && !Settings.reduced; NumberAnimation { duration: Theme.quick; easing.type: Easing.OutCubic } }
    Behavior on y { enabled: grid.settled && !Settings.reduced; NumberAnimation { duration: Theme.quick; easing.type: Easing.OutCubic } }
    width: grid.cellWidth
    height: grid.cellHeight
    radius: grid.outerRadius - 8
    color: Qt.alpha(Theme.ui.fg, 0.06)
    // short bar in the mode color
    Rectangle {
      anchors.horizontalCenter: parent.horizontalCenter
      anchors.bottom: parent.bottom
      anchors.bottomMargin: 4
      width: 18
      height: 3
      radius: 1.5
      color: grid.accent
    }
  }

  delegate: Item {
    id: cell
    required property var modelData
    required property int index
    readonly property string path: Quickshell.iconPath(modelData.icon, true)
    width: grid.cellWidth
    height: grid.cellHeight

    // icon
    Rectangle {
      id: tile
      anchors.horizontalCenter: parent.horizontalCenter
      y: 10
      width: 48
      height: 48
      radius: 12
      color: Theme.ui.dim
      Image {
        visible: cell.path !== ""
        anchors.centerIn: parent
        width: 32
        height: 32
        source: cell.path
        sourceSize: Qt.size(64, 64)
        asynchronous: true
        smooth: true
        mipmap: true
        opacity: status === Image.Ready ? 1 : 0
        Behavior on opacity { NumberAnimation { duration: Theme.fast } }
      }
      // no icon
      ModeIcon {
        pal: Theme.ui
        visible: cell.path === ""
        anchors.centerIn: parent
        mode: "grid"
        color: Theme.ui.occupied
      }
    }

    Text {
      anchors.horizontalCenter: parent.horizontalCenter
      y: tile.y + tile.height + 7
      width: parent.width - 16
      text: cell.modelData.name
      horizontalAlignment: Text.AlignHCenter
      wrapMode: Text.Wrap
      maximumLineCount: 2
      elide: Text.ElideRight
      color: Theme.ui.fg
      font.family: Theme.font
      font.pixelSize: Theme.fontSmall
    }

    MouseArea {
      id: area
      anchors.fill: parent
      hoverEnabled: true
      cursorShape: Qt.PointingHandCursor
      onPositionChanged: mouse => grid.hover(cell.index, area, mouse)
      onClicked: {
        Launcher.gridSel = cell.index;
        Launcher.activate();
      }
    }
  }

  // edges fade into the panel while there's more to scroll
  readonly property int fadeH: 18
  Repeater {
    model: 2
    Rectangle {
      required property int index
      readonly property bool head: index === 0
      parent: grid
      z: 2
      width: grid.width
      height: grid.fadeH
      y: head ? 0 : grid.height - height
      opacity: (head ? grid.contentY > grid.originY + 1 : !grid.atYEnd && grid.contentHeight > grid.height) ? 1 : 0
      Behavior on opacity { NumberAnimation { duration: Theme.fast } }
      gradient: Gradient {
        GradientStop { position: 0; color: head ? Theme.ui.base : "transparent" }
        GradientStop { position: 1; color: head ? "transparent" : Theme.ui.base }
      }
    }
  }
}
