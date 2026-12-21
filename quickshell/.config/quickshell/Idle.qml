import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Wayland

// idle: dim, lock, screen off, suspend; Awake (IdleInhibitor) pauses it all
Scope {
  id: root
  readonly property int minute: 60

  function lock() { Quickshell.execDetached(["sh", "-c", "pgrep -x swaylock >/dev/null || exec swaylock -f"]); }

  // dim
  IdleMonitor {
    timeout: 8 * root.minute
    respectInhibitors: true
    enabled: Osd.hasBacklight && Osd.brightness > 0
    onIsIdleChanged: Quickshell.execDetached(isIdle
      ? ["brightnessctl", "-q", "-c", "backlight", "-s", "set", Math.max(1, Math.round(Osd.brightness * 30)) + "%"]
      : ["brightnessctl", "-q", "-c", "backlight", "-r"])
  }

  // lock
  IdleMonitor {
    timeout: 10 * root.minute
    respectInhibitors: true
    onIsIdleChanged: if (isIdle) root.lock()
  }

  // screen off; niri wakes it on input
  IdleMonitor {
    timeout: 12 * root.minute
    respectInhibitors: true
    onIsIdleChanged: if (isIdle) Quickshell.execDetached(["niri", "msg", "action", "power-off-monitors"])
  }

  // suspend
  IdleMonitor {
    timeout: 30 * root.minute
    respectInhibitors: true
    onIsIdleChanged: if (isIdle) Quickshell.execDetached(["systemctl", "suspend"])
  }

  // lock before sleep
  property bool sleeping: false
  Process {
    id: hold
    running: true
    // dies with the shell
    command: ["sh", "-c", "q=$PPID; exec systemd-inhibit --what=sleep --mode=delay --who=quickshell --why='lock first' tail --pid=$q -f /dev/null"]
  }
  Process {
    id: locker
    command: ["sh", "-c", "pgrep -x swaylock >/dev/null || swaylock -f </dev/null >/dev/null 2>&1"]
    // swaylock -f returns once the screen is locked
    onExited: if (root.sleeping) hold.running = false
  }
  Process {
    running: true
    command: ["sh", "-c", "q=$PPID; dbus-monitor --system \"type='signal',interface='org.freedesktop.login1.Manager',member='PrepareForSleep'\" & m=$!; tail --pid=$q -f /dev/null & t=$!; trap 'kill $m $t 2>/dev/null' EXIT TERM INT; wait $t"]
    stdout: SplitParser {
      onRead: line => {
        if (line.includes("boolean true")) {
          root.sleeping = true;
          locker.running = true;
        } else if (line.includes("boolean false")) {
          root.sleeping = false;
          hold.running = true;
        }
      }
    }
  }
}
