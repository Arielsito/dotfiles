pragma Singleton
import QtQuick
import Quickshell

Singleton {
  readonly property color bg: "#0f1013"
  readonly property color fg: "#e6e6ea"
  readonly property color accent: "#8fd6b0"
  readonly property color occupied: "#6b6d76"
  readonly property color accentDim: "#3d6352"
  readonly property color dim: "#2b2d33"
  readonly property color danger: "#e06c75"
  readonly property color shadow: "#99000000"

  readonly property string font: "Iosevka Nerd Font Propo"
  readonly property int fontSize: 13

  readonly property bool attached: false // true = bar hangs from the top edge (Impasto-like, experimental, corners need work)
  readonly property int barHeight: 32
  readonly property int barMargin: 8
  readonly property int padding: 14
  readonly property int spacing: 12

  readonly property int anim: 200
}
