pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

Singleton {
  id: root

  // matugen
  property var c: ({})
  FileView {
    path: Quickshell.env("HOME") + "/.cache/matugen/quickshell.json"
    watchChanges: true
    printErrors: false
    onFileChanged: reload()
    onLoaded: {
      try {
        root.c = JSON.parse(text());
      } catch (e) {}
    }
  }

  readonly property color bg: c.bg ?? "#0f1013"
  readonly property color barBg: "#000000"
  readonly property color fg: c.fg ?? "#e6e6ea"
  readonly property color muted: c.muted ?? "#8b919c"
  readonly property color accent: c.accent ?? "#8fd6b0"
  readonly property color occupied: c.occupied ?? "#6b6d76"
  readonly property color accentDim: c.accentDim ?? "#3d6352"
  readonly property color dim: c.dim ?? "#2b2d33"
  readonly property color hover: Qt.alpha(fg, 0.06)
  readonly property color rec: "#ff453a"
  readonly property color danger: c.danger ?? "#e06c75"
  readonly property color red: c.red ?? "#f07c7c"
  readonly property color yellow: c.yellow ?? "#ecc86a"
  readonly property color blue: c.blue ?? "#86b8f5"
  readonly property color cyan: c.cyan ?? "#72d0dc"
  readonly property color shadow: "#99000000"

  readonly property string font: "Inter Variable"
  readonly property string mono: "Iosevka Nerd Font Mono"
  // lock clock; falls back while DM Serif Display isn't installed
  readonly property string lockFont: Qt.fontFamilies().indexOf("DM Serif Display") >= 0 ? "DM Serif Display" : "Noto Serif"
  // text sizes
  readonly property int fontTiny: 10
  readonly property int fontSmall: 11
  readonly property int fontLabel: 12
  readonly property int fontSize: 13
  readonly property int fontMedium: 14
  readonly property int fontLarge: 15
  readonly property int fontTitle: 16

  readonly property bool attached: false
  readonly property int barHeight: 32
  readonly property int barMargin: 8
  readonly property int padding: 14
  readonly property int spacing: 12

  // motion: every animation picks one of these
  readonly property int quick: 120
  readonly property int fast: 150
  readonly property int base: 250
  readonly property int morph: 300
  readonly property int drum: 320
  readonly property int pulse: 1600
  // hold to confirm
  readonly property int hold: 900
  // how far the island drops when it opens
  readonly property real osdDrop: 5
  // lock: the clock flying between the bar and the center
  readonly property int lockMorph: 480
  // idle, minutes
  readonly property int idleDim: 8
  readonly property int idleLock: 10
  readonly property int idleOff: 12
  readonly property int idleSuspend: 30
  readonly property int rebound: 450
  // list rows: cascade in, clear-all stagger
  readonly property int cascade: 40
  readonly property int stagger: 50
  // island edges
  readonly property real stiffness: 1600
  readonly property real damping: 1.4
  // lock clock landing: softer, so it lands round instead of braking hard
  readonly property real clockStiffness: 680
  readonly property real clockDamping: 0.7
  // osd and lock prompt
  readonly property real bounce: 0.5

  // history group window
  readonly property int groupWindow: 3600000
}
