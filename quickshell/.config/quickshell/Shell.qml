pragma Singleton
import QtQuick
import Quickshell

Singleton {
  id: root

  // none, launcher, themes, history, control, hub, timer, month, power, player, capture, auth
  property string mode: "none"
  property string output: ""
  // return mode
  property string back: ""

  function toggle(m, out, from) {
    // auth: nothing replaces it
    if (mode === "auth")
      return;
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

  // interrupts the open mode, then gives it back as it was
  property var saved: null
  function interrupt(m) {
    if (mode === m)
      return;
    // capture's frozen photo is stale by then
    saved = mode === "none" || mode === "capture" ? null : { mode: mode, output: output, back: back };
    output = Niri.focusedOutput || Quickshell.screens[0]?.name || "";
    back = "";
    mode = m;
    handover.restart();
  }
  function resume(m) {
    if (mode !== m)
      return;
    const s = saved;
    saved = null;
    if (s) {
      output = s.output;
      back = s.back;
    }
    mode = s ? s.mode : "none";
    handover.restart();
  }

  // keyboard handover
  Timer { id: handover; interval: 300 }

  Connections {
    target: Niri
    function onMoved() {
      if (!handover.running && root.mode !== "auth")
        root.mode = "none";
    }
  }
}
