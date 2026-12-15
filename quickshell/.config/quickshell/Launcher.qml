pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

Singleton {
  id: root

  property bool open: false
  property string mode: "apps"
  property string output: ""
  property string query: ""
  property int selected: 0
  property var usage: ({})
  property var files: []
  property string qalcResult: ""
  property var runResult: null

  readonly property string home: Quickshell.env("HOME")
  readonly property color calcColor: Theme.blue

  readonly property var modes: ({
    apps: { prefix: "", name: "Apps", color: Theme.accent, hint: "Search apps" },
    run: { prefix: ">", name: "Run", color: Theme.red, hint: "Run a command" },
    files: { prefix: "/", name: "Files", color: Theme.yellow, hint: "Search files" },
    web: { prefix: "?", name: "Web", color: Theme.cyan, hint: "Search the web" }
  })

  function toggle() {
    open ? close() : show();
  }

  function show() {
    output = Niri.focusedOutput;
    mode = "apps";
    query = "";
    selected = 0;
    files = [];
    runResult = null;
    open = true;
  }

  function close() {
    open = false;
  }

  function move(step) {
    if (results.length > 0)
      selected = (selected + step + results.length) % results.length;
  }

  readonly property var results: {
    const q = query.trim();
    if (!q)
      return [];
    switch (mode) {
    case "apps": {
      const v = isMath(q) ? (calc(q) ?? (qalcResult || null)) : null;
      const apps = searchApps(q.toLowerCase());
      return v === null ? apps : [{ kind: "calc", name: String(v), detail: "Copy result", action: () => Quickshell.execDetached(["wl-copy", String(v)]) }, ...apps];
    }
    case "run":
      return [{ kind: "run", name: q, detail: "Enter: run   Shift+Enter: terminal", action: () => run(q) }];
    case "files":
      return files.map(p => ({
        kind: "file",
        name: p.slice(p.lastIndexOf("/") + 1),
        detail: p.slice(0, p.lastIndexOf("/")).replace(home, "~"),
        action: () => Quickshell.execDetached(["xdg-open", p])
      }));
    case "web":
      return [{ kind: "web", name: q, detail: "Search the web", action: () => Quickshell.execDetached(["xdg-open", "https://duckduckgo.com/?q=" + encodeURIComponent(q)]) }];
    }
    return [];
  }

  function activate(i, shift) {
    const r = results[i ?? selected];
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
    }
    close();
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
  function isMath(q) {
    return /\d/.test(q) && !/^\d+(\.\d+)?$/.test(q) && /^([\d(.\-]|(sqrt|sin|cos|tan|log|ln|abs|pi)\b)/i.test(q);
  }

  function calc(q) {
    const fns = ["sqrt", "sin", "cos", "tan", "asin", "acos", "atan", "log2", "log10", "abs", "floor", "ceil", "round", "pow", "min", "max", "exp"];
    let e = q.replace(/\^/g, "**").replace(/×/g, "*").replace(/,/g, ".");
    if (!/^[\d\s+\-*/%().a-z]*$/i.test(e))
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
      if (fns.includes(l))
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
        fd.command = ["sh", "-c", "cd ~ && fd --type f --hidden --exclude .git --exclude node_modules . | fzf --filter \"$1\" --scheme=path | head -40", "_", q];
        fd.running = true;
      } else if (root.mode === "apps") {
        qalc.running = false;
        qalc.command = ["qalc", "-t", "--", q.replace(/ to (?!-)/, " to -")];
        qalc.running = true;
      }
    }
  }

  // files
  Process {
    id: fd
    stdout: StdioCollector {
      onStreamFinished: root.files = text.split("\n").filter(l => l).map(l => root.home + "/" + l)
    }
  }

  // qalc
  Process {
    id: qalc
    stdout: StdioCollector {
      onStreamFinished: {
        const v = text.trim().split("\n")[0];
        root.qalcResult = v && !/error|warning|unrecognized/i.test(v) ? v : "";
      }
    }
  }

  // run
  function run(cmd) {
    const p = runner.createObject(root, { command: ["sh", "-c", cmd] });
    p.running = true;
  }

  Component {
    id: runner
    Process {
      id: proc
      property bool slow: false
      stdout: StdioCollector { id: out }
      stderr: StdioCollector { id: err }
      onExited: code => {
        const text = (out.text + err.text).trim();
        if (slow)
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
          root.close();
        }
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

  Connections {
    target: Niri
    function onMoved() {
      if (root.open)
        root.close();
    }
  }

  Component.onCompleted: Quickshell.execDetached(["mkdir", "-p", Quickshell.stateDir])

  IpcHandler {
    target: "launcher"
    function toggle(): void { root.toggle(); }
  }
}
