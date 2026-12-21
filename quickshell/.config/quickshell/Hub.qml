pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

Singleton {
  id: root

  // a mode like the others
  readonly property bool open: Shell.mode === "hub"
  // shortcut pins it, hover only peeks
  property bool pinned: false
  function toggle(out) {
    pinned = true;
    Shell.toggle("hub", out);
  }
  function peek(out) {
    if (Shell.mode !== "none")
      return;
    pinned = false;
    Shell.toggle("hub", out);
  }
  function close() { Shell.close("hub"); }

  IpcHandler {
    target: "hub"
    function toggle(): void { root.toggle(); }
  }
}
