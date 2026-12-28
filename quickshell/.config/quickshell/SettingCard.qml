import QtQuick

// rows in a rounded card
Rectangle {
  id: root
  default property alias rows: col.data
  width: parent?.width ?? 0
  height: col.height
  radius: 24
  color: "transparent"
  border.width: 1
  border.color: Theme.ui.dim
  Column {
    id: col
    width: parent.width
  }
}
