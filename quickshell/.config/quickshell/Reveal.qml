import QtQuick

Item {
  id: r
  property bool shown: false
  property real full: 16 // content width
  property real gap: 9
  property bool gapFirst: false
  default property alias content: holder.data
  readonly property real inset: holder.x

  property real t: shown ? 1 : 0
  Behavior on t { NumberAnimation { duration: Theme.drum; easing.type: Easing.OutCubic } }

  width: Math.round((full + gap) * t)
  height: 15
  visible: t > 0
  clip: true

  Item {
    id: holder
    x: r.gapFirst ? r.gap : 0
    width: r.full
    height: r.height
    opacity: r.t
    scale: 0.5 + 0.5 * r.t
  }
}
