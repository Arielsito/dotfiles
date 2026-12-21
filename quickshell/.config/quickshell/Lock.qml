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
  property bool leaving: false
  readonly property bool checking: pam.active
  signal failed()

  function lock() {
    leaving = false;
    buffer = "";
    locked = true;
  }
  function submit() {
    if (buffer && !pam.active && !leaving)
      pam.start();
  }

  PamContext {
    id: pam
    configDirectory: Quickshell.shellDir + "/pam"
    config: "password.conf"
    onResponseRequiredChanged: if (responseRequired) respond(root.buffer)
    onCompleted: result => {
      if (result === PamResult.Success) {
        root.leaving = true;
        away.restart();
      } else {
        root.buffer = "";
        root.failed();
      }
    }
  }
  // the content slides up, then the session opens
  Timer {
    id: away
    interval: Theme.morph
    onTriggered: {
      root.locked = false;
      root.leaving = false;
      root.buffer = "";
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

  IpcHandler {
    target: "lock"
    function lock(): void { root.lock(); }
  }
}
