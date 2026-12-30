pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

Singleton {
  id: root

  readonly property bool open: Shell.mode === "launcher"
  // each open: a command from an earlier one can't close or fill this one
  property int session: 0
  property string mode: "apps"
  property string output: ""
  property string query: ""
  property int selected: 0
  property var usage: ({})
  property var files: []
  property string qalcResult: ""
  property var runResult: null

  readonly property string home: Quickshell.env("HOME")
  readonly property color calcColor: Theme.ui.blue

  readonly property var modes: ({
    apps: { prefix: "", name: "Apps", color: Theme.ui.accent, hint: "Search apps" },
    run: { prefix: ">", name: "Run", color: Theme.ui.red, hint: "Run a command" },
    files: { prefix: "/", name: "Files", color: Theme.ui.yellow, hint: "Search files" },
    web: { prefix: "?", name: "Web", color: Theme.ui.cyan, hint: "Search the web" },
    clip: { prefix: ":", name: "Clipboard", color: Theme.ui.blue, hint: "Search the clipboard" }
  })

  function toggle() {
    Shell.toggle("launcher");
  }

  // clipboard: opens straight into its mode, or leaves it
  property string startMode: "apps"
  function clipboard() {
    if (open && mode === "clip")
      close();
    else if (open)
      setMode("clip");
    else {
      startMode = "clip";
      Shell.toggle("launcher");
    }
  }
  function setMode(m) {
    mode = m;
    query = "";
    selected = 0;
  }

  onOpenChanged: {
    // closing: the grid fades out with the window, reset once it's gone
    if (!open)
      return;
    gridOpen = false;
    session++;
    output = Shell.output;
    mode = startMode;
    startMode = "apps";
    if (mode === "clip")
      loadClips();
    query = "";
    selected = 0;
    files = [];
    runResult = null;
  }

  function close() {
    Shell.close("launcher");
  }

  function move(step) {
    if (results.length > 0)
      selected = (selected + step + results.length) % results.length;
  }

  readonly property var results: {
    const q = query.trim();
    if (mode === "clip" && !q)
      return clips;
    if (!q)
      return [];
    switch (mode) {
    case "apps": {
      const v = isMath(q) ? (calc(q) ?? (qalcResult || null)) : null;
      const apps = searchApps(q.toLowerCase());
      if (q.length >= 3 && "clipboard".startsWith(q.toLowerCase()))
        apps.unshift({ kind: "clip", name: "Clipboard history", detail: "Type " + modes.clip.prefix + " to open it", action: () => setMode("clip"), stay: true });
      return v === null ? apps : [{ kind: "calc", name: String(v), detail: "Copy result", action: () => Quickshell.execDetached(["wl-copy", String(v)]) }, ...apps];
    }
    case "run":
      return [{ kind: "run", name: q, detail: "Enter: run   Shift+Enter: terminal", action: () => run(q) }];
    case "files":
      return files.map(f => {
        const dir = f.endsWith("/");
        const p = dir ? f.slice(0, -1) : f;
        return {
          kind: dir ? "dir" : "file",
          name: p.slice(p.lastIndexOf("/") + 1),
          detail: p.slice(0, p.lastIndexOf("/")).replace(home, "~"),
          action: () => Quickshell.execDetached(["xdg-open", p])
        };
      });
    case "clip": {
      const l = q.toLowerCase();
      return clips.filter(c => c.text.toLowerCase().includes(l));
    }
    case "web":
      return [{ kind: "web", name: q, detail: "Search the web", action: () => Quickshell.execDetached(["xdg-open", "https://duckduckgo.com/?q=" + encodeURIComponent(q)]) }];
    }
    return [];
  }

  function activate(i, shift) {
    const r = gridOpen ? allApps[i ?? gridSel] : results[i ?? selected];
    if (!r)
      return;
    if (r.kind === "run" && shift) {
      Quickshell.execDetached(["foot", "--hold", "sh", "-c", r.name]);
    } else if (r.kind === "run") {
      r.action();
      return;
    } else if (r.kind === "app") {
      r.entry.execute();
      const u = Object.assign({}, usage);
      u[r.id] = (u[r.id] ?? 0) + 1;
      usage = u;
      usageFile.setText(JSON.stringify(usage));
    } else {
      r.action();
      if (r.stay)
        return;
    }
    close();
  }

  // all apps: a grid on an empty search, A-Z; NoDisplay and hidden ones left out
  property bool gridOpen: false
  property int gridSel: 0
  readonly property var allApps: {
    const hidden = Settings.hiddenApps;
    return DesktopEntries.applications.values
      .filter(e => e && !e.noDisplay && !hidden.includes(e.id))
      .sort((a, b) => a.name.localeCompare(b.name))
      .map(e => ({ kind: "app", name: e.name, icon: e.icon, id: e.id, entry: e }));
  }
  onAllAppsChanged: gridSel = Math.max(0, Math.min(gridSel, allApps.length - 1))
  function toggleGrid() {
    if (mode !== "apps" || query)
      return;
    gridSel = 0;
    gridOpen = !gridOpen;
  }
  // hidden from the grid only; the search still finds them
  function hide(id) {
    if (id && !Settings.hiddenApps.includes(id))
      Settings.set("launcher", { hidden: Settings.hiddenApps.concat([id]) });
  }
  function unhide(id) {
    Settings.set("launcher", { hidden: Settings.hiddenApps.filter(x => x !== id) });
  }
  function gridMove(dx, dy, cols) {
    const n = allApps.length;
    if (!n)
      return;
    const i = gridSel + dx + dy * cols;
    // left/right wrap along the rows; up/down stop at the edges, down onto a short last row lands on its end
    const lastRow = Math.floor((n - 1) / cols);
    gridSel = !dy ? (i + n) % n : i < 0 ? gridSel : i < n ? i : Math.floor(gridSel / cols) < lastRow ? n - 1 : gridSel;
  }

  // apps
  function searchApps(q) {
    const out = [];
    for (const e of DesktopEntries.applications.values) {
      if (e.noDisplay)
        continue;
      let s = score(q, e.name.toLowerCase());
      if (s < 0) {
        const words = [e.genericName, ...e.keywords].join(" ").toLowerCase().split(/[\s;]+/);
        if (words.some(w => w.startsWith(q)))
          s = 60;
      }
      if (s < 0)
        continue;
      out.push({
        kind: "app",
        name: e.name,
        detail: e.comment || e.genericName,
        icon: e.icon,
        id: e.id,
        entry: e,
        score: s + 12 * Math.log2(1 + (usage[e.id] ?? 0))
      });
    }
    out.sort((a, b) => b.score - a.score);
    return out.slice(0, 30);
  }

  function score(q, s) {
    const i = s.indexOf(q);
    if (i === 0)
      return 100;
    if (i > 0)
      return " -_.".includes(s[i - 1]) ? 90 : 70;

    let j = 0, last = -1, gaps = 0;
    for (let k = 0; k < s.length && j < q.length; k++) {
      if (s[k] !== q[j])
        continue;
      if (last >= 0)
        gaps += k - last - 1;
      last = k;
      j++;
    }
    if (j === q.length)
      return 50 - Math.min(gaps, 40);

    // typos
    if (q.length < 3)
      return -1;
    const max = q.length >= 7 ? 2 : 1;
    let best = 99;
    for (const w of s.split(/[\s\-_.]+/))
      best = Math.min(best, dist(q, w.slice(0, q.length)), dist(q, w.slice(0, q.length + 1)));
    return best <= max ? 30 - best * 10 : -1;
  }

  function dist(a, b) {
    const d = [];
    for (let i = 0; i <= a.length; i++)
      d.push([i]);
    for (let j = 1; j <= b.length; j++)
      d[0][j] = j;
    for (let i = 1; i <= a.length; i++) {
      for (let j = 1; j <= b.length; j++) {
        const c = a[i - 1] === b[j - 1] ? 0 : 1;
        d[i][j] = Math.min(d[i - 1][j] + 1, d[i][j - 1] + 1, d[i - 1][j - 1] + c);
        if (i > 1 && j > 1 && a[i - 1] === b[j - 2] && a[i - 2] === b[j - 1])
          d[i][j] = Math.min(d[i][j], d[i - 2][j - 2] + 1);
      }
    }
    return d[a.length][b.length];
  }

  // calculator
  readonly property var fns: ["sqrt", "sin", "cos", "tan", "asin", "acos", "atan", "log2", "log10", "abs", "floor", "ceil", "round", "pow", "min", "max", "exp"]
  function isMath(q) {
    return /\d/.test(q) && !/^\d+(\.\d+)?$/.test(q) && new RegExp("^([\\d(.\\-]|(" + fns.concat(["log", "ln", "pi"]).join("|") + ")\\b)", "i").test(q);
  }

  function calc(q) {
    // a comma is a decimal point, unless it splits pow/min/max arguments
    let e = q.replace(/\^/g, "**").replace(/×/g, "*");
    if (!/\b(pow|min|max)\s*\(/i.test(e))
      e = e.replace(/,/g, ".");
    if (!/^[\d\s+\-*/%().,a-z]*$/i.test(e))
      return null;
    let bad = false;
    e = e.replace(/[a-z]+\d*/gi, w => {
      const l = w.toLowerCase();
      if (l === "pi")
        return "Math.PI";
      if (l === "e")
        return "Math.E";
      if (l === "ln")
        return "Math.log";
      if (l === "log")
        return "Math.log10";
      if (root.fns.includes(l))
        return "Math." + l;
      bad = true;
      return w;
    });
    if (bad)
      return null;
    try {
      const v = Function('"use strict"; return (' + e + ");")();
      return typeof v === "number" && isFinite(v) ? +v.toPrecision(12) : null;
    } catch (err) {
      return null;
    }
  }

  onQueryChanged: {
    if (query)
      gridOpen = false;
    delay.stop();
    wipeArmed = false;
    runResult = null;
    qalcResult = "";
    if (mode === "files" && !query.trim())
      files = [];
    if ((mode === "files" && query.trim()) || (mode === "apps" && isMath(query.trim()) && calc(query.trim()) === null))
      delay.restart();
  }

  Timer {
    id: delay
    interval: 100
    onTriggered: {
      const q = root.query.trim();
      if (root.mode === "files") {
        fd.running = false;
        fd.q = q;
        fd.command = ["sh", "-c", 'cd ~ && fd --type f --type d --hidden ' + root.fdNoise.map(d => "--exclude " + d).join(" ") + ' . | fzf --filter "$1" --scheme=path | head -40', "_", q];
        fd.running = true;
      } else if (root.mode === "apps") {
        qalc.running = false;
        qalc.q = q;
        qalc.command = ["qalc", "-t", "--", q.replace(/ to (?!-)/, " to -")];
        qalc.running = true;
      }
    }
  }

  // files
  // results for an older query or mode are dropped
  Process {
    id: fd
    property string q
    stdout: StdioCollector {
      onStreamFinished: if (root.mode === "files" && root.query.trim() === fd.q) root.files = text.split("\n").filter(l => l).map(l => root.home + "/" + l)
    }
  }

  // qalc
  Process {
    id: qalc
    property string q
    stdout: StdioCollector {
      onStreamFinished: {
        if (root.mode !== "apps" || root.query.trim() !== qalc.q)
          return;
        const v = text.trim().split("\n")[0];
        root.qalcResult = v && !/error|warning|unrecognized/i.test(v) ? v : "";
      }
    }
  }

  // run
  function run(cmd) {
    const p = runner.createObject(root, { command: ["sh", "-c", cmd], session: root.session });
    p.running = true;
  }

  Component {
    id: runner
    Process {
      id: proc
      property bool slow: false
      // the open it was started in
      property int session: -1
      // ends once it exited and both outputs are read
      property int code: -1
      property int streams: 0
      stdout: StdioCollector { id: out; onStreamFinished: { proc.streams++; proc.finish(); } }
      stderr: StdioCollector { id: err; onStreamFinished: { proc.streams++; proc.finish(); } }
      onExited: c => {
        code = c;
        finish();
      }
      function finish() {
        if (code < 0 || streams < 2)
          return;
        const text = (out.text + err.text).trim();
        // the launcher was closed or opened again since: only tell
        if (slow || session !== root.session || !root.open)
          Osd.notify("run", code === 0 ? "Done" : "Failed " + code, text.split("\n")[0], code !== 0, 4000);
        else if (code === 0 && !text)
          root.close();
        else
          root.runResult = { text: code ? (text ? text + "\n\n" : "") + "exit " + code : text, code: code };
        destroy();
      }
      property Timer slowTimer: Timer {
        interval: 1000
        running: proc.running
        onTriggered: {
          proc.slow = true;
          if (proc.session === root.session)
            root.close();
        }
      }
    }
  }

  // clipboard: cliphist; ids go as arguments, never inside the script
  property var clips: []
  property bool clipsLoaded: false
  property var thumbs: ({})
  property string clipText: ""
  property bool wipeArmed: false
  readonly property var clipSel: mode === "clip" ? results[selected] ?? null : null
  readonly property string pick: 'printf "%s\\t\\n" "$1" | cliphist decode'

  onSelectedChanged: wipeArmed = false
  onModeChanged: {
    gridOpen = false;
    wipeArmed = false;
    if (mode === "clip")
      loadClips();
  }
  function loadClips() {
    if (clipList.running)
      return;
    clipsLoaded = false;
    clipList.running = true;
  }
  onClipSelChanged: {
    clipText = "";
    if (clipSel && !clipSel.image)
      decoder.createObject(root, { id_: clipSel.id }).running = true;
  }
  function clipCopy(id) {
    Quickshell.execDetached(["sh", "-c", pick + ' | wl-copy', "sh", id]);
  }
  function clipDelete() {
    const c = clipSel;
    if (!c)
      return;
    wipeArmed = false;
    Quickshell.execDetached(["sh", "-c", 'printf "%s\\t\\n" "$1" | cliphist delete; rm -f "$2"', "sh", c.id, thumbPath(c.id)]);
    clips = clips.filter(x => x.id !== c.id);
    const t = Object.assign({}, thumbs);
    delete t[c.id];
    thumbs = t;
    selected = Math.min(selected, Math.max(0, results.length - 1));
  }
  // twice: the first only arms it
  function clipWipe() {
    if (!wipeArmed) {
      wipeArmed = true;
      return;
    }
    Quickshell.execDetached(["sh", "-c", 'cliphist wipe; rm -f "$1"/qs-clip-*', "sh", runDir]);
    clips = [];
    // ids start over after a wipe
    thumbs = {};
    wipeArmed = false;
  }
  // files: noisy dirs left out
  readonly property var fdNoise: [".git", "node_modules", ".cache", ".rustup", ".cargo", ".npm", ".pub-cache", ".oh-my-zsh", ".mozilla", ".config/mozilla", ".local/share/Trash"]
  // private to the user, unlike /tmp
  readonly property string runDir: Quickshell.env("XDG_RUNTIME_DIR") || "/tmp"
  function thumbPath(id) { return runDir + "/qs-clip-" + id; }
  function thumb(id) {
    if (thumbs[id] !== undefined)
      return;
    const t = Object.assign({}, thumbs);
    t[id] = "";
    thumbs = t;
    thumber.createObject(root, { id_: id }).running = true;
  }

  Process {
    id: clipList
    command: ["cliphist", "list"]
    property bool got: false
    onRunningChanged: if (running) got = false
    // empty or missing: the empty state, once it has really ended
    onExited: Qt.callLater(() => {
      if (!got)
        root.clips = [];
      root.clipsLoaded = true;
    })
    stdout: StdioCollector {
      onStreamFinished: {
        if (!text)
          return;
        clipList.got = true;
        root.clips = text.split("\n").filter(l => l.includes("\t")).map(l => {
          const i = l.indexOf("\t");
          const t = l.slice(i + 1);
          const c = { kind: "clip", id: l.slice(0, i), text: t, name: t, image: /^\[\[ binary data .*(png|jpe?g|webp|gif|bmp)/i.test(t) };
          c.action = () => root.clipCopy(c.id);
          return c;
        });
      }
    }
  }
  // one per selection: a late answer for another entry is dropped
  Component {
    id: decoder
    Process {
      property string id_
      command: ["sh", "-c", root.pick, "sh", id_]
      stdout: StdioCollector { onStreamFinished: if (root.clipSel?.id === id_) root.clipText = text }
      // later than the stream's last read
      onExited: destroy(1000)
    }
  }
  Component {
    id: thumber
    Process {
      property string id_
      readonly property string path: root.thumbPath(id_)
      command: ["sh", "-c", 'umask 077; [ -s "$2" ] || { ' + root.pick + ' > "$2.$$" && mv -f "$2.$$" "$2" || { rm -f "$2.$$"; exit 1; }; }', "sh", id_, path]
      onExited: code => {
        const t = Object.assign({}, root.thumbs);
        // failed: forgotten, so the row asks again next time it shows
        if (code === 0)
          t[id_] = "file://" + path;
        else
          delete t[id_];
        root.thumbs = t;
        destroy();
      }
    }
  }

  // usage
  FileView {
    id: usageFile
    path: Quickshell.stateDir + "/launcher.json"
    printErrors: false
    onLoaded: {
      try {
        root.usage = JSON.parse(text());
      } catch (err) {
        root.usage = {};
      }
    }
  }

  Component.onCompleted: {
    Quickshell.execDetached(["mkdir", "-p", Quickshell.stateDir]);
    // read once at start, so the first open already has the list
    loadClips();
  }

  IpcHandler {
    target: "launcher"
    function toggle(): void { root.toggle(); }
    function clipboard(): void { root.clipboard(); }
  }
}
