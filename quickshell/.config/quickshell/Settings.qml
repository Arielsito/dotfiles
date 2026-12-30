pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

// settings.json: missing or invalid values use the default
Singleton {
  id: root
  readonly property string file: Quickshell.env("HOME") + "/.local/state/quickshell/settings.json"
  readonly property var defaults: ({
    appearance: { mode: "dark", terminalOpacity: 0.85, wallpapers: "~/Pictures/Wallpapers", blur: true, inactiveOpacity: 0.95 },
    clock: { format: "24h", weekStart: "sunday" },
    weather: { unit: "C" },
    motion: { speed: "normal", reduced: false },
    notifications: { duration: 4, group: 60, apps: {} },
    idle: { dim: 8, lock: 10, off: 12, suspend: 30 },
    lock: { message: "" },
    // ids of .desktop files left out of All apps
    launcher: { hidden: [] }
  })
  // the file as read, last good one
  property var raw: ({})
  property bool loaded: false
  readonly property var v: check(raw)

  readonly property string mode: v.appearance.mode
  readonly property var hiddenApps: v.launcher.hidden
  readonly property real terminalOpacity: v.appearance.terminalOpacity
  readonly property bool blur: v.appearance.blur
  readonly property real inactiveOpacity: v.appearance.inactiveOpacity
  readonly property string wallpapers: v.appearance.wallpapers.replace(/^~(?=\/|$)/, Quickshell.env("HOME"))
  readonly property bool ampm: v.clock.format === "12h"
  // clocks: digits only, AM/PM drawn beside; inline text: with AM/PM
  // "h" alone is 0-23 in Qt
  function clock(d) { return ampm ? (d.getHours() % 12 || 12) + Qt.formatDateTime(d, ":mm") : Qt.formatDateTime(d, "hh:mm"); }
  readonly property string timeText: ampm ? "h:mm AP" : "hh:mm"
  readonly property int weekStart: v.clock.weekStart === "monday" ? 1 : 0
  readonly property string unit: v.weather.unit
  readonly property bool reduced: v.motion.reduced
  readonly property real speed: ({ slow: 1.3, normal: 1, fast: 0.75 })[v.motion.speed]
  readonly property int notifDuration: v.notifications.duration * 1000
  readonly property int groupWindow: v.notifications.group * 60000
  readonly property int idleDim: v.idle.dim
  readonly property int idleLock: v.idle.lock
  readonly property int idleOff: v.idle.off
  readonly property int idleSuspend: v.idle.suspend
  readonly property string lockMessage: v.lock.message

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
      wallpapers: x => typeof x === "string" && x.trim().length > 0,
      blur: x => typeof x === "boolean",
      inactiveOpacity: x => isNum(x, 0.5, 1)
    },
    clock: { format: oneOf("24h", "12h"), weekStart: oneOf("sunday", "monday") },
    weather: { unit: oneOf("C", "F") },
    motion: { speed: oneOf("slow", "normal", "fast"), reduced: x => typeof x === "boolean" },
    notifications: {
      duration: x => isNum(x, 2, 15),
      group: x => isInt(x, 1, 1440),
      apps: x => typeof x === "object" && x !== null && !Array.isArray(x) && Object.values(x).every(oneOf("mute", "hide"))
    },
    // the sliders' ranges
    idle: { dim: x => isInt(x, 1, 58), lock: x => isInt(x, 2, 59), off: x => isInt(x, 3, 60), suspend: x => isInt(x, 5, 120) },
    lock: { message: x => typeof x === "string" && x.length <= 80 },
    launcher: { hidden: x => Array.isArray(x) && x.length <= 500 && x.every(i => typeof i === "string" && i.length > 0 && i.length <= 200) }
  })

  // hidden apps: a bad or repeated id drops only itself
  function goodHidden(x) {
    if (!Array.isArray(x))
      return x;
    const out = x.filter((i, n) => typeof i === "string" && i.length > 0 && i.length <= 200 && x.indexOf(i) === n);
    if (out.length !== x.length)
      console.warn("settings: invalid or repeated launcher.hidden ids, dropped");
    return out;
  }
  function goodApps(x) {
    if (typeof x !== "object" || x === null || Array.isArray(x))
      return x;
    const out = {};
    for (const a in x)
      if (x[a] === "mute" || x[a] === "hide")
        out[a] = x[a];
      else
        console.warn("settings: invalid notifications.apps." + a + ", dropped");
    return out;
  }
  function check(s) {
    const out = {};
    for (const sec in defaults) {
      out[sec] = {};
      const got = s && typeof s[sec] === "object" && s[sec] !== null ? s[sec] : {};
      for (const key in defaults[sec]) {
        // a bad app rule drops only itself
        const x = sec === "notifications" && key === "apps" ? goodApps(got[key]) : sec === "launcher" && key === "hidden" ? goodHidden(got[key]) : got[key];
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
  // the section to open on, taken by the window
  property string want: ""
  function show(name) {
    if (open)
      bring();
    open = true;
    want = name;
  }
  // open on another workspace: it comes to the focused one, as it was
  function elsewhere() {
    const id = Niri.find("org.quickshell");
    const ws = Niri.workspaces.find(w => w.is_focused);
    return open && id >= 0 && !!ws && Niri.windows[id] !== ws.id;
  }
  function bring() {
    const id = Niri.find("org.quickshell");
    const ws = Niri.workspaces.find(w => w.is_focused);
    if (id < 0 || !ws)
      return;
    // the index is per monitor: to the focused one first
    Quickshell.execDetached(["sh", "-c", 'niri msg action move-window-to-monitor --id "$1" "$3" && niri msg action move-window-to-workspace --window-id "$1" "$2" && niri msg action focus-window --id "$1"', "sh", String(id), String(ws.idx), ws.output]);
  }
  // niri: reduced motion sets its three springs to damping 1.0, keeping the rest of each line;
  // blur and inactive window opacity come from here: motion.kdl is included last, over rules.kdl
  onReducedChanged: writeMotion()
  onBlurChanged: writeMotion()
  onInactiveOpacityChanged: writeMotion()
  onLoadedChanged: writeMotion()
  readonly property var motionArgs: [reduced ? "1" : "0", blur ? "1" : "0", inactiveOpacity.toFixed(2)]
  property string motionFor: ""
  // one write at a time; a change meanwhile writes again after it
  function writeMotion() {
    if (!loaded || niriMotion.running)
      return;
    motionFor = motionArgs.join();
    niriMotion.command = niriMotion.script.concat(motionArgs);
    niriMotion.running = true;
  }
  Process {
    id: niriMotion
    // later: running is still true inside onExited
    onExited: if (root.motionFor !== root.motionArgs.join()) Qt.callLater(root.writeMotion)
    readonly property var script: ["sh", "-c", 'd="$HOME/.config/niri"; t="$d/.motion.kdl.tmp"; echo "// generated by quickshell (Settings > Motion, Appearance)" > "$t"
      if [ "$0" = 1 ]; then
        echo "animations {" >> "$t"
        for n in workspace-switch horizontal-view-movement window-movement; do
          s=$(sed -n "/^ *$n {/,/}/p" "$d/config.kdl" | grep -m1 "spring" | sed "s/damping-ratio=[0-9.]*/damping-ratio=1.0/")
          [ -n "$s" ] && printf "  %s {\n  %s\n  }\n" "$n" "$s" >> "$t"
        done
        echo "}" >> "$t"
      fi
      [ "$1" = 1 ] && b=true || b=false
      printf "window-rule {\n  background-effect {\n    blur %s\n  }\n}\nwindow-rule {\n  match is-active=false\n  opacity %s\n}\n" "$b" "$2" >> "$t"
      mv -f "$t" "$d/motion.kdl"']
  }

  IpcHandler {
    target: "settings"
    function toggle(): void { root.elsewhere() ? root.bring() : (root.open = !root.open); }
  }

  // from the window: invalid values never reach the file
  function set(sec, values) {
    if (!loaded)
      return false;
    const s = JSON.parse(JSON.stringify(raw));
    if (typeof s[sec] !== "object" || s[sec] === null || Array.isArray(s[sec]))
      s[sec] = {};
    // from the values in use: a broken triple on disk doesn't block the edit
    if (sec === "idle")
      s.idle = Object.assign({}, v.idle);
    for (const key in values) {
      const ok = rules[sec] && rules[sec][key] ? rules[sec][key](values[key]) : false;
      if (!ok) {
        console.warn("settings: refused " + sec + "." + key);
        return false;
      }
      s[sec][key] = values[key];
    }
    if (sec === "idle") {
      const i = s.idle;
      if (!(i.dim < i.lock && i.lock < i.off))
        return false;
    }
    save(s);
    return true;
  }

  // back to the defaults; the other sections stay as they are
  function reset(secs) {
    const s = JSON.parse(JSON.stringify(raw));
    for (const sec of secs)
      s[sec] = JSON.parse(JSON.stringify(defaults[sec]));
    save(s);
  }
  function save(s) {
    if (!loaded)
      return;
    raw = s;
    writer.text = JSON.stringify(s, null, 2) + "\n";
    // a dragged slider writes once it rests
    settle.restart();
  }
  Timer {
    id: settle
    interval: 200
    onTriggered: writer.running ? (writer.dirty = true) : writer.write()
  }
  Process {
    id: writer
    property string text
    property bool dirty: false
    function write() {
      dirty = false;
      command = ["sh", "-c", "mkdir -p \"${0%/*}\" && printf '%s' \"$1\" > \"$0.tmp\" && mv -f \"$0.tmp\" \"$0\"", root.file, text];
      running = true;
    }
    // after the last write, read once: catches edits made meanwhile
    onExited: dirty ? write() : (settle.running || view.reload())
  }

  FileView {
    id: view
    path: root.file
    watchChanges: true
    printErrors: false
    // our own write: raw already has it
    onFileChanged: if (!writer.running && !writer.dirty && !settle.running) reload()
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
