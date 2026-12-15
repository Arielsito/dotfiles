import QtQuick

// Shows its content by growing from 0 to full width (+ the gap after it), so the
// Row, and the pill around it, widen smoothly instead of jumping.
Item {
  id: r
  property bool shown: false
  property real full: 16 // content width
  property real gap: 9   // space after it, part of the reveal so nothing pops
  default property alias content: holder.data

  property real t: shown ? 1 : 0
  Behavior on t { NumberAnimation { duration: 320; easing.type: Easing.OutCubic } }

  width: (full + gap) * t
  height: 15
  visible: t > 0
  clip: true

  Item {
    id: holder
    width: r.full
    height: r.height
    opacity: r.t
    scale: 0.5 + 0.5 * r.t
  }
}
