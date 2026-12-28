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

  // motion: every animation picks one of these; speed from settings
  readonly property int quick: Math.round(120 * Settings.speed)
  readonly property int fast: Math.round(150 * Settings.speed)
  readonly property int base: Math.round(250 * Settings.speed)
  readonly property int morph: Math.round(300 * Settings.speed)
  readonly property int drum: Math.round(320 * Settings.speed)
  readonly property int pulse: 1600
  // hold to confirm
  readonly property int hold: 900
  // how far the island drops when it opens
  readonly property real osdDrop: 5
  // lock: the clock flying between the bar and the center
  readonly property int lockMorph: Math.round(480 * Settings.speed)
  // idle, minutes
  readonly property int idleDim: Settings.idleDim
  readonly property int idleLock: Settings.idleLock
  readonly property int idleOff: Settings.idleOff
  readonly property int idleSuspend: Settings.idleSuspend
  readonly property int rebound: Math.round(450 * Settings.speed)
  // reduced motion: the island fades in in its new shape
  readonly property int swapIn: Math.round(150 * Settings.speed)
  // list rows: cascade in, clear-all stagger
  readonly property int cascade: Math.round(40 * Settings.speed)
  readonly property int stagger: Math.round(50 * Settings.speed)
  // island edges
  readonly property real stiffness: 1600 / (Settings.speed * Settings.speed)
  readonly property real damping: 1.4
  // lock clock landing: softer, so it lands round instead of braking hard
  readonly property real clockStiffness: 680 / (Settings.speed * Settings.speed)
  readonly property real clockDamping: Settings.reduced ? 1 : 0.7
  // osd and lock prompt
  readonly property real bounce: Settings.reduced ? 1 : 0.5

  // history group window
  readonly property int groupWindow: Settings.groupWindow
}
