pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

Singleton {
  id: root

  property var workspaces: []
  property var windows: ({})
  // id: app-id
  property var apps: ({})
  function find(app) {
    for (const id in apps)
      if (apps[id] === app)
        return Number(id);
    return -1;
  }
  readonly property string focusedOutput: workspaces.find(w => w.is_focused)?.output ?? ""
  property int casts: 0

  signal moved()

  function workspacesOn(output) {
    return workspaces.filter(w => w.output === output).sort((a, b) => a.idx - b.idx);
  }

  function hasWindows(wsId) {
    for (const id in windows)
      if (windows[id] === wsId)
        return true;
    return false;
  }

  function handle(ev) {
    if (ev.WorkspacesChanged) {
      workspaces = ev.WorkspacesChanged.workspaces;
    } else if (ev.WorkspaceActivated) {
      const id = ev.WorkspaceActivated.id;
      const focused = ev.WorkspaceActivated.focused;
      const target = workspaces.find(w => w.id === id);
      if (!target)
        return;
      workspaces = workspaces.map(w => Object.assign({}, w, {
        is_active: w.output === target.output ? w.id === id : w.is_active,
        is_focused: focused ? w.id === id : w.is_focused
      }));
      moved();
    } else if (ev.WindowFocusChanged) {
      if (ev.WindowFocusChanged.id !== null)
        moved();
    } else if (ev.WindowsChanged) {
      const m = {}, a = {};
      for (const w of ev.WindowsChanged.windows) {
        m[w.id] = w.workspace_id;
        a[w.id] = w.app_id;
      }
      windows = m;
      apps = a;
    } else if (ev.WindowOpenedOrChanged) {
      const w = ev.WindowOpenedOrChanged.window;
      // a new window moves you away, a title change doesn't
      const fresh = !(w.id in windows);
      windows = Object.assign({}, windows, { [w.id]: w.workspace_id });
      apps = Object.assign({}, apps, { [w.id]: w.app_id });
      if (fresh)
        moved();
    } else if (ev.OverviewOpenedOrClosed) {
      if (ev.OverviewOpenedOrClosed.is_open)
        moved();
    } else if (ev.CastsChanged) {
      casts = ev.CastsChanged.casts.filter(c => c.kind !== "WlrScreencopy").length;
    } else if (Object.keys(ev)[0].startsWith("Cast")) {
      castsQuery.running = true;
    } else if (ev.WindowClosed) {
      const m = Object.assign({}, windows);
      delete m[ev.WindowClosed.id];
      windows = m;
      const a = Object.assign({}, apps);
      delete a[ev.WindowClosed.id];
      apps = a;
    }
  }

  Process {
    id: stream
    running: true
    command: ["niri", "msg", "-j", "event-stream"]
    stdout: SplitParser {
      onRead: line => {
        try {
          root.handle(JSON.parse(line));
        } catch (e) {
          console.warn("niri: bad event", e);
        }
      }
    }
    onExited: restart.start()
  }

  Process {
    id: castsQuery
    command: ["niri", "msg", "-j", "casts"]
    stdout: StdioCollector {
      onStreamFinished: {
        try {
          root.casts = JSON.parse(text).filter(c => c.kind !== "WlrScreencopy").length;
        } catch (e) {}
      }
    }
  }

  Timer {
    id: restart
    interval: 1000
    onTriggered: stream.running = true
  }
}
