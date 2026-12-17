pragma Singleton
import QtQuick
import Quickshell

Singleton {
  id: root

  // none, launcher, themes, history, control
  property string mode: "none"
  property string output: ""

  function toggle(m, out) {
    if (mode === m) {
      mode = "none";
      return;
    }
    // right after start niri may not have named the focused output yet
    output = out ?? (Niri.focusedOutput || Quickshell.screens[0]?.name || "");
    mode = m;
    handover.restart();
  }

  function close(m) {
    if (mode === m)
      mode = "none";
  }

  // while one layer hands the keyboard to the next, niri refocuses a window for a moment
  Timer { id: handover; interval: 300 }

  Connections {
    target: Niri
    function onMoved() {
      if (!handover.running)
        root.mode = "none";
    }
  }
}
