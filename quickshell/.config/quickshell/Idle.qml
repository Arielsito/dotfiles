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
    timeout: Settings.idleDim * root.minute
    respectInhibitors: true
    enabled: !Control.awake && Osd.hasBacklight && Osd.brightness > 0
    onIsIdleChanged: Quickshell.execDetached(isIdle
      ? ["brightnessctl", "-q", "-c", "backlight", "-s", "set", Math.max(1, Math.round(Osd.brightness * 30)) + "%"]
      : ["brightnessctl", "-q", "-c", "backlight", "-r"])
  }

  // lock
  IdleMonitor {
    timeout: Settings.idleLock * root.minute
    respectInhibitors: true
    enabled: !Control.awake
    onIsIdleChanged: if (isIdle) Lock.lock()
  }

  // screen off; niri wakes it on input
  IdleMonitor {
    timeout: Settings.idleOff * root.minute
    respectInhibitors: true
    enabled: !Control.awake
    onIsIdleChanged: if (isIdle) Quickshell.execDetached(["niri", "msg", "action", "power-off-monitors"])
  }

  // suspend, only on battery
  IdleMonitor {
    timeout: Settings.idleSuspend * root.minute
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
  // PrepareForSleep: dbus-monitor, or gdbus; dies with the shell, restarted if it dies alone;
  // with neither, the hold would only delay sleep, so it goes
  Process {
    id: watch
    running: true
    command: ["sh", "-c", "if command -v dbus-monitor >/dev/null; then exec setpriv --pdeathsig TERM dbus-monitor --system \"type='signal',interface='org.freedesktop.login1.Manager',member='PrepareForSleep'\"; "
      + "elif command -v gdbus >/dev/null; then exec setpriv --pdeathsig TERM gdbus monitor --system --dest org.freedesktop.login1 --object-path /org/freedesktop/login1; "
      + "else echo none; fi"]
    stdout: SplitParser {
      onRead: line => {
        if (line === "none") {
          console.warn("idle: no dbus-monitor or gdbus, sleep won't wait for the lock");
          root.watching = false;
          hold.running = false;
        } else if (line.includes("boolean true") || line.includes("PrepareForSleep (true")) {
          root.sleeping = true;
          // going to sleep: no animation, locked at once
          Lock.lock(true);
          root.release();
        } else if (line.includes("boolean false") || line.includes("PrepareForSleep (false")) {
          root.sleeping = false;
          hold.running = root.watching;
        }
      }
    }
    onExited: if (root.watching) rewatch.start()
  }
  property bool watching: true
  Timer {
    id: rewatch
    interval: 2000
    onTriggered: watch.running = true
  }
}
