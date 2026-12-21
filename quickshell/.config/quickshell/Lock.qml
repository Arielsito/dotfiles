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
  signal failed()
  // a check only counts for the lock it started in
  property int seq: 0
  property int authSeq: -1

  function lock() {
    seq++;
    if (pam.active)
      pam.abort();
    up.stop();
    open.stop();
    lift = 0;
    curtain = false;
    buffer = "";
    Shell.close(Shell.mode, true);
    locked = true;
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
      if (root.authSeq !== root.seq)
        return;
      // a wrong one empties after its shake
      if (result === PamResult.Success) {
        root.buffer = "";
        // the curtain maps under the lock first, then the lock opens
        root.curtain = true;
        open.restart();
      } else {
        root.failed();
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
