import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Wayland

// idle: dim, lock, screen off, suspend (on battery); Awake pauses it all (niri ignores the bar's IdleInhibitor)
Scope {
  id: root
  readonly property int minute: 60

  // dim
  IdleMonitor {
    timeout: Theme.idleDim * root.minute
    respectInhibitors: true
    enabled: !Control.awake && Osd.hasBacklight && Osd.brightness > 0
    onIsIdleChanged: Quickshell.execDetached(isIdle
      ? ["brightnessctl", "-q", "-c", "backlight", "-s", "set", Math.max(1, Math.round(Osd.brightness * 30)) + "%"]
      : ["brightnessctl", "-q", "-c", "backlight", "-r"])
  }

  // lock
  IdleMonitor {
    timeout: Theme.idleLock * root.minute
    respectInhibitors: true
    enabled: !Control.awake
    onIsIdleChanged: if (isIdle) Lock.lock()
  }

  // screen off; niri wakes it on input
  IdleMonitor {
    timeout: Theme.idleOff * root.minute
    respectInhibitors: true
    enabled: !Control.awake
    onIsIdleChanged: if (isIdle) Quickshell.execDetached(["niri", "msg", "action", "power-off-monitors"])
  }

  // suspend, only on battery
  IdleMonitor {
    timeout: Theme.idleSuspend * root.minute
    respectInhibitors: true
    enabled: !Control.awake && Osd.hasBattery && !Osd.plugged
    onIsIdleChanged: if (isIdle) Quickshell.execDetached(["systemctl", "suspend"])
  }

  // lock before sleep: hold it until the lock is on screen
  property bool sleeping: false
  Process {
    id: hold
    running: true
    // dies with the shell
    command: ["sh", "-c", "q=$PPID; exec systemd-inhibit --what=sleep --mode=delay --who=quickshell --why='lock first' tail --pid=$q -f /dev/null"]
  }
  function release() {
    if (sleeping && Lock.secure)
      hold.running = false;
  }
  Connections {
    target: Lock
    function onSecureChanged() { root.release(); }
  }
  Process {
    running: true
    command: ["sh", "-c", "q=$PPID; dbus-monitor --system \"type='signal',interface='org.freedesktop.login1.Manager',member='PrepareForSleep'\" & m=$!; tail --pid=$q -f /dev/null & t=$!; trap 'kill $m $t 2>/dev/null' EXIT TERM INT; wait $t"]
    stdout: SplitParser {
      onRead: line => {
        if (line.includes("boolean true")) {
          root.sleeping = true;
          // going to sleep: no animation, locked at once
          Lock.lock(true);
          root.release();
        } else if (line.includes("boolean false")) {
          root.sleeping = false;
          hold.running = true;
        }
      }
    }
  }
}
