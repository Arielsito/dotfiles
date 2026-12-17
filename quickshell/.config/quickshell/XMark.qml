import QtQuick

// two crossed lines, centered
Item {
  property color color: Theme.muted
  width: 8
  height: 8

  Repeater {
    model: [45, -45]
    Rectangle {
      required property int modelData
      anchors.centerIn: parent
      // no snapping
      anchors.alignWhenCentered: false
      width: 10
      height: 1.5
      radius: 0.75
      color: parent.color
      rotation: modelData
    }
  }
}
