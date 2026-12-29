import QtQuick

// segments in a pill; the active one slides
Item {
  id: root
  // [{ label, value }]
  property var options: []
  property var value
  signal picked(var value)
  readonly property int idx: options.findIndex(o => o.value === value)
  readonly property real segW: Math.max(...options.map(o => fm.advanceWidth(o.label)), 0) + 26
  function step(d) {
    const i = Math.max(0, Math.min(options.length - 1, (idx < 0 ? 0 : idx) + d));
    if (i !== idx)
      picked(options[i].value);
  }

  implicitWidth: options.length * segW + 8
  implicitHeight: 32
  activeFocusOnTab: true
  Keys.onLeftPressed: step(-1)
  Keys.onRightPressed: step(1)

  FontMetrics { id: fm; font.family: Theme.font; font.pixelSize: Theme.fontLabel; font.weight: Font.Medium }

  Rectangle {
    anchors.fill: parent
    radius: height / 2
    color: "transparent"
    border.width: 1
    border.color: root.activeFocus ? Qt.alpha(Theme.ui.accent, 0.6) : Theme.ui.dim
    Behavior on border.color { ColorAnimation { duration: Theme.fast } }
  }
  Rectangle {
    id: pill
    x: 4 + Math.max(0, root.idx) * root.segW
    y: 4
    width: root.segW
    height: parent.height - 8
    radius: height / 2
    color: Qt.alpha(Theme.ui.accent, 0.18)
    property real dip: 1
    opacity: (root.idx >= 0 ? 1 : 0) * dip
    // reduced motion: out, across, in
    Behavior on x { SequentialAnimation {
      NumberAnimation { target: pill; property: "dip"; to: Settings.reduced ? 0 : 1; duration: Settings.reduced ? Theme.fast / 2 : 0 }
      NumberAnimation { duration: Settings.reduced ? 0 : Theme.base; easing.type: Easing.OutCubic }
      NumberAnimation { target: pill; property: "dip"; to: 1; duration: Settings.reduced ? Theme.fast / 2 : 0 }
    } }
    // the pill's own on/off; dip fades it across
    Behavior on opacity { enabled: pill.dip === 1; NumberAnimation { duration: Theme.fast } }
  }
  Row {
    x: 4
    y: 4
    Repeater {
      model: root.options
      Item {
        id: seg
        required property var modelData
        required property int index
        width: root.segW
        height: root.height - 8
        Text {
          anchors.centerIn: parent
          text: seg.modelData.label
          color: root.idx === seg.index ? Theme.ui.accent : segArea.containsMouse ? Theme.ui.fg : Theme.ui.muted
          font.family: Theme.font
          font.pixelSize: Theme.fontLabel
          font.weight: Font.Medium
          Behavior on color { ColorAnimation { duration: Theme.fast } }
        }
        MouseArea {
          id: segArea
          anchors.fill: parent
          hoverEnabled: true
          cursorShape: Qt.PointingHandCursor
          onClicked: if (root.idx !== seg.index) root.picked(seg.modelData.value)
        }
      }
    }
  }
}
