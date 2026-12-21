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
  // unlock: a copy of the lock above the session slides up
  property bool curtain: false
  property real lift: 0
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
    buffer = "";
    Shell.close(Shell.mode, true);
    if (locked) {
      curtain = false;
      lift = 0;
    } else if (!down.running) {
      // the curtain drops over the session, then the real lock takes over
      lift = 1;
      curtain = true;
      down.restart();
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
    property: "lift"
    from: 0
    to: 1
    duration: Theme.morph
    easing.type: Easing.InOutCubic
    onFinished: {
      root.curtain = false;
      root.lift = 0;
    }
  }
  NumberAnimation {
    id: down
    target: root
    property: "lift"
    to: 0
    duration: Theme.morph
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
      color: "transparent"
      // clicks reach the session while it slides
      mask: Region {}
      LockSurface {
        width: parent.width
        height: parent.height
        y: -root.lift * parent.height
        output: modelData.name
        curtain: true
      }
    }
  }

  IpcHandler {
    target: "lock"
    function lock(): void { root.lock(); }
  }
}
