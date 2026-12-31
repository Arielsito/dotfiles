import QtQuick
import Quickshell
import Quickshell.Wayland
import Quickshell.Widgets

PanelWindow {
  id: root
  required property var modelData
  screen: modelData

  anchors {
    top: true
    left: true
    right: true
  }

  // content cross-fade
  component Fader: QtObject {
    property bool on
    property real v: on ? 1 : 0
    Behavior on v {
      enabled: root.split > 0
      NumberAnimation { duration: Theme.fast; easing.type: Easing.OutCubic }
    }
  }

  // window height: jumps once, shrinks when closed
  implicitHeight: winHeight
  // island sizes
  readonly property real osdH: 44
  readonly property real corner: 28
  readonly property real gooK: 14
  readonly property real appPad: 16
  readonly property real osdPad: 20

  readonly property real idleHeight: Theme.barMargin + osdDrop + osdH + 12
  property real winHeight: idleHeight
  function fitWindow() {
    // history: its tallest up front, a resize mid-expand stalls frames
    const need = Theme.barMargin + osdDrop + Math.max(osdTarget, osdHeight, content === "history" ? history.maxHeight : 0) + pad + (dropKind ? dropGap + dropTargetH : 0) + 12;
    // 100 px steps
    if (need > winHeight)
      winHeight = Math.ceil(need / 100) * 100;
  }
  onOsdTargetChanged: fitWindow()
  onDropTargetHChanged: fitWindow()
  onSplitChanged: {
    if (split === 0 && !opened)
      winHeight = idleHeight;
  }
  exclusiveZone: Theme.attached ? Theme.barHeight : Theme.barHeight + Theme.barMargin
  color: "transparent"
  // auth: above fullscreen windows
  WlrLayershell.layer: authing ? WlrLayer.Overlay : WlrLayer.Top
  WlrLayershell.keyboardFocus: picking || reading || controlling || timing || monthing || powering || capturing || hubbing || listening || authing ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None
  mask: Region {
    item: mid
    Region { item: leftCircle }
    Region { item: rightCircle }
    Region { item: drop }
    // closed: takes no clicks
    Region { item: root.sideT > 0 ? side : null }
    Region { item: topEdge }
  }

  SystemClock {
    id: clock
    precision: SystemClock.Minutes
  }

  // island content
  readonly property bool picking: Themes.open && Themes.output === screen.name
  readonly property bool reading: Notifs.open && Shell.output === screen.name
  readonly property bool controlling: Control.open && Shell.output === screen.name
  readonly property bool hubbing: Hub.open && Shell.output === screen.name
  readonly property bool timing: Shell.mode === "timer" && Shell.output === screen.name
  readonly property bool monthing: Shell.mode === "month" && Shell.output === screen.name
  readonly property bool powering: Shell.mode === "power" && Shell.output === screen.name
  readonly property bool capturing: Capture.open && Shell.output === screen.name
  // capture: out of the way while an area is dragged
  property real dragFade: capturing && Capture.dragging ? 0 : 1
  Behavior on dragFade { NumberAnimation { duration: Theme.base; easing.type: Easing.OutCubic } }
  readonly property bool listening: Shell.mode === "player" && Shell.output === screen.name
  readonly property bool authing: Shell.mode === "auth" && Shell.output === screen.name
  readonly property bool notifying: Notifs.active && !picking && !reading && !controlling && !hubbing && !timing && !monthing && !powering && !capturing && !listening && !authing
  readonly property bool barHovered: midHover.hovered || topHover.hovered || leftHover.hovered || statusHover.hovered
  // hover grows the pill once landed, a click opens the hub
  property real grow: barHovered && !opened && split === 0 ? 1 : 0
  Behavior on grow { NumberAnimation { duration: Theme.base; easing.type: Easing.OutCubic } }
  function openHub() { if (!opened) Hub.toggle(screen.name); }
  // center click: stops a recording, else the hub
  property bool held: false
  onBarHoveredChanged: if (!barHovered) held = false
  function tapCenter() {
    if (Control.recording) {
      Control.toggleRecord();
      held = true;
    } else if (!held) {
      openHub();
    }
  }
  function overCenter(x) { return x >= shape.x + mid.x && x <= shape.x + mid.x + mid.width; }
  property string content: "osd"
  property string latest: "osd"
  function pick() {
    if (picking)
      content = "themes";
    else if (reading)
      content = "history";
    else if (controlling)
      content = "control";
    else if (hubbing)
      content = "hub";
    else if (timing)
      content = "timer";
    else if (monthing)
      content = "month";
    else if (authing)
      content = "auth";
    else if (powering)
      content = "power";
    else if (capturing)
      content = "capture";
    else if (listening)
      content = "player";
    else if (notifying && (latest === "app" || !Osd.active))
      content = "app";
    else if (Osd.active)
      content = "osd";
  }
  onPickingChanged: {
    pick();
    if (picking)
      picker.forceActiveFocus();
  }
  onReadingChanged: {
    pick();
    fitWindow();
    if (reading)
      history.forceActiveFocus();
  }
  onControllingChanged: {
    pick();
    syncSide();
    if (controlling)
      control.forceActiveFocus();
  }
  onHubbingChanged: {
    pick();
    if (hubbing)
      hub.forceActiveFocus();
  }
  onTimingChanged: {
    pick();
    if (timing)
      timer.forceActiveFocus();
  }
  onMonthingChanged: {
    pick();
    if (monthing)
      month.forceActiveFocus();
  }
  onAuthingChanged: {
    pick();
    if (authing)
      auth.forceActiveFocus();
  }
  onPoweringChanged: {
    pick();
    if (powering)
      power.forceActiveFocus();
  }
  onCapturingChanged: {
    pick();
    if (capturing)
      capture.forceActiveFocus();
  }
  onListeningChanged: {
    pick();
    if (listening)
      player.forceActiveFocus();
  }
  onNotifyingChanged: pick()
  Connections {
    target: Osd
    function onActiveChanged() {
      if (Osd.active)
        root.latest = "osd";
      root.pick();
    }
  }
  Connections {
    target: Notifs
    function onCurrentChanged() {
      if (Notifs.current)
        root.latest = "app";
      root.pick();
    }
  }

  // one shape, no side pills
  // shape: animates only while out
  property real whole: content === "osd" ? 0 : 1
  Behavior on whole {
    enabled: root.split > 0 && !Settings.reduced
    NumberAnimation { duration: Theme.morph; easing.type: Easing.InOutCubic }
  }

  readonly property bool opened: Osd.active || picking || reading || controlling || notifying || hubbing || timing || monthing || powering || capturing || listening || authing
  property real split: opened ? 1 : 0
  Behavior on split { enabled: !Settings.reduced; NumberAnimation { duration: Theme.morph; easing.type: Easing.InOutCubic } }

  onOpenedChanged: { fitWindow(); held = false; swap(); }

  readonly property real h: Theme.barHeight + 6 * grow
  readonly property real sideBase: Math.max(statusArea.implicitWidth, leftArea.implicitWidth) + 22
  readonly property real sideWidth: Math.max(h, sideBase + grow * 6)
  // how far the side centers move on grow
  readonly property real growShift: 3 * grow + (sideWidth - Math.max(Theme.barHeight, sideBase)) / 2
  readonly property real osdTarget: content === "themes" ? picker.implicitHeight
                                  : content === "history" ? history.implicitHeight
                                  : content === "control" ? control.implicitHeight
                                  : content === "hub" ? hub.implicitHeight
                                  : content === "timer" ? timer.implicitHeight
                                  : content === "month" ? month.implicitHeight
                                  : content === "power" ? power.implicitHeight
                                  : content === "auth" ? auth.implicitHeight
                                  : content === "capture" ? capture.implicitHeight
                                  : content === "player" ? player.implicitHeight
                                  : content === "app" ? notif.implicitHeight : osdH
  property real osdHeight: osdTarget
  Behavior on osdHeight {
    enabled: root.split > 0 && !history.resizing && !Settings.reduced
    NumberAnimation { duration: Theme.base; easing.type: Easing.OutCubic }
  }
  readonly property real osdDrop: Theme.osdDrop
  readonly property real hide: whole * split
  // all content fades in over the last 40% of the morph, out over the first 20%
  property real fadeAt: opened ? 0.6 : 0.8
  Behavior on fadeAt { enabled: !Settings.reduced; NumberAnimation { duration: Theme.fast } }
  readonly property real contentIn: Math.max(0, (split - fadeAt) / (1 - fadeAt))
  // tucked until bar height
  readonly property real tuck: Math.min(1, Math.max(hide * 2.5, whole * (mid.height - h) / 12))
  readonly property real tuckX: 12 * tuck
  readonly property real tuckY: h / 2 * tuck
  // side content: tuck can drop in one frame
  property real sideShow: 1 - tuck
  // back in quicker than out: the pill isn't left empty once it lands
  Behavior on sideShow { enabled: !Settings.reduced; NumberAnimation { duration: root.tuck > 0 ? Theme.base : Theme.fast; easing.type: Easing.OutCubic } }
  // lock
  readonly property real lockShow: Lock.locked ? 0 : Lock.curtain ? 1 - Math.min(1, Lock.show / 0.04) : 1
  readonly property real overlap: (h / 2) * (1 - split)
  // rec
  property real recFade: Control.recording ? 1 : 0
  // sequential: never both at once
  Behavior on recFade { NumberAnimation { duration: Theme.base } }
  // 12 h: AM/PM beside the time
  property real merOn: Settings.ampm ? 1 : 0
  Behavior on merOn { NumberAnimation { duration: Theme.base; easing.type: Easing.OutCubic } }
  readonly property real merW: merOn * (4 + pillMer.implicitWidth)
  property real centerW: Control.recording ? recRow.implicitWidth : clockText.implicitWidth + (Settings.ampm ? 4 + pillMer.implicitWidth : 0)
  Behavior on centerW { NumberAnimation { id: centerMorph; duration: Theme.base; easing.type: Easing.OutCubic; onStarted: root.centerMoving = true; onStopped: if (!springs.running) root.centerMoving = false } }
  property bool centerMoving: false
  readonly property real idleWidth: centerW + 2 * Theme.spacing + 6 * grow
  property real osdWidth: content === "themes" ? picker.implicitWidth
                        : content === "history" ? history.implicitWidth
                        : content === "control" ? control.implicitWidth
                        : content === "hub" ? hub.implicitWidth
                        : content === "timer" ? timer.implicitWidth
                        : content === "month" ? month.implicitWidth
                        : content === "power" ? power.implicitWidth
                        : content === "auth" ? auth.implicitWidth
                        : content === "capture" ? capture.implicitWidth
                        : content === "player" ? player.implicitWidth
                        : content === "app" ? notif.implicitWidth + 2 * appPad
                        : (Osd.kind === "notice" ? notice.implicitWidth : osd.implicitWidth) + 2 * osdPad
  Behavior on osdWidth {
    enabled: root.split > 0 && !Settings.reduced
    NumberAnimation { duration: Theme.base; easing.type: Easing.OutCubic }
  }
  readonly property real midWidth: idleWidth + (osdWidth - idleWidth) * split

  // split morph: the pills detach from the middle
  readonly property real splitSpan: 2 * sideWidth + 16 * split + midWidth
  // whole morph: the whole bar becomes the shape
  readonly property real idleSpan: 2 * sideWidth + idleWidth
  readonly property real wholeSpan: idleSpan + (osdWidth - idleSpan) * split
  readonly property real span: splitSpan + (wholeSpan - splitSpan) * whole
  // lock: the bar empties first, then the lock's copy of it shrinks to the prompt
  // on the way out it waits for the copy's bounce, then refills
  readonly property real lockFade: Lock.locked ? 1 : Lock.curtain ? Math.min(1, Lock.show / (Lock.opening ? 0.1 : 0.3)) : 0
  // lock: the prompt grows from this
  Binding {
    target: Lock
    property: "barWidth"
    // the resting width, even while a morph is still closing
    value: root.idleSpan
    restoreMode: Binding.RestoreNone
    when: (!Niri.focusedOutput || Niri.focusedOutput === screen.name) && !Lock.curtain && !Lock.locked
  }
  readonly property real midW: (midWidth + 2 * overlap) * (1 - whole) + wholeSpan * whole
  readonly property real goo: gooK * Math.sin(Math.PI * split)
  // hover grows it mostly down, like the osd
  readonly property real restTop: Theme.attached ? Theme.barMargin * split : Theme.barMargin
  readonly property real top: restTop - 1.5 * grow
  readonly property real kTop: Theme.attached ? 12 * (1 - split) : 0
  readonly property real pad: 24
  // half the shape the pills need, whole pixels
  readonly property real sideEdge: Math.ceil(span / 2 + padX)
  // side panel room
  readonly property real padX: pad + (controlling || sideT > 0 ? sideW + dropGap : 0)

  // side panel
  // narrow screens
  readonly property real sideW: Math.round(Math.max(0, Math.min(control.implicitWidth * 2 / 3, (width - control.implicitWidth) / 2 - dropGap - Theme.barMargin)))
  property string sideShown: ""
  // wifi and power open left
  function leftKind(k) { return k === "wifi" || k === "power" || k === "night"; }
  readonly property bool sideLeft: leftKind(sideShown)
  readonly property bool sideWanted: controlling && Control.panel !== ""
  readonly property bool sideOut: sideWanted && leftKind(Control.panel) === sideLeft && sideShown !== ""
  property real sideT: sideOut ? 1 : 0
  Behavior on sideT { enabled: !Settings.reduced; NumberAnimation { duration: Theme.base; easing.type: Easing.InOutCubic } }
  // content once full width
  property real sideIn: sideOut && sideT > 0.97 ? 1 : 0
  Behavior on sideIn { NumberAnimation { duration: root.sideOut ? Theme.quick : Theme.quick / 2; easing.type: Easing.OutCubic } }
  onSideTChanged: if (sideT === 0) syncSide()

  // side pop
  property real sidePop: 1
  onSideOutChanged: {
    sidePopAnim.stop();
    sidePopSettle.stop();
    if (Settings.reduced)
      sidePop = 1;
    else
      (sideOut ? sidePopAnim : sidePopSettle).start();
  }
  NumberAnimation { id: sidePopSettle; target: root; property: "sidePop"; to: 1; duration: Theme.fast; easing.type: Easing.OutCubic }
  SequentialAnimation {
    id: sidePopAnim
    PauseAnimation { duration: Theme.base * 0.57 }
    NumberAnimation { target: root; property: "sidePop"; to: 1.03; duration: Theme.base * 0.43; easing.type: Easing.OutQuad }
    NumberAnimation { target: root; property: "sidePop"; to: 1; duration: Theme.base; easing.type: Easing.OutBack; easing.overshoot: 2 }
  }

  function syncSide() {
    if (!controlling || !Control.panel || Control.panel === sideShown)
      return;
    // same side: fade, swap
    if (sideT > 0 && leftKind(Control.panel) === sideLeft)
      sideSwap.restart();
    else if (sideT === 0)
      sideShown = Control.panel;
  }
  property real sideFade: 1
  SequentialAnimation {
    id: sideSwap
    NumberAnimation { target: root; property: "sideFade"; to: 0; duration: Theme.fast; easing.type: Easing.InCubic }
    ScriptAction { script: root.sideShown = Control.panel || root.sideShown }
    NumberAnimation { target: root; property: "sideFade"; to: 1; duration: Theme.fast; easing.type: Easing.OutCubic }
  }
  Connections {
    target: Control
    function onPanelChanged() { root.syncSide(); }
  }

  // droplet: critical and osd during a mode
  readonly property bool critDrop: Notifs.critical && (picking || controlling || hubbing || timing || monthing || powering || capturing || listening || authing)
  readonly property string dropKind: !(picking || reading || controlling || hubbing || timing || monthing || powering || capturing || listening || authing) ? ""
                                   : Osd.active && (latest === "osd" || !critDrop) ? "osd"
                                   : critDrop ? "app" : ""
  readonly property bool dropping: dropKind !== ""
  property string dropShown: "osd"
  onDropKindChanged: {
    if (dropKind)
      dropShown = dropKind;
    fitWindow();
  }
  property real drip: dropping ? 1 : 0
  Behavior on drip { enabled: !Settings.reduced; NumberAnimation { duration: Theme.morph; easing.type: Easing.InOutCubic } }
  readonly property real dropIn: Math.max(0, (drip - 0.6) / 0.4)
  readonly property real dropGap: 8
  readonly property real dropTargetW: dropShown === "app" ? dropNotif.implicitWidth + 2 * appPad
                                    : (Osd.kind === "notice" ? dropNotice.implicitWidth : dropOsd.implicitWidth) + 2 * osdPad
  readonly property real dropTargetH: dropShown === "app" ? dropNotif.implicitHeight : osdH
  property real dropW: dropTargetW
  property real dropH: dropTargetH
  Behavior on dropW {
    enabled: root.drip > 0 && !Settings.reduced
    NumberAnimation { duration: Theme.base; easing.type: Easing.OutCubic }
  }
  Behavior on dropH {
    enabled: root.drip > 0 && !Settings.reduced
    NumberAnimation { duration: Theme.base; easing.type: Easing.OutCubic }
  }

  // hover up to the screen's edge
  Item {
    id: topEdge
    x: shape.x + leftCircle.x
    width: rightCircle.x + rightCircle.width - leftCircle.x
    height: root.opened ? 0 : Math.max(0, shape.y + mid.y)
    HoverHandler { id: topHover; cursorShape: Qt.PointingHandCursor }
    TapHandler { onTapped: p => root.overCenter(p.position.x + topEdge.x) ? root.tapCenter() : root.held || root.openHub() }
  }

  // reduced motion: no morph; the island jumps to its new shape and fades in
  property real swapIn: 1
  property bool wasOpen: false
  function swap() {
    const was = wasOpen;
    wasOpen = opened;
    if (!Settings.reduced || (!opened && !was))
      return;
    swapIn = 0.05;
    swapT = 0;
    swapping.start();
  }
  // only a new mode fades; panels inside change in place
  onContentChanged: swap()
  property real swapT: 1

  Item {
    id: shape
    // reduced motion: fade in
    FrameAnimation {
      id: swapping
      onTriggered: {
        root.swapT = Math.min(1, root.swapT + Math.min(frameTime, 1 / 30) * 1000 / Math.max(1, Theme.swapIn));
        root.swapIn = 0.05 + 0.95 * (1 - Math.pow(1 - root.swapT, 3));
        if (root.swapT >= 1)
          stop();
      }
    }
    // lock: the lock's copy takes over once the bar is empty
    // overlaps the copy's pill only a moment, so the two windows never leave a gap and its bounce stays visible
    opacity: (Lock.locked || (Lock.curtain && Lock.show >= (Lock.opening ? 0.12 : 0.4)) ? 0 : 1) * root.dragFade
    // whole pixels
    x: Math.round((parent.width - width) / 2)
    y: Math.round(root.top - root.pad)
    height: Math.ceil(Math.max(root.osdDrop + root.osdHeight + 2 * root.pad + (root.dropping || root.drip > 0 ? root.dropGap + root.dropH : 0), mid.y + mid.height + root.pad))
    // never narrower than the springing middle or the droplet, like the height
    width: 2 * Math.max(root.sideEdge, Math.ceil(Math.max(Math.max(-mid.edge[0], mid.edge[1]) + root.pad,
                                                              root.dropping || root.drip > 0 ? root.dropW / 2 + root.pad : 0)))

    layer.enabled: true
    layer.effect: IslandShadow { opacity: root.swapIn }

    ShaderEffect {
      id: goo
      anchors.fill: parent
      fragmentShader: Qt.resolvedUrl("shaders/goo.frag.qsb")

      property size size: Qt.size(width, height)
      property vector4d boxA: Qt.vector4d(leftCircle.x, leftCircle.y, leftCircle.width, leftCircle.height)
      property vector4d boxB: Qt.vector4d(mid.x, mid.y, mid.width, mid.height)
      property vector4d boxC: Qt.vector4d(rightCircle.x, rightCircle.y, rightCircle.width, rightCircle.height)
      property real radA: root.h / 2
      property real radB: Math.min(mid.height / 2, root.corner) * (root.split + (1 - root.split) * root.whole)
      property real radC: root.h / 2
      property real k: root.goo
      property vector4d ceiling: Theme.attached ? Qt.vector4d(0, root.pad - root.top - 100, shape.width, 100)
                                                : Qt.vector4d(0, 0, 0, 0)
      property real kTop: root.kTop
      // droplet box
      property vector4d boxD: root.drip > 0 ? Qt.vector4d(drop.x, drop.y, drop.width, drop.height) : Qt.vector4d(0, 0, 0, 0)
      property real radD: Math.min(drop.height / 2, root.corner)
      property real kD: root.gooK * Math.sin(Math.PI * root.drip)
      property color color: Theme.barBg
      property vector4d boxE: root.sideT > 0 ? Qt.vector4d(side.x, side.y, side.width, side.height) : Qt.vector4d(0, 0, 0, 0)
      property real radE: root.corner
      property real kE: root.gooK * Math.sin(Math.PI * root.sideT)
    }

    // middle
    Item {
      id: mid
      // bounce: one spring per edge
      EdgeSpring {
        id: springs
        goal: [-root.midW / 2, root.midW / 2, root.pad + root.osdDrop * root.split,
               root.pad + root.osdDrop * root.split + root.h + (root.osdHeight - root.h) * root.split]
        // closed: snap
        snap: root.split === 0 && !root.centerMoving || Settings.reduced
        onRunningChanged: if (!running && !centerMorph.running) root.centerMoving = false
        // group opening: follow directly
        follow: history.resizing ? 3 : -1
        // closing: no overshoot
        settle: !root.opened
        damping: root.content === "osd" ? Theme.bounce : Theme.damping
      }
      readonly property var edge: springs.edge
      x: shape.width / 2 + edge[0]
      y: edge[2]
      width: edge[1] - edge[0]
      // never thinner than the idle pill
      height: Math.max(edge[3] - edge[2], root.h)
      clip: true

      // only the content under the pointer holds its timer
      HoverHandler { id: midHover; cursorShape: root.opened ? Qt.ArrowCursor : Qt.PointingHandCursor }
      TapHandler { enabled: !root.opened; onTapped: root.tapCenter() }
      Binding {
        target: Osd
        property: "hovered"
        when: midHover.hovered || dropHover.hovered
        value: (midHover.hovered && root.content === "osd") || (dropHover.hovered && root.dropShown === "osd")
      }
      Binding {
        target: Notifs
        property: "hovered"
        when: midHover.hovered || dropHover.hovered
        value: (midHover.hovered && root.content === "app") || (dropHover.hovered && root.dropShown === "app")
      }

      Text {
        id: clockText
        // pinned on screen
        x: Math.round(shape.parent.width / 2 - (width + root.merW) / 2) - shape.x - mid.x
        y: Math.round(root.restTop + Theme.barHeight / 2 - height / 2) - shape.y - mid.y
        opacity: root.lockShow * Math.max(0, 1 - 2 * root.recFade) * (root.content === "hub" ? (bigClock.t > 0 ? 0 : 1) : Math.max(0, 1 - (bigBat.visible ? 5 : 2) * root.split))
        text: Settings.clock(clock.date)
        color: Theme.fg
        font.family: Theme.font
        font.features: { "tnum": 1 }
        font.pixelSize: Theme.fontSize
        font.weight: Font.DemiBold
      }
      // am/pm
      Text {
        id: pillMer
        x: clockText.x + clockText.width + 4
        y: clockText.y
        opacity: clockText.opacity * root.merOn
        visible: opacity > 0
        text: Qt.formatDateTime(clock.date, "AP")
        color: Theme.fg
        font.family: Theme.font
        font.pixelSize: Theme.fontSize
        font.weight: Font.Medium
      }

      // rec
      Row {
        id: recRow
        x: Math.round(shape.parent.width / 2 - width / 2) - shape.x - mid.x
        y: Math.round(root.restTop + Theme.barHeight / 2 - height / 2) - shape.y - mid.y
        spacing: 6
        opacity: root.lockShow * Math.max(0, 2 * root.recFade - 1) * Math.max(0, 1 - 2 * root.split)
        visible: opacity > 0
        Item {
          id: recDot
          width: 8
          height: recTime.height
          // hover: stop
          readonly property bool stop: (midHover.hovered || topHover.hovered && root.overCenter(topHover.point.position.x + topEdge.x)) && !root.opened
          Rectangle {
            visible: !bigDot.visible
            anchors.centerIn: parent
            width: 8
            height: 8
            radius: recDot.stop ? 2 : 4
            Behavior on radius { NumberAnimation { duration: Theme.fast; easing.type: Easing.OutCubic } }
            color: Theme.rec
          }
        }
        Text {
          id: recTime
          text: Control.recTime
          color: Theme.fg
          font.family: Theme.font
          font.features: { "tnum": 1 }
          font.pixelSize: Theme.fontSize
          font.weight: Font.DemiBold
        }
      }

      // contents inside the island's rounded corners
      ClippingRectangle {
        width: Math.round(mid.width)
        height: Math.round(mid.height)
        radius: goo.radB
        color: "transparent"
        // contents, pinned on screen
        Item {
          id: stage
          x: Math.round(shape.parent.width / 2) - shape.x - mid.x
          y: Math.round(shape.y + root.pad + root.osdDrop) - shape.y - mid.y
          height: root.osdH

          OsdContent {
            id: osd
            anchors.centerIn: parent
            Fader { id: fade1; on: root.content === "osd" && Osd.kind !== "notice" }
            opacity: fade1.v * root.contentIn
            visible: opacity > 0
          }

          // rounded clip, on whole pixels
          ClippingRectangle {
            id: pickClip
            x: Math.round(-stage.x)
            y: Math.round(-stage.y)
            width: Math.round(mid.width)
            height: Math.round(mid.height)
            radius: goo.radB
            color: "transparent"
            visible: picker.opacity > 0
            ThemePicker {
              id: picker
              x: Math.round(-width / 2) - pickClip.x
              y: -pickClip.y
              width: implicitWidth
              height: implicitHeight
              Fader { id: fade2; on: root.content === "themes" }
              opacity: fade2.v * root.contentIn
              textIn: Math.max(0, Math.min(1, (pickClip.width - 0.9 * width) / (0.1 * width)))
              visible: opacity > 0
            }
          }

          NoticeContent {
            id: notice
            anchors.centerIn: parent
            Fader { id: fade3; on: root.content === "osd" && Osd.kind === "notice" }
            opacity: fade3.v * root.contentIn
            visible: opacity > 0
          }

          ControlCenter {
            id: control
            showBattery: false
            // battery labels
            Fader { id: landed; on: bigBat.t >= 0.99 }
            batIn: bigBat.t >= 0.99 ? landed.v : 0
            anchors.horizontalCenter: parent.horizontalCenter
            width: implicitWidth
            height: implicitHeight
            Fader { id: fade4; on: root.content === "control" }
            opacity: fade4.v * root.contentIn
            visible: opacity > 0
          }

          HistoryPanel {
            id: history
            anchors.horizontalCenter: parent.horizontalCenter
            width: implicitWidth
            height: implicitHeight
            Fader { id: fade5; on: root.content === "history" }
            opacity: fade5.v * root.contentIn
            visible: opacity > 0
          }

          HubPanel {
            id: hub
            lendTimer: bigTimer.visible
            showTime: Control.recording
            today: clock.date
            anchors.horizontalCenter: parent.horizontalCenter
            width: implicitWidth
            height: implicitHeight
            Fader { id: fade7; on: root.content === "hub" }
            opacity: fade7.v * root.contentIn
            visible: opacity > 0
          }

          TimerPanel {
            id: timer
            anchors.horizontalCenter: parent.horizontalCenter
            width: implicitWidth
            height: implicitHeight
            Fader { id: fade8; on: root.content === "timer" }
            opacity: fade8.v * root.contentIn
            visible: opacity > 0
          }

          MonthPanel {
            id: month
            today: clock.date
            anchors.horizontalCenter: parent.horizontalCenter
            width: implicitWidth
            height: implicitHeight
            Fader { id: fade9; on: root.content === "month" }
            opacity: fade9.v * root.contentIn
            visible: opacity > 0
          }

          PowerPanel {
            id: power
            anchors.horizontalCenter: parent.horizontalCenter
            width: implicitWidth
            height: implicitHeight
            Fader { id: fade10; on: root.content === "power" }
            opacity: fade10.v * root.contentIn
            visible: opacity > 0
          }

          AuthPanel {
            id: auth
            anchors.horizontalCenter: parent.horizontalCenter
            width: implicitWidth
            height: implicitHeight
            Fader { id: fade13; on: root.content === "auth" }
            opacity: fade13.v * root.contentIn
            visible: opacity > 0
          }

          CapturePanel {
            id: capture
            anchors.horizontalCenter: parent.horizontalCenter
            width: implicitWidth
            height: implicitHeight
            Fader { id: fade12; on: root.content === "capture" }
            opacity: fade12.v * root.contentIn
            visible: opacity > 0
          }

          PlayerPanel {
            id: player
            anchors.horizontalCenter: parent.horizontalCenter
            width: implicitWidth
            height: implicitHeight
            Fader { id: fade11; on: root.content === "player" }
            opacity: fade11.v * root.contentIn
            visible: opacity > 0
          }

          // growing time
          Text {
            id: bigClock
            readonly property real t: root.content === "hub" || fade7.v > 0 ? root.split : 0
            visible: t > 0 && opacity > 0
            // recording: the hub's own time takes over
            opacity: fade7.v * (1 - root.recFade)
            scale: 1 + (hub.day.timeSize / Theme.fontSize - 1) * t
            transformOrigin: Item.TopLeft
            x: (clockText.x - stage.x) * (1 - t) + (hub.x + hub.day.x + hub.day.timeX) * t
            y: (clockText.y - stage.y) * (1 - t) + (hub.y + hub.day.y + hub.day.timeY) * t
            text: Settings.clock(clock.date)
            color: Theme.fg
            font.family: Theme.font
            font.features: { "tnum": 1 }
            font.pixelSize: Theme.fontSize
            font.weight: Font.DemiBold
          }

          // am/pm: pill -> above the hub's date, turning accent
          Text {
            readonly property real t: bigClock.t
            visible: t > 0 && opacity > 0
            opacity: fade7.v * root.merOn * (1 - root.recFade)
            x: (pillMer.x - stage.x) * (1 - t) + (hub.x + hub.day.x + hub.day.merX) * t
            y: (pillMer.y - stage.y) * (1 - t) + (hub.y + hub.day.y + hub.day.merY) * t
            text: pillMer.text
            color: Qt.rgba(Theme.fg.r + (Theme.accent.r - Theme.fg.r) * t, Theme.fg.g + (Theme.accent.g - Theme.fg.g) * t, Theme.fg.b + (Theme.accent.b - Theme.fg.b) * t, 1)
            font: pillMer.font
          }

          // flying rec dot: pill -> hub time
          Rectangle {
            id: bigDot
            readonly property real t: root.recFade > 0 && (root.content === "hub" || fade7.v > 0) ? root.split : 0
            readonly property real size: 8 + 2 * t
            visible: t > 0 && opacity > 0
            opacity: fade7.v * root.recFade
            width: size
            height: size
            radius: size / 2
            color: Theme.rec
            x: (recRow.x + recDot.x + 4 - stage.x) * (1 - t) + (hub.x + hub.day.x + hub.day.recX) * t - size / 2
            y: (recRow.y + recDot.y + recDot.height / 2 - stage.y) * (1 - t) + (hub.y + hub.day.y + hub.day.recY) * t - size / 2
          }

          // flying countdown: left pill <-> hub
          Text {
            id: bigTimer
            readonly property real t: (root.content === "hub" || fade7.v > 0) && Countdown.active ? root.split : 0
            visible: t > 0 && opacity > 0
            opacity: fade7.v
            x: (leftCircle.x + leftArea.x + pillTimer.x + pillTimer.inset + pillCount.x - mid.x - stage.x) * (1 - t) + (hub.x + hub.timerX) * t
            y: (leftCircle.y + leftArea.y + pillTimer.y + pillCount.y - mid.y - stage.y) * (1 - t) + (hub.y + hub.timerY) * t
            text: Countdown.text
            color: Countdown.paused ? Theme.muted : Theme.accent
            font.family: Theme.font
            font.features: { "tnum": 1 }
            font.pixelSize: Theme.fontSize
            font.weight: Font.DemiBold
          }

          // flying battery; on the way back it fades with the morph, before the mid clip cuts it
          BatteryIcon {
            id: bigBat
            readonly property real t: root.content === "control" || fade4.v > 0 ? root.split : 0
            visible: Osd.hasBattery && t > 0 && opacity > 0
            opacity: fade4.v * (root.controlling ? 1 : t * t)
            level: Osd.batLevel
            charging: Osd.plugged
            x: (rightCircle.x + statusArea.x + statusArea.battery.x - mid.x - stage.x) * (1 - t) + (control.x + control.batX) * t
            y: (rightCircle.y + statusArea.y + statusArea.battery.y - mid.y - stage.y) * (1 - t) + (control.y + control.batY) * t
          }

          NotifContent {
            id: notif
            anchors.horizontalCenter: parent.horizontalCenter
            width: implicitWidth
            height: implicitHeight
            Fader { id: fade6; on: root.content === "app" }
            opacity: fade6.v * root.contentIn
            visible: opacity > 0
          }
        }
      }

      // new notifications badge
      Badge {
        readonly property real r: Math.min(parent.height / 2, root.corner)
        // pill: fixed inset; panels: on the corner's curve
        readonly property real inset: r < parent.height / 2 ? r - (r - 17) / Math.SQRT2 : 13
        lit: Notifs.unseen && (root.picking || root.reading || root.controlling || root.hubbing || root.timing || root.monthing || root.powering || root.capturing || root.listening || root.authing)
        count: Notifs.waiting.length
        x: parent.width - inset - width / 2
        y: inset - height / 2
      }
    }

    // side panel
    Item {
      id: side
      readonly property real baseW: root.sideW * (0.5 + 0.5 * root.sideT)
      // pop: outward and up/down
      width: baseW * root.sidePop
      height: mid.height * (0.6 + 0.4 * root.sideT) * root.sidePop
      x: root.sideLeft ? mid.x - (baseW + root.dropGap) * root.sideT - baseW * (root.sidePop - 1)
                       : mid.x + mid.width - baseW + (baseW + root.dropGap) * root.sideT
      y: mid.y + (mid.height - height) / 2
      clip: true
      enabled: root.sideT === 1

      // pinned
      SidePanel {
        width: root.sideW
        height: mid.height
        x: Math.round(root.sideLeft ? mid.x - root.sideW - root.dropGap : mid.x + mid.width + root.dropGap) - side.x
        y: mid.y - side.y
        kind: root.sideShown
        opacity: root.sideIn * root.sideFade
        onAskingChanged: if (!asking && root.controlling) control.forceActiveFocus()
        visible: opacity > 0
      }
    }

    // droplet
    Item {
      id: drop
      readonly property real midBottom: mid.y + mid.height
      width: Math.min(root.dropW, mid.width * 0.6) + (root.dropW - Math.min(root.dropW, mid.width * 0.6)) * root.drip
      height: Math.min(root.dropH, mid.height * 0.6) + (root.dropH - Math.min(root.dropH, mid.height * 0.6)) * root.drip
      x: (shape.width - width) / 2
      y: midBottom - height + (height + root.dropGap) * root.drip
      clip: true

      // tucked: leave the hover to the clock
      HoverHandler {
        id: dropHover
        enabled: root.drip > 0
      }

      Item {
        id: dropStage
        x: Math.round(shape.parent.width / 2) - shape.x - drop.x
        y: root.drip < 1 ? Math.round(shape.y + root.pad + root.osdDrop + root.osdTarget + root.dropGap) - shape.y - drop.y : 0
        height: root.dropTargetH

        NotifContent {
          id: dropNotif
          anchors.horizontalCenter: parent.horizontalCenter
          width: implicitWidth
          height: implicitHeight
          opacity: root.dropShown === "app" ? root.dropIn : 0
          visible: opacity > 0
        }

        OsdContent {
          id: dropOsd
          anchors.centerIn: parent
          opacity: root.dropShown === "osd" && Osd.kind !== "notice" ? root.dropIn : 0
          visible: opacity > 0
        }

        NoticeContent {
          id: dropNotice
          anchors.centerIn: parent
          opacity: root.dropShown === "osd" && Osd.kind === "notice" ? root.dropIn : 0
          visible: opacity > 0
        }
      }
    }

    IdleInhibitor {
      window: root
      enabled: Control.awake
    }

    // left circle
    Item {
      id: leftCircle
      // from the center: the shape may be wider for the droplet
      x: shape.width / 2 - root.sideEdge + root.padX + root.tuckX
      y: root.pad + root.tuckY
      width: root.sideWidth * Math.pow(1 - root.tuck, 2)
      height: root.h * (1 - root.tuck)

      HoverHandler { id: leftHover; cursorShape: root.opened ? Qt.ArrowCursor : Qt.PointingHandCursor }
      TapHandler { enabled: !root.opened; onTapped: root.openHub() }

      Row {
        id: leftArea
        opacity: Math.pow(root.sideShow, 3) * (1 - root.lockFade)
        visible: opacity > 0
        // pinned on screen
        x: Math.round(0.01 + shape.parent.width / 2 - root.span / 2 + (root.sideWidth - width) / 2 + root.growShift) - shape.x - leftCircle.x
        y: Math.round(0.01 + root.restTop + root.tuckY + (Theme.barHeight * (1 - root.tuck) - height) / 2) - shape.y - leftCircle.y

        Workspaces {
          anchors.verticalCenter: parent.verticalCenter
          output: root.screen.name
        }

        // timer
        Reveal {
          id: pillTimer
          anchors.verticalCenter: parent.verticalCenter
          shown: Countdown.active
          full: pillCount.implicitWidth
          gapFirst: true
          Text {
            id: pillCount
            anchors.verticalCenter: parent.verticalCenter
            opacity: bigTimer.visible ? 0 : 1
            text: Countdown.text
            color: Countdown.paused ? Theme.muted : Theme.accent
            font.family: Theme.font
            font.features: { "tnum": 1 }
            font.pixelSize: Theme.fontSize
            font.weight: Font.DemiBold
          }
        }

        // screen sharing
        Reveal {
          anchors.verticalCenter: parent.verticalCenter
          shown: Niri.casts > 0
          full: 16
          gapFirst: true
          ShareIcon { anchors.verticalCenter: parent.verticalCenter }
        }
      }

      WheelHandler {
        property real acc: 0
        acceptedDevices: PointerDevice.Mouse | PointerDevice.TouchPad
        onWheel: e => {
          acc += e.angleDelta.y;
          while (Math.abs(acc) >= 120) {
            const dir = acc > 0 ? "up" : "down";
            acc -= acc > 0 ? 120 : -120;
            if (Niri.focusedOutput === root.screen.name)
              Quickshell.execDetached(["niri", "msg", "action", `focus-workspace-${dir}`]);
            else
              Quickshell.execDetached(["sh", "-c", 'niri msg action focus-monitor "$1" && niri msg action "focus-workspace-$2"', "sh", root.screen.name, dir]);
          }
        }
      }
    }

    // right piece
    Item {
      id: rightCircle
      x: shape.width / 2 + root.sideEdge - root.padX - width - root.tuckX
      y: root.pad + root.tuckY
      width: root.sideWidth * Math.pow(1 - root.tuck, 2)
      height: root.h * (1 - root.tuck)

      HoverHandler { id: statusHover; cursorShape: root.opened ? Qt.ArrowCursor : Qt.PointingHandCursor }
      TapHandler { enabled: !root.opened; onTapped: root.openHub() }

      StatusSplit {
        id: statusArea
        hideBattery: bigBat.visible
        opacity: Math.pow(root.sideShow, 3) * (1 - root.lockFade)
        visible: opacity > 0
        // pinned on screen
        x: Math.round(0.01 + shape.parent.width / 2 + root.span / 2 - (root.sideWidth + width) / 2 - root.growShift) - shape.x - rightCircle.x
        y: Math.round(0.01 + root.restTop + root.tuckY + (Theme.barHeight * (1 - root.tuck) - height) / 2) - shape.y - rightCircle.y
      }

    }
  }
}
