pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

// settings.json: missing or invalid values use the default
Singleton {
  id: root
  readonly property string file: Quickshell.shellDir + "/settings.json"
  readonly property var defaults: ({
    appearance: { mode: "dark", terminalOpacity: 0.85, wallpapers: "~/Pictures/Wallpapers" },
    clock: { format: "24h", weekStart: "sunday" },
    weather: { unit: "C" },
    motion: { speed: "normal", reduced: false },
    notifications: { duration: 4, group: 60, apps: {} },
    idle: { dim: 8, lock: 10, off: 12, suspend: 30 }
  })
  // the file as read, last good one
  property var raw: ({})
  property bool loaded: false
  readonly property var v: check(raw)

  readonly property string mode: v.appearance.mode
  readonly property real terminalOpacity: v.appearance.terminalOpacity
  readonly property string wallpapers: v.appearance.wallpapers.replace(/^~(?=\/|$)/, Quickshell.env("HOME"))
  readonly property bool ampm: v.clock.format === "12h"
  // clocks: digits only, AM/PM drawn beside; inline text: with AM/PM
  readonly property string timeFormat: ampm ? "h:mm" : "hh:mm"
  readonly property string timeText: ampm ? "h:mm AP" : "hh:mm"
  readonly property int weekStart: v.clock.weekStart === "monday" ? 1 : 0
  readonly property string unit: v.weather.unit
  readonly property bool reduced: v.motion.reduced
  readonly property real speed: reduced ? 0.6 : ({ slow: 1.3, normal: 1, fast: 0.75 })[v.motion.speed]
  readonly property int notifDuration: v.notifications.duration * 1000
  readonly property int groupWindow: v.notifications.group * 60000
  readonly property int idleDim: v.idle.dim
  readonly property int idleLock: v.idle.lock
  readonly property int idleOff: v.idle.off
  readonly property int idleSuspend: v.idle.suspend

  // mute or hide, else ""
  function appRule(n) {
    const apps = v.notifications.apps;
    for (const a of [n?.appName, n?.desktopEntry]) {
      const r = a ? apps[a.toLowerCase()] : undefined;
      if (r)
        return r;
    }
    return "";
  }

  function isNum(x, lo, hi) { return typeof x === "number" && isFinite(x) && x >= lo && x <= hi; }
  function isInt(x, lo, hi) { return isNum(x, lo, hi) && Math.round(x) === x; }
  function oneOf(...l) { return x => l.indexOf(x) >= 0; }
  readonly property var rules: ({
    appearance: {
      mode: oneOf("dark", "light"),
      terminalOpacity: x => isNum(x, 0.3, 1),
      wallpapers: x => typeof x === "string" && x.length > 0
    },
    clock: { format: oneOf("24h", "12h"), weekStart: oneOf("sunday", "monday") },
    weather: { unit: oneOf("C", "F") },
    motion: { speed: oneOf("slow", "normal", "fast"), reduced: x => typeof x === "boolean" },
    notifications: {
      duration: x => isNum(x, 2, 30),
      group: x => isInt(x, 1, 1440),
      apps: x => typeof x === "object" && x !== null && !Array.isArray(x) && Object.values(x).every(oneOf("mute", "hide"))
    },
    idle: { dim: x => isInt(x, 1, 240), lock: x => isInt(x, 1, 240), off: x => isInt(x, 1, 240), suspend: x => isInt(x, 1, 240) }
  })

  function check(s) {
    const out = {};
    for (const sec in defaults) {
      out[sec] = {};
      const got = s && typeof s[sec] === "object" && s[sec] !== null ? s[sec] : {};
      for (const key in defaults[sec]) {
        const x = got[key];
        const ok = x !== undefined && rules[sec][key](x);
        if (x !== undefined && !ok)
          console.warn("settings: invalid " + sec + "." + key + ", using the default");
        out[sec][key] = ok ? x : defaults[sec][key];
      }
    }
    const i = out.idle;
    if (!(i.dim < i.lock && i.lock < i.off)) {
      console.warn("settings: idle needs dim < lock < off, using the defaults");
      out.idle = defaults.idle;
    }
    // app names match without case
    const apps = {};
    for (const a in out.notifications.apps)
      apps[a.toLowerCase()] = out.notifications.apps[a];
    out.notifications.apps = apps;
    return out;
  }

  // window
  property bool open: false
  IpcHandler {
    target: "settings"
    function toggle(): void { root.open = !root.open; }
  }

  // back to the defaults; the other sections stay as they are
  function reset(secs) {
    if (!loaded)
      return;
    const s = JSON.parse(JSON.stringify(raw));
    for (const sec of secs)
      s[sec] = JSON.parse(JSON.stringify(defaults[sec]));
    raw = s;
    writer.text = JSON.stringify(s, null, 2) + "\n";
    if (writer.running)
      writer.dirty = true;
    else
      writer.write();
  }
  Process {
    id: writer
    property string text
    property bool dirty: false
    function write() {
      dirty = false;
      command = ["sh", "-c", "printf '%s' \"$1\" > \"$0.tmp\" && mv -f \"$0.tmp\" \"$0\"", root.file, text];
      running = true;
    }
    // after the last write, read once: catches edits made meanwhile
    onExited: dirty ? write() : view.reload()
  }

  FileView {
    id: view
    path: root.file
    watchChanges: true
    printErrors: false
    // our own write: raw already has it
    onFileChanged: if (!writer.running && !writer.dirty) reload()
    onLoaded: {
      try {
        const s = JSON.parse(text());
        if (typeof s !== "object" || s === null || Array.isArray(s))
          throw 0;
        root.raw = s;
      } catch (e) {
        console.warn("settings: settings.json isn't valid JSON, keeping the last values");
      }
      root.loaded = true;
    }
    onLoadFailed: {
      root.raw = {};
      root.loaded = true;
    }
  }
}
