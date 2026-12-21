pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

// countdown
Singleton {
  id: root
  property int left: 0
  readonly property bool running: left > 0
  readonly property string text: {
    const h = Math.floor(left / 3600), m = Math.floor(left / 60) % 60, s = left % 60;
    const mm = String(m).padStart(h ? 2 : 1, "0") + ":" + String(s).padStart(2, "0");
    return h ? h + ":" + mm : mm;
  }
  function start(seconds) {
    left = Math.max(0, seconds);
    tick.restart();
  }
  function cancel() { left = 0; }

  Timer {
    id: tick
    interval: 1000
    repeat: true
    running: root.running
    onTriggered: root.left--
  }

  IpcHandler {
    target: "timer"
    function start(seconds: int): void { root.start(seconds); }
    function cancel(): void { root.cancel(); }
  }
}
