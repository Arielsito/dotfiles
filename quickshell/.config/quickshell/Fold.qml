import QtQuick

// shows or hides a block: its space grows, the content fades and drops in
// without clip: only as the last item of its column
Item {
  id: f
  property bool shown: true
  default property alias content: inner.data
  property real t: shown ? 1 : 0
  Behavior on t { NumberAnimation { duration: Theme.base; easing.type: Easing.OutCubic } }
  width: parent?.width ?? 0
  // reduced motion: only the fade
  height: inner.height * (Settings.reduced ? (shown ? 1 : 0) : t)
  visible: t > 0
  Column {
    id: inner
    width: parent.width
    spacing: 14
    opacity: f.t
    y: Settings.reduced ? 0 : -10 * (1 - f.t)
  }
}
