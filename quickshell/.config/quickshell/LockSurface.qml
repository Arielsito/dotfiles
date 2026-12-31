import QtQuick
import QtQuick.Effects
import Quickshell

Item {
  id: root
  property string output
  // the unlock copy: no field, no input
  property bool curtain: false
  // 0 = only the bar clock, 1 = the whole lock
  property real t: 1
  // the clock follows its own curve
  // warming up: drawn faintly with the clock wobbling, so the gpu is awake before anything moves
  property bool warm: false
  readonly property real ft: warm ? 0.97 + 0.03 * Lock.wob : curtain || Lock.bouncing ? Lock.flight : 1
  // after the bar has emptied
  readonly property real late: Math.max(0, (t - 0.35) / 0.65)
  // the field only on the focused screen; every screen if that one is gone
  readonly property bool here: Niri.focusedOutput === output || !Quickshell.screens.some(s => s.name === Niri.focusedOutput)
  readonly property bool main: !curtain && here

  SystemClock { id: clock; precision: SystemClock.Minutes }

  // wallpaper, blurred and darkened, rendered once
  Image {
    id: wall
    anchors.fill: parent
    source: Themes.url(Themes.current)
    // blurred anyway
    sourceSize.width: 480
    fillMode: Image.PreserveAspectCrop
    asynchronous: false
    visible: false
  }
  MultiEffect {
    id: bgBlur
    anchors.fill: parent
    opacity: root.late
    source: wall
    autoPaddingEnabled: false
    blurEnabled: true
    blur: 1
    blurMax: 64
    brightness: -0.2
    layer.enabled: true
  }

  // centerpiece: clock, date, message, then the field
  Column {
    id: col
    anchors.centerIn: parent
    opacity: Math.max(0, root.t * 2 - 1)
    spacing: 0

    // the clock's place; the clock itself flies
    Item {
      id: slot
      anchors.horizontalCenter: parent.horizontalCenter
      width: big.width
      height: big.height
    }
    Text {
      anchors.horizontalCenter: parent.horizontalCenter
      visible: !!Lock.message
      topPadding: 6
      text: Lock.message
      color: Theme.muted
      font.family: Theme.font
      font.pixelSize: Theme.fontSize
    }

    // privacy: only a count
    Text {
      anchors.horizontalCenter: parent.horizontalCenter
      visible: Notifs.waiting.length > 0
      topPadding: 10
      text: Notifs.waiting.length + (Notifs.waiting.length === 1 ? " notification" : " notifications")
      color: Theme.muted
      font.family: Theme.font
      font.pixelSize: Theme.fontLabel
    }
  }

  // the clock: the bar's sans clock grows into the serif one
  // measured without a window, the copy is built hidden
  TextMetrics {
    id: small
    text: big.text
    font.family: Theme.font
    font.features: { "tnum": 1 }
    font.pixelSize: Theme.fontSize
    font.weight: Font.DemiBold
  }
  TextMetrics {
    id: bigM
    text: big.text
    font: big.font
  }
  // frosted clock: the wallpaper, brighter, seen through the digits
  Item {
    id: clockLayer
    anchors.fill: parent
    visible: false
    layer.enabled: true
    Item {
      id: fly
      readonly property real s0: bigM.advanceWidth > 0 ? small.advanceWidth / bigM.advanceWidth : 1
      width: big.width
      height: big.height
      x: Math.round((root.width - width) / 2)
      y: (1 - root.ft) * ((Theme.attached ? 0 : Theme.barMargin) + Theme.barHeight / 2 - height / 2) + root.ft * (col.y + slot.y)
      scale: s0 + (1 - s0) * root.ft
      Text {
        id: big
        anchors.centerIn: parent
        opacity: Math.min(1, root.ft * 1.6)
        text: Settings.clock(clock.date)
        color: Qt.alpha(Theme.fg, 0.94)
        font.family: Theme.lockFont
        font.pixelSize: Math.round(root.height * 0.3)
        // exact curves; the default glyph cache shows corners this big
        renderType: Text.CurveRendering
      }
      Text {
        id: bar
        anchors.centerIn: parent
        opacity: Math.max(0, 1 - root.ft * 1.6)
        text: big.text
        color: Theme.fg
        font.family: Theme.font
        font.features: { "tnum": 1 }
        // drawn big and scaled down, so it stays sharp
        font.pixelSize: Math.max(1, Math.round(Theme.fontSize / fly.s0))
        renderType: Text.CurveRendering
        font.weight: Font.DemiBold
      }
    }
  }
  // soft shadow under the digits, blurred once and carried with the clock; the clock layers above cover its copy
  Item {
    z: 3
    x: fly.x
    y: fly.y
    width: fly.width
    height: fly.height
    scale: fly.scale
    opacity: root.late * big.opacity
    visible: opacity > 0
    layer.enabled: true
    layer.effect: MultiEffect {
      shadowEnabled: true
      shadowColor: Theme.shadow
      blurMax: 32
      shadowBlur: 1
      shadowVerticalOffset: Math.round(fly.height * 0.02)
    }
    Text {
      anchors.centerIn: parent
      text: big.text
      color: big.color
      font: big.font
      renderType: big.renderType
    }
  }
  // reuses the cached background blur
  MultiEffect {
    z: 3
    anchors.fill: parent
    source: bgBlur
    autoPaddingEnabled: false
    brightness: 0.45
    maskEnabled: true
    maskSource: clockLayer
    maskThresholdMin: 0.5
    // the full spread keeps the antialiased edge of the digits; less stair-steps curves
    maskSpreadAtMin: 1
    opacity: root.late
  }
  MultiEffect {
    z: 3
    anchors.fill: parent
    source: clockLayer
    autoPaddingEnabled: false
    // takes over from the bar clock in a blink, both ways
    opacity: (0.55 + 0.45 * (1 - root.late)) * (root.curtain && !root.warm ? Math.min(1, root.t / 0.04) : 1)
  }

  // the bar itself becomes the prompt: it shrinks to a lock, the dots grow it on the island spring
  Rectangle {
    id: pill
    z: 2
    // a wrong password's dots linger through the shake
    property int ghost: 0
    readonly property int count: Lock.opening ? Lock.held : Lock.buffer.length || ghost
    // bigger than the bar, it grows into this
    readonly property real size: Theme.barHeight + 10
    // never wider than the screen, once it has a size
    readonly property real goal: count ? Math.min(size + count * 20, root.width > 0 ? root.width - 2 * Theme.barMargin : Infinity) : size + 20
    property real shakeGoal: 0
    // the bar morphs into the prompt on the island spring, bounce included; back to the bar as soon as it unlocks
    property bool born: false
    Component.onCompleted: born = true
    // the unlock copy stays the prompt until the lock is gone, then heads for the bar
    readonly property bool prompt: !root.curtain || (!root.warm && root.t >= 0.4 && !(Lock.opening && !Lock.locked))
    // like the bar: the goal moves on the morph curve and the spring follows it
    property real m: prompt ? 1 : 0
    Behavior on m { NumberAnimation { duration: Theme.morph; easing.type: Easing.InOutCubic } }
    property real gwide: goal
    Behavior on gwide { NumberAnimation { duration: Theme.base; easing.type: Easing.OutCubic } }
    readonly property real topY: Theme.attached ? 0 : Theme.barMargin
    readonly property real gw: Lock.barWidth + (gwide - Lock.barWidth) * m
    readonly property real gy: topY + Theme.osdDrop * m
    readonly property real gh: Theme.barHeight + (size - Theme.barHeight) * m
    EdgeSpring {
      id: spring
      // other screens just follow; a new copy starts exactly on its goal
      snap: !root.here || !pill.born || root.warm
      damping: Theme.bounce
      goal: [-pill.gw / 2, pill.gw / 2, pill.gy, pill.gy + pill.gh, pill.shakeGoal]
    }
    readonly property real mid: Math.round(root.width / 2) + spring.edge[4]
    visible: root.here
    // overlaps the bar a little before it shrinks, so the two windows never show a gap
    // and on the way back it stays until its bounce is over
    opacity: root.t >= (Lock.opening ? 0.1 : 0.3) ? 1 : 0
    // whole pixels, both edges rounded together
    x: Math.round(mid + spring.edge[0])
    width: Math.round(mid + spring.edge[1]) - x
    // drops like the island does when it opens
    y: Math.round(spring.edge[2])
    height: Math.round(spring.edge[3]) - y
    radius: height / 2
    color: Theme.barBg
    layer.enabled: true
    layer.effect: IslandShadow {}

    Glyph {
      anchors.centerIn: parent
      name: "lock"
      color: Theme.fg
      opacity: pill.count || Lock.opening ? 0 : root.late
      scale: pill.count || Lock.opening ? 0.6 : 0.6 + 0.4 * root.late
      Behavior on opacity { enabled: !root.curtain; NumberAnimation { duration: Theme.base; easing.type: Easing.OutCubic } }
      Behavior on scale { enabled: !root.curtain; NumberAnimation { duration: Theme.base; easing.type: Easing.OutCubic } }
    }

    // keeps shrinking dots inside
    Item {
      id: well
      anchors.fill: parent
      anchors.margins: 4
      clip: true
      Row {
        id: dots
        x: Math.round((well.width - width) / 2)
        anchors.verticalCenter: parent.verticalCenter
        opacity: Lock.checking ? 0.45 : 1
        Behavior on opacity { NumberAnimation { duration: Theme.fast } }
        // the slots come from the pill's width, so dots and edges ride one spring
        Repeater {
          model: root.here ? (root.curtain ? Lock.held : 128) : 0
          Item {
            required property int index
            // unlocking: the dots shrink away while the prompt heads for the bar
            readonly property bool on: index < pill.count && !Lock.opening
            width: Math.max(0, Math.min(20, pill.width - pill.size - 20 * index))
            visible: width > 0.01
            height: 10
            Rectangle {
              anchors.centerIn: parent
              width: 10; height: 10; radius: 5
              color: Theme.fg
              scale: parent.on ? 1 : 0
              // unlocking: gone by the time the lock hands over
              Behavior on scale { NumberAnimation { duration: Lock.opening ? Theme.fast : Theme.base; easing.type: Lock.opening ? Easing.InCubic : Easing.OutBack } }
            }
          }
        }
      }
    }

    // wrong password: a short shake, then it empties
    property var steps: []
    Timer {
      id: step
      interval: 60
      repeat: true
      onTriggered: {
        if (pill.steps.length) {
          pill.shakeGoal = pill.steps[0];
          pill.steps = pill.steps.slice(1);
        } else {
          stop();
          pill.ghost = 0;
        }
      }
    }
    Connections {
      target: Lock
      function onFailed(dots) {
        if (!root.main)
          return;
        pill.ghost = dots;
        pill.steps = [-14, 11, -7, 4, 0];
        step.restart();
      }
    }
  }

  focus: !curtain
  Keys.onPressed: e => {
    e.accepted = true;
    if (curtain || Lock.checking)
      return;
    if (e.key === Qt.Key_Return || e.key === Qt.Key_Enter)
      Lock.submit();
    else if (e.key === Qt.Key_Escape)
      Lock.buffer = "";
    else if (e.key === Qt.Key_Backspace)
      Lock.buffer = Lock.buffer.slice(0, -1);
    // printable text; AltGr may come as Ctrl+Alt, a lone Ctrl or Alt is a shortcut
    else if (e.text && !/[\x00-\x1f\x7f]/.test(e.text) && [0, Qt.ControlModifier | Qt.AltModifier].includes(e.modifiers & (Qt.ControlModifier | Qt.AltModifier)) && Lock.buffer.length < 128)
      Lock.buffer += e.text;
  }
}
