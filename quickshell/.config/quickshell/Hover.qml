import QtQuick

// hover tint
Rectangle {
  property bool on
  anchors.fill: parent
  color: Theme.hover
  opacity: on ? 1 : 0
  Behavior on opacity { NumberAnimation { duration: Theme.fast } }
}
