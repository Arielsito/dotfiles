pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

Singleton {
  id: root

  // pinned: a mode like the others
  readonly property bool open: Shell.mode === "clock"
  function toggle(out) { Shell.toggle("clock", out); }
  function close() { Shell.close("clock"); }

  IpcHandler {
    target: "clock"
    function toggle(): void { root.toggle(); }
  }
}
