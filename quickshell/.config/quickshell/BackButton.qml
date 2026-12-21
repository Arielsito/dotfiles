import QtQuick

// back to the hub
Rectangle {
  id: root
  property string mode
  visible: Shell.back === "hub"
  width: 34; height: 34; radius: 17
  color: "transparent"
  border.width: 1
  border.color: Theme.dim
  Hover { radius: 17; on: area.containsMouse }
  Glyph { anchors.centerIn: parent; name: "chevron"; rotation: 180 }
  MouseArea {
    id: area
    anchors.fill: parent
    hoverEnabled: true
    cursorShape: Qt.PointingHandCursor
    onClicked: Shell.close(root.mode)
  }
}
