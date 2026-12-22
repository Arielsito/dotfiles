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
  property string message: ""
  readonly property bool checking: pam.active
  // a copy of the lock over the session: the clock flies between the bar and the center
  property bool curtain: false
  // the bar's idle width, where the prompt starts and ends
  property real barWidth: 200
  // unlocking: no lock icon on the way out
  property bool opening: false
  property real show: 1
  signal failed(int dots)
  // a check only counts for the lock it started in
  property int seq: 0
  property int authSeq: -1

  function lock() {
    seq++;
    if (pam.active)
      pam.abort();
    up.stop();
    open.stop();
    opening = false;
    buffer = "";
    Shell.close(Shell.mode, true);
    if (locked) {
      settle.stop();
      curtain = false;
      show = 1;
    } else if (!down.running && !settle.running) {
      // the curtain grows over the session, then the real lock takes over
      if (!curtain)
        show = 0;
      curtain = true;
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
      root.buffer = "";
      if (root.authSeq !== root.seq)
        return;
      if (result === PamResult.Success) {
        // the curtain maps under the lock first, then the lock opens
        root.opening = true;
        root.curtain = true;
        open.restart();
      } else {
        root.failed(n);
      }
    }
  }
  Timer {
    id: open
    interval: 60
    onTriggered: {
      root.locked = false;
      up.restart();
    }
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
      root.show = 1;
    }
  }
  // the curtain is on screen, matching the bar, before anything moves
  Timer {
    id: settle
    interval: 60
    onTriggered: down.restart()
  }
  NumberAnimation {
    id: down
    target: root
    property: "show"
    to: 1
    duration: Theme.lockMorph
    easing.type: Easing.InOutCubic
    onFinished: root.locked = true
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
      WlrLayershell.keyboardFocus: settle.running || down.running ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None
      color: "transparent"
      // clicks reach the session while it slides
      mask: Region {}
      LockSurface {
        width: parent.width
        height: parent.height
        output: modelData.name
        curtain: true
        t: root.show
      }
    }
  }

  IpcHandler {
    target: "lock"
    function lock(): void { root.lock(); }
  }
}
