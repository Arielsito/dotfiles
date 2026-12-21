pragma Singleton
import QtQuick
import Quickshell

Singleton {
  id: root

  // none, launcher, themes, history, control, hub, timer
  property string mode: "none"
  property string output: ""
  // return mode, kept until the next open (back arrows fade out with it)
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
    // pin hub on return
    if (b === "hub")
      Hub.pinned = true;
    mode = b || "none";
  }

  // keyboard handover
  Timer { id: handover; interval: 300 }

  Connections {
    target: Niri
    function onMoved() {
      if (!handover.running)
        root.mode = "none";
    }
  }
}
