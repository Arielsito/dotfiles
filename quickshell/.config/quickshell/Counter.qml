import QtQuick

// "+N" with the digits rolling like the workspace drum
Item {
  id: root
  property int value: 0
  property color color: Theme.occupied
  property string prefix: "+"
  property int size: Theme.fontSize
  property int weight: Font.DemiBold

  property real pos: value
  Behavior on pos { NumberAnimation { duration: Theme.drum; easing.type: Easing.OutCubic } }

  readonly property real radius: height / 2 - 1
  readonly property real step: 90 * Math.PI / 180

  implicitWidth: plus.implicitWidth + digits.width
  implicitHeight: 18

  Text {
    id: plus
    anchors.verticalCenter: parent.verticalCenter
    text: root.prefix
    color: root.color
    font.family: Theme.font
    font.pixelSize: root.size
    font.weight: root.weight
  }

  Item {
    id: digits
    x: plus.implicitWidth
    width: Math.max(16, widest.width)
    Behavior on width { NumberAnimation { duration: Theme.drum; easing.type: Easing.OutCubic } }
    TextMetrics {
      id: widest
      text: root.value
      font.family: Theme.font
      font.pixelSize: root.size
      font.weight: root.weight
      font.features: { "tnum": 1 }
    }
    height: parent.height

    Repeater {
      // current and next digit
      model: 2

      Text {
        required property int index
        readonly property int digit: Math.floor(root.pos) + index
        readonly property real angle: (digit - root.pos) * root.step
        readonly property real depth: Math.max(0, Math.cos(angle))

        visible: digit >= 0 && Math.abs(angle) < Math.PI / 2
        opacity: depth
        text: digit
        x: digits.width - implicitWidth
        color: root.color
        font.family: Theme.font
        font.features: { "tnum": 1 }
        font.pixelSize: root.size
        font.weight: root.weight
        y: digits.height / 2 + root.radius * Math.sin(angle) - height / 2
        transform: Scale { origin.y: height / 2; yScale: depth }
      }
    }
  }
}
