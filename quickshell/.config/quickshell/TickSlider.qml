import QtQuick

Item {
  id: root
  // colors; Settings passes Theme.ui
  property var pal: Theme

  property real value: 0
  property bool muted: false
  // mute: the ticks flatten and dim, the needle keeps its color
  property bool silenced: false
  property real flat: silenced ? 1 : 0
  Behavior on flat { NumberAnimation { duration: Theme.base; easing.type: Easing.OutCubic } }
  property bool interactive: true
  signal moved(real value)

  implicitWidth: 150
  implicitHeight: 20

  readonly property int count: Math.max(2, Math.floor((width - 2) / 4) + 1)
  readonly property real step: (width - 2) / (count - 1)

  // needle; with holdSent a click or drag seeks once on release, then holds 1 s (players answer with old positions)
  property bool holdSent: false
  property real held: -1
  Timer { id: release; interval: 1000; onTriggered: root.held = -1 }
  property real pos: Math.max(0, Math.min(1, held >= 0 ? held : value))
  Behavior on pos {
    enabled: !area.dragging
    NumberAnimation { duration: Theme.base; easing.type: Easing.OutCubic }
  }

  function bump(d, k) { return Math.exp(-d / k); }
  function send(v) {
    const c = Math.max(0, Math.min(1, v));
    if (holdSent) {
      held = c;
      if (area.pressed) {
        release.stop();
        return;
      }
      release.restart();
    }
    root.moved(c);
  }

  Repeater {
    model: root.count

    Rectangle {
      required property int index
      readonly property real d: Math.abs(index - root.pos * (root.count - 1))
      // the nearest tick, so a value halfway between two still has one
      readonly property bool needle: index === Math.round(root.pos * (root.count - 1))
      readonly property real hill: root.bump(d, 4)
      readonly property bool filled: index <= root.pos * (root.count - 1) + 0.5

      x: index * root.step
      width: 2
      readonly property color live: needle ? (root.pal === Theme.ui && Theme.ui.light ? Qt.darker(root.pal.accent, 1.35) : Qt.lighter(root.pal.accent, 1.3)) : filled ? root.pal.accent : root.pal.dim
      height: 6 + 12 * hill * (1 - root.flat)
      y: (root.height - height) / 2
      radius: 1
      color: root.muted ? (needle ? root.pal.muted : root.pal.dim) : needle ? live : Qt.tint(live, Qt.alpha(root.pal.dim, root.flat))
      opacity: root.muted ? 1 : (filled ? 0.7 + 0.3 * hill : 1) * (1 - root.flat) + root.flat
    }
  }

  MouseArea {
    id: area
    anchors.fill: parent
    anchors.leftMargin: -4
    anchors.rightMargin: -4
    enabled: root.interactive
    cursorShape: Qt.PointingHandCursor
    property bool dragging: false
    onPressed: m => root.send((m.x - 4) / root.width)
    onPositionChanged: m => {
      if (!pressed) return;
      dragging = true;
      root.send((m.x - 4) / root.width);
    }
    onReleased: {
      if (root.holdSent && root.held >= 0) {
        root.moved(root.held);
        release.restart();
      }
      dragging = false;
    }
    onCanceled: {
      dragging = false;
      release.stop();
      root.held = -1;
    }
  }

  // off in scrolled pages, where the wheel scrolls
  property bool wheel: true
  WheelHandler {
    enabled: root.interactive && root.wheel
    acceptedDevices: PointerDevice.Mouse | PointerDevice.TouchPad
    onWheel: e => root.send((root.held >= 0 ? root.held : root.value) + (e.angleDelta.y > 0 ? 0.05 : -0.05))
  }
}
