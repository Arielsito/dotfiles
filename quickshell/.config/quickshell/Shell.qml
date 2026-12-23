pragma Singleton
import QtQuick
import Quickshell

Singleton {
  id: root

  // none, launcher, themes, history, control, hub, timer, month, power, player, capture
  property string mode: "none"
  property string output: ""
  // return mode
  property string back: ""

  function toggle(m, out, from) {
    if (mode === m) {
      leave();
      return;
    }
    // output
    output = out ?? (Niri.focusedOutput || Quickshell.screens[0]?.name || "");
    back = from ?? "";
    mode = m;
    handover.restart();
  }

  // home: skip the way back
  function close(m, home) {
    if (mode !== m)
      return;
    leave(home);
  }

  function leave(home) {
    const b = home || back === mode ? "" : back;
    mode = b || "none";
  }

  // keyboard handover
  Timer { id: handover; interval: 300 }

  Connections {
    target: Niri
    function onMoved() {
      // window capture follows the focus
      if (!handover.running && !(root.mode === "capture" && Capture.option === "window"))
        root.mode = "none";
    }
    function onInterrupted() {
      if (!handover.running && root.mode === "capture")
        root.mode = "none";
    }
  }
}
