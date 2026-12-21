pragma Singleton
import QtQuick
import Quickshell

Singleton {
  id: root

  // none, launcher, themes, history, control, hub
  property string mode: "none"
  property string output: ""

  function toggle(m, out) {
    if (mode === m) {
      mode = "none";
      return;
    }
    // output
    output = out ?? (Niri.focusedOutput || Quickshell.screens[0]?.name || "");
    mode = m;
    handover.restart();
  }

  function close(m) {
    if (mode === m)
      mode = "none";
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
