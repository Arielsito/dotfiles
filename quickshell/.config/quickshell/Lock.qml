pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import Quickshell.Services.Pam

// session lock: one surface per screen, PAM checks the password
Singleton {
  id: root
  property bool locked: false
  readonly property bool secure: session.secure
  // typed password, shared by every screen
  property string buffer: ""
  // optional line under the date, from settings later
  readonly property string message: Settings.lockMessage
  readonly property bool checking: pam.active
  // a copy of the lock over the session: the clock flies between the bar and the center
  property bool curtain: false
  // the bar's idle width, where the prompt starts and ends
  property real barWidth: 200
  // unlocking: no lock icon on the way out, and the prompt keeps its width
  property bool opening: false
  property int held: 0
  property real show: 1
  // the clock's own curve: quick off the bar, stretching into the center like a weighted spring
  property real fly: 1
  // entry only: the island spring catches the clock as it lands and bounces it
  property bool bouncing: false
  EdgeSpring {
    id: flySpring
    // in thousandths: the spring's rest thresholds are in pixels
    goal: [root.fly * 1000]
    snap: !root.bouncing
    stiffness: Theme.clockStiffness
    damping: Theme.clockDamping
    onRunningChanged: root.takeOver()
  }
  readonly property real flight: bouncing ? flySpring.edge[0] / 1000 : fly
  signal failed(int dots)
  // a check only counts for the lock it started in
  property int seq: 0
  property int authSeq: -1

  function lock(instant) {
    // already on its way in
    if (!instant && !locked && (settle.running || down.running || bouncing))
      return;
    // locked again while it was opening: the curtain is on screen already
    const shown = curtain && !locked;
    seq++;
    if (pam.active)
      pam.abort();
    up.stop();
    flyIn.stop();
    flyOut.stop();
    bouncing = false;
    open.stop();
    drawn.stop();
    opening = false;
    held = 0;
    buffer = "";
    Shell.close(Shell.mode, true);
    if (locked) {
      settle.stop();
      warming = false;
      curtain = false;
      show = 1;
      fly = 1;
    } else if (instant) {
      settle.stop();
      warming = false;
      down.stop();
      curtain = false;
      show = 1;
      fly = 1;
      locked = true;
    } else if (shown) {
      // no warm-up flash: it grows back from where it is
      curtain = true;
      warming = false;
      bouncing = true;
      down.restart();
      flyIn.restart();
    } else if (!down.running && !settle.running) {
      // the curtain grows over the session, then the real lock takes over
      if (!curtain) {
        show = 0;
        fly = 0;
      }
      curtain = true;
      warming = true;
      settle.restart();
    }
  }
  function submit() {
    if (locked && buffer && !pam.active && !curtain) {
      authSeq = seq;
      pam.start();
    }
  }

  PamContext {
    id: pam
    configDirectory: Quickshell.shellDir + "/pam"
    config: "password.conf"
    onResponseRequiredChanged: if (responseRequired) respond(root.buffer)
    onCompleted: result => {
      const n = root.buffer.length;
      if (result === PamResult.Success && root.authSeq === root.seq) {
        // the prompt keeps its width while the dots go
        root.held = n;
        root.opening = true;
      }
      root.buffer = "";
      if (root.authSeq !== root.seq)
        return;
      if (result === PamResult.Success) {
        // the curtain maps under the lock first, then the lock opens
        root.curtain = true;
        open.restart();
      } else {
        root.failed(n);
      }
    }
  }
  // the real lock takes over once the clock is still: a new surface's first frame would freeze the bounce
  function takeOver() {
    if (bouncing && !locked && !down.running && !flySpring.running && show === 1) {
      locked = true;
      bouncing = false;
    }
  }
  // the lock goes shortly after the copy behind it has drawn its first frame: niri needs a moment to take it
  function reveal() {
    open.stop();
    drawn.stop();
    locked = false;
    up.restart();
    bouncing = false;
    flyOut.restart();
  }
  Timer {
    id: open
    interval: 600
    onTriggered: root.reveal()
  }
  Timer {
    id: drawn
    interval: 80
    onTriggered: root.reveal()
  }
  NumberAnimation {
    id: up
    target: root
    property: "show"
    from: 1
    to: 0
    duration: Theme.lockMorph
    easing.type: Easing.InOutCubic
    onFinished: {
      root.curtain = false;
      root.opening = false;
      root.held = 0;
      root.show = 1;
      root.fly = 1;
    }
  }
  // an idle gpu takes ~200ms over its first heavy frame and the motion would skip ahead:
  // the curtain warms it up invisibly first, then everything starts from the bar
  property bool warming: false
  property real wob: 0
  SequentialAnimation on wob {
    running: root.warming
    loops: Animation.Infinite
    NumberAnimation { to: 1; duration: 80 }
    NumberAnimation { to: 0; duration: 80 }
  }
  Timer {
    id: settle
    interval: 250
    onTriggered: {
      root.warming = false;
      root.bouncing = true;
      down.restart();
      flyIn.restart();
    }
  }
  // the clock waits at the bar while it empties, leaves it slowly and still has speed when it lands
  SequentialAnimation {
    id: flyIn
    PauseAnimation { duration: Theme.lockMorph / 8 }
    NumberAnimation {
      target: root
      property: "fly"
      to: 1
      // as fast as the way back
      duration: Theme.lockMorph * 3 / 4
      // slow off the bar, lands with some speed left for the spring (never past 1)
      easing.type: Easing.BezierSpline
      easing.bezierCurve: [0.52, 0.02, 0.5, 0.76, 1, 1]
    }
  }
  // and back: it lands in the bar first, then the bar fills
  NumberAnimation {
    id: flyOut
    target: root
    property: "fly"
    from: 1
    to: 0
    duration: Theme.lockMorph * 3 / 4
    easing.type: Easing.InCubic
  }
  NumberAnimation {
    id: down
    target: root
    property: "show"
    to: 1
    duration: Theme.lockMorph
    easing.type: Easing.InOutCubic
    onFinished: root.takeOver()
  }
  Connections {
    target: session
    function onSecureChanged() {
      if (session.secure)
        root.curtain = false;
    }
  }

  WlSessionLock {
    id: session
    locked: root.locked
    WlSessionLockSurface {
      id: surface
      color: "black"
      LockSurface {
        anchors.fill: parent
        output: surface.screen?.name ?? ""
      }
    }
  }

  Variants {
    model: root.curtain ? Quickshell.screens : []
    PanelWindow {
      required property var modelData
      screen: modelData
      anchors { top: true; bottom: true; left: true; right: true }
      exclusionMode: ExclusionMode.Ignore
      WlrLayershell.layer: WlrLayer.Overlay
      WlrLayershell.namespace: "quickshell-unlock"
      // no keys reach the session while the lock comes in
      // tied to the phase, not the timers: a grab that drops for a moment stalls niri's next frame
      WlrLayershell.keyboardFocus: root.curtain && !root.opening ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None
      color: "transparent"
      // clicks reach the session only on the way out
      mask: root.opening ? none : null
      Region { id: none }
      Connections {
        target: copy.Window.window
        function onFrameSwapped() {
          if (open.running && !drawn.running)
            drawn.start();
        }
      }
      LockSurface {
        id: copy
        width: parent.width
        height: parent.height
        output: modelData.name
        curtain: true
        warm: root.warming
        opacity: root.warming ? 0.002 : 1
        t: root.warming ? 1 : root.show
      }
    }
  }

  IpcHandler {
    target: "lock"
    function lock(): void { root.lock(); }
  }
}
