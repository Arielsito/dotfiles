import QtQuick

// area selector: dims the rest, accent border, round handles, size near the pointer
Item {
  id: root
  property bool active: false
  readonly property rect r: Capture.area
  readonly property bool has: Capture.hasArea
  // record: the rec red
  readonly property color tint: Capture.kind === "rec" ? Theme.rec : Theme.accent

  opacity: active ? 1 : 0
  Behavior on opacity { NumberAnimation { duration: Theme.base; easing.type: Easing.OutCubic } }
  visible: opacity > 0

  // dim: everything outside the selection
  readonly property color shade: Qt.alpha("black", 0.45)
  Rectangle { color: root.shade; width: parent.width; height: root.has ? root.r.y : parent.height }
  Rectangle { visible: root.has; color: root.shade; y: root.r.y + root.r.height; width: parent.width; height: parent.height - y }
  Rectangle { visible: root.has; color: root.shade; y: root.r.y; width: root.r.x; height: root.r.height }
  Rectangle { visible: root.has; color: root.shade; x: root.r.x + root.r.width; y: root.r.y; width: parent.width - x; height: root.r.height }

  // border
  Rectangle {
    visible: root.has
    x: root.r.x - 1
    y: root.r.y - 1
    width: root.r.width + 2
    height: root.r.height + 2
    color: "transparent"
    border.width: 2
    border.color: root.tint
    Behavior on border.color { ColorAnimation { duration: Theme.base } }
  }

  // handles: corners and edges
  readonly property var spots: [[0, 0], [0.5, 0], [1, 0], [1, 0.5], [1, 1], [0.5, 1], [0, 1], [0, 0.5]]
  Repeater {
    model: root.spots
    Rectangle {
      required property var modelData
      opacity: root.has && !Capture.dragging ? 1 : 0
      Behavior on opacity { NumberAnimation { duration: Theme.fast } }
      visible: opacity > 0
      width: 12
      height: 12
      radius: 6
      x: Math.round(root.r.x + root.r.width * modelData[0] - 6)
      y: Math.round(root.r.y + root.r.height * modelData[1] - 6)
      color: root.tint
      Behavior on color { ColorAnimation { duration: Theme.base } }
      border.width: 2
      border.color: Theme.barBg
    }
  }

  // size, near the pointer
  Rectangle {
    id: size
    opacity: root.has ? 1 : 0
    Behavior on opacity { NumberAnimation { duration: Theme.fast } }
    visible: opacity > 0
    readonly property point at: Qt.point(mouse.mouseX, mouse.mouseY)
    x: Math.min(root.width - width - 8, at.x + 16)
    y: Math.min(root.height - height - 8, at.y + 20)
    width: sizeText.implicitWidth + 20
    height: 28
    radius: height / 2
    color: Theme.barBg
    Text {
      id: sizeText
      anchors.centerIn: parent
      text: Math.round(root.r.width * Capture.scale) + " × " + Math.round(root.r.height * Capture.scale)
      color: Theme.fg
      font.family: Theme.font
      font.features: { "tnum": 1 }
      font.pixelSize: Theme.fontLabel
      font.weight: Font.DemiBold
    }
  }

  MouseArea {
    id: mouse
    anchors.fill: parent
    enabled: root.active
    hoverEnabled: true
    // what the press grabbed: "new", "move" or a handle's [fx, fy]
    property var grab: null
    property point from
    property rect start
    function handleAt(x, y) {
      for (const s of root.spots) {
        if (Math.abs(x - (root.r.x + root.r.width * s[0])) <= 10 && Math.abs(y - (root.r.y + root.r.height * s[1])) <= 10)
          return s;
      }
      return null;
    }
    function inside(x, y) {
      return root.has && x >= root.r.x && x <= root.r.x + root.r.width && y >= root.r.y && y <= root.r.y + root.r.height;
    }
    cursorShape: {
      const h = root.has ? handleAt(mouseX, mouseY) : null;
      if (h)
        return h[0] === 0.5 ? Qt.SizeVerCursor : h[1] === 0.5 ? Qt.SizeHorCursor : (h[0] === h[1]) ? Qt.SizeFDiagCursor : Qt.SizeBDiagCursor;
      return inside(mouseX, mouseY) ? Qt.SizeAllCursor : Qt.CrossCursor;
    }
    onPressed: m => {
      from = Qt.point(m.x, m.y);
      start = root.r;
      grab = root.has ? handleAt(m.x, m.y) : null;
      if (!grab)
        grab = inside(m.x, m.y) ? "move" : "new";
      Capture.dragging = true;
    }
    onPositionChanged: m => {
      if (!pressed)
        return;
      const x = Math.max(0, Math.min(root.width, m.x));
      const y = Math.max(0, Math.min(root.height, m.y));
      if (grab === "new") {
        Capture.area = Qt.rect(Math.min(from.x, x), Math.min(from.y, y), Math.abs(x - from.x), Math.abs(y - from.y));
      } else if (grab === "move") {
        const nx = Math.max(0, Math.min(root.width - start.width, start.x + x - from.x));
        const ny = Math.max(0, Math.min(root.height - start.height, start.y + y - from.y));
        Capture.area = Qt.rect(nx, ny, start.width, start.height);
      } else {
        // a handle moves its own edges; the others stay
        let x0 = start.x, y0 = start.y, x1 = start.x + start.width, y1 = start.y + start.height;
        if (grab[0] === 0) x0 = x;
        if (grab[0] === 1) x1 = x;
        if (grab[1] === 0) y0 = y;
        if (grab[1] === 1) y1 = y;
        Capture.area = Qt.rect(Math.min(x0, x1), Math.min(y0, y1), Math.abs(x1 - x0), Math.abs(y1 - y0));
      }
    }
    onReleased: {
      Capture.dragging = false;
      grab = null;
    }
    onCanceled: Capture.dragging = false
    onDoubleClicked: m => {
      if (inside(m.x, m.y))
        Capture.capture(false);
    }
  }
}
