import QtQuick

// tick slider over a range in steps, the value on the right
Item {
  id: root
  property real from: 0
  property real to: 1
  property real stepSize: 1
  property real value
  // value -> text
  property var label: v => String(v)
  signal moved(real value)
  implicitWidth: 260
  implicitHeight: 32
  activeFocusOnTab: true
  function snap(v) { return Math.max(from, Math.min(to, Math.round((v - from) / stepSize) * stepSize + from)); }
  function send(v) {
    const s = +snap(v).toFixed(4);
    if (s !== value)
      moved(s);
  }
  Keys.onLeftPressed: send(value - stepSize)
  Keys.onRightPressed: send(value + stepSize)

  Rectangle {
    anchors.fill: parent
    anchors.margins: -4
    radius: height / 2
    color: "transparent"
    border.width: 1
    border.color: root.activeFocus ? Qt.alpha(Theme.ui.accent, 0.6) : "transparent"
    Behavior on border.color { ColorAnimation { duration: Theme.fast } }
  }
  TickSlider {
    pal: Theme.ui
    wheel: false
    x: 6
    width: parent.width - valueText.width - 22
    anchors.verticalCenter: parent.verticalCenter
    value: Math.max(0, Math.min(1, (root.value - root.from) / (root.to - root.from)))
    onMoved: v => root.send(root.from + v * (root.to - root.from))
  }
  Text {
    id: valueText
    anchors.right: parent.right
    anchors.rightMargin: 6
    anchors.verticalCenter: parent.verticalCenter
    width: 52
    horizontalAlignment: Text.AlignRight
    text: root.label(root.value)
    color: Theme.ui.fg
    font.family: Theme.font
    font.pixelSize: Theme.fontLabel
    font.weight: Font.Medium
    font.features: { "tnum": 1 }
  }
}
