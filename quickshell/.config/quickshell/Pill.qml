import QtQuick

// small button in a pill
Item {
  id: root
  property string text
  // accent fill for the main action
  property bool strong: false
  signal clicked()
  implicitWidth: label.implicitWidth + 28
  implicitHeight: 30
  activeFocusOnTab: visible && enabled
  opacity: enabled ? 1 : 0.5
  Keys.onSpacePressed: clicked()
  Keys.onReturnPressed: clicked()
  Keys.onEnterPressed: clicked()
  readonly property bool lit: area.containsMouse || activeFocus
  Rectangle {
    anchors.fill: parent
    radius: height / 2
    color: root.strong ? Qt.alpha(Theme.ui.accent, root.lit ? 0.3 : 0.2) : root.lit ? Theme.ui.hover : "transparent"
    border.width: root.strong ? 0 : 1
    border.color: root.activeFocus ? Qt.alpha(Theme.ui.accent, 0.6) : Theme.ui.dim
    Behavior on color { ColorAnimation { duration: Theme.fast } }
  }
  Text {
    id: label
    anchors.centerIn: parent
    text: root.text
    color: root.strong ? Theme.ui.accent : Theme.ui.fg
    font.family: Theme.font
    font.pixelSize: Theme.fontLabel
    font.weight: Font.DemiBold
  }
  MouseArea {
    id: area
    anchors.fill: parent
    hoverEnabled: true
    cursorShape: Qt.PointingHandCursor
    onClicked: root.clicked()
  }
}
