pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

// countdown
Singleton {
  id: root
  property int total: 0
  property int left: 0
  property bool paused: false
  // wall clock end: a suspend doesn't stretch it
  property real endAt: 0
  onPausedChanged: if (!paused && left > 0) endAt = Date.now() + left * 1000
  readonly property bool active: left > 0
  readonly property string text: format(left)

  function format(sec) {
    const h = Math.floor(sec / 3600), m = Math.floor(sec / 60) % 60, s = sec % 60;
    const mm = String(m).padStart(h ? 2 : 1, "0") + ":" + String(s).padStart(2, "0");
    return h ? h + ":" + mm : mm;
  }
  function start(seconds) {
    total = Math.max(0, Math.min(359999, seconds));
    left = total;
    paused = false;
    endAt = Date.now() + left * 1000;
    if (left > 0)
      tick.restart();
  }
  function toggle() {
    if (active)
      paused = !paused;
  }
  function cancel() {
    left = 0;
    paused = false;
  }

  Timer {
    id: tick
    // finer than a second: no skipped digit, and a wake shows the right time soon
    interval: 250
    repeat: true
    running: root.active && !root.paused
    onTriggered: {
      root.left = Math.max(0, Math.ceil((root.endAt - Date.now()) / 1000));
      if (root.left === 0)
        done.running = true;
    }
  }

  // critical notice + sound
  Process {
    id: done
    command: ["sh", "-c", "notify-send -u critical -a Timer 'Timer' \"Time's up\"; f=/usr/share/sounds/freedesktop/stereo/complete.oga; [ -f $f ] && pw-play $f"]
  }

  IpcHandler {
    target: "timer"
    function start(seconds: int): void { root.start(seconds); }
    function toggle(): void { root.toggle(); }
    function cancel(): void { root.cancel(); }
    function open(): void { Shell.toggle("timer"); }
  }
}
