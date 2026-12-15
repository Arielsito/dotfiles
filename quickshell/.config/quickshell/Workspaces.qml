import QtQuick

// Workspaces as two drums turning together:
// - lines: thin lines (≡), the focused one in the middle, wider and green
// - digits: the workspace number, rolling up/down like a safe's combination dial;
//   only the current one shows at rest
// Both derive from the same animated `pos`, so switching workspace turns both.
Item {
  id: root
  required property string output

  readonly property var list: Niri.workspacesOn(output)
  readonly property int activeIndex: list.findIndex(w => w.is_active)

  readonly property real radius: height / 2 - 1
  readonly property real lineStep: 28 * Math.PI / 180  // angle between lines
  // 90°: neighbour digits sit exactly at the edge of the drum, hidden at rest;
  // they only show while turning (the old one rolls away, the new one is revealed)
  readonly property real digitStep: 90 * Math.PI / 180

  // the drums' rotation, animated: every line's and digit's position derives from it
  property real pos: activeIndex
  Behavior on pos { NumberAnimation { duration: 320; easing.type: Easing.OutCubic } }

  implicitWidth: lines.width + 7 + digits.width
  implicitHeight: Theme.barHeight - 8

  // ---- lines drum ----
  Item {
    id: lines
    width: 18
    height: parent.height

    Repeater {
      model: root.list

      Rectangle {
        required property var modelData
        required property int index

        readonly property real angle: (index - root.pos) * root.lineStep
        readonly property real depth: Math.max(0, Math.cos(angle)) // 1 = front, 0 = edge
        readonly property bool active: index === root.activeIndex

        // 0 → 1 when this line becomes the focused one
        property real grow: active ? 1 : 0
        Behavior on grow { NumberAnimation { duration: 260; easing.type: Easing.OutCubic } }

        visible: Math.abs(angle) < Math.PI / 2
        opacity: depth
        width: (12 + 6 * grow) * (0.5 + 0.5 * depth)
        height: 1.5 + 2 * grow
        radius: height / 2
        x: (lines.width - width) / 2
        y: lines.height / 2 + root.radius * Math.sin(angle) - height / 2
        color: active ? Theme.accent : Niri.hasWindows(modelData.id) ? Theme.accentDim : Theme.dim

        Behavior on color { ColorAnimation { duration: 260 } }
      }
    }
  }

  // ---- digits drum ----
  Item {
    id: digits
    x: lines.width + 7
    width: 10
    height: parent.height

    Repeater {
      model: root.list

      Text {
        required property var modelData
        required property int index

        readonly property real angle: (index - root.pos) * root.digitStep
        readonly property real depth: Math.max(0, Math.cos(angle))

        visible: Math.abs(angle) < Math.PI / 2
        opacity: depth
        text: modelData.idx
        color: index === root.activeIndex ? Theme.fg : Theme.occupied
        font.family: Theme.font
        font.pixelSize: Theme.fontSize
        font.weight: Font.DemiBold
        x: (digits.width - width) / 2
        y: digits.height / 2 + root.radius * Math.sin(angle) - height / 2
        // squashed vertically as it turns away, like printed on a cylinder
        transform: Scale { origin.y: height / 2; yScale: depth }
      }
    }
  }
}
