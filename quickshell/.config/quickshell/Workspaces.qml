import QtQuick

Item {
  id: root
  required property string output

  readonly property var list: Niri.workspacesOn(output)
  readonly property int activeIndex: list.findIndex(w => w.is_active)

  readonly property real radius: height / 2 - 1
  readonly property real lineStep: 28 * Math.PI / 180
  readonly property real digitStep: 90 * Math.PI / 180

  // none yet: start at the first
  property real pos: Math.max(0, activeIndex)
  Behavior on pos { NumberAnimation { duration: Theme.drum; easing.type: Easing.OutCubic } }

  implicitWidth: lines.width + 7 + digits.width
  implicitHeight: Theme.barHeight - 8

  // lines drum
  Item {
    id: lines
    width: 18
    height: parent.height

    Repeater {
      // by count
      model: root.list.length

      Rectangle {
        readonly property var ws: root.list[index] ?? {}
        required property int index

        readonly property real angle: (index - root.pos) * root.lineStep
        readonly property real depth: Math.max(0, Math.cos(angle))
        readonly property bool active: index === root.activeIndex

        property real grow: active ? 1 : 0
        Behavior on grow { NumberAnimation { duration: Theme.base; easing.type: Easing.OutCubic } }

        visible: Math.abs(angle) < Math.PI / 2
        opacity: depth
        width: (12 + 6 * grow) * (0.5 + 0.5 * depth)
        height: 1.5 + 2 * grow
        radius: height / 2
        x: (lines.width - width) / 2
        y: lines.height / 2 + root.radius * Math.sin(angle) - height / 2
        color: active ? Theme.accent : Niri.hasWindows(ws.id) ? Theme.accentDim : Theme.dim

        Behavior on color { ColorAnimation { duration: Theme.base } }
      }
    }
  }

  // digits drum
  Item {
    id: digits
    x: lines.width + 7
    // room for 10 and up
    width: Math.max(10, fm.advanceWidth(String(Math.max(0, ...root.list.map(w => w.idx)))))
    Behavior on width { NumberAnimation { duration: Theme.base; easing.type: Easing.OutCubic } }
    height: parent.height
    FontMetrics { id: fm; font.family: Theme.font; font.pixelSize: Theme.fontSize; font.weight: Font.DemiBold }

    Repeater {
      model: root.list.length

      Text {
        readonly property var ws: root.list[index] ?? {}
        required property int index

        readonly property real angle: (index - root.pos) * root.digitStep
        readonly property real depth: Math.max(0, Math.cos(angle))

        visible: Math.abs(angle) < Math.PI / 2
        opacity: depth
        text: ws.idx ?? ""
        color: index === root.activeIndex ? Theme.fg : Theme.occupied
        font.family: Theme.font
        font.features: { "tnum": 1 }
        font.pixelSize: Theme.fontSize
        font.weight: Font.DemiBold
        x: (digits.width - width) / 2
        y: digits.height / 2 + root.radius * Math.sin(angle) - height / 2
        transform: Scale { origin.y: height / 2; yScale: depth }
      }
    }
  }
}
