import QtQuick

// on/off: the knob slides, the track fills
Item {
  id: root
  property bool checked
  signal toggled(bool on)
  implicitWidth: 40
  implicitHeight: 22
  activeFocusOnTab: true
  Keys.onSpacePressed: toggled(!checked)
  Keys.onReturnPressed: toggled(!checked)
  Keys.onEnterPressed: toggled(!checked)

  property real t: checked ? 1 : 0
  Behavior on t { NumberAnimation { duration: Theme.base; easing.type: Easing.OutCubic } }
  // the knob; reduced motion: out, across, in
  property real pos: checked ? 1 : 0
  property real dip: 1
  Behavior on pos { SequentialAnimation {
    NumberAnimation { target: root; property: "dip"; to: Settings.reduced ? 0 : 1; duration: Settings.reduced ? Theme.fast / 2 : 0 }
    NumberAnimation { duration: Settings.reduced ? 0 : Theme.base; easing.type: Easing.OutCubic }
    NumberAnimation { target: root; property: "dip"; to: 1; duration: Settings.reduced ? Theme.fast / 2 : 0 }
  } }

  Rectangle {
    anchors.fill: parent
    radius: height / 2
    color: Qt.alpha(Theme.ui.accent, 0.85 * root.t)
    border.width: 1
    border.color: root.activeFocus ? Qt.alpha(Theme.ui.accent, 0.6) : root.t > 0.5 ? "transparent" : Theme.ui.dim
    Behavior on border.color { ColorAnimation { duration: Theme.fast } }
  }
  Rectangle {
    x: 3 + (root.width - width - 6) * root.pos
    opacity: root.dip
    anchors.verticalCenter: parent.verticalCenter
    width: 16
    height: 16
    radius: 8
    color: root.t > 0.5 ? Theme.ui.base : Theme.ui.fg
    Behavior on color { ColorAnimation { duration: Theme.fast } }
  }
  MouseArea {
    anchors.fill: parent
    cursorShape: Qt.PointingHandCursor
    onClicked: root.toggled(!root.checked)
  }
}
