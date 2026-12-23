pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

Singleton {
  id: root

  property var workspaces: []
  property var windows: ({})
  // id -> { app_id, title }
  property var names: ({})
  readonly property string focusedOutput: workspaces.find(w => w.is_focused)?.output ?? ""
  property int casts: 0

  signal moved()
  // a new window or the overview: closes even window capture
  signal interrupted()

  function workspacesOn(output) {
    return workspaces.filter(w => w.output === output).sort((a, b) => a.idx - b.idx);
  }

  // the active workspace's window on an output
  function activeWindow(output) {
    return workspaces.find(w => w.output === output && w.is_active)?.active_window_id ?? null;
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
    } else if (ev.WorkspaceActiveWindowChanged) {
      const a = ev.WorkspaceActiveWindowChanged;
      workspaces = workspaces.map(w => w.id === a.workspace_id ? Object.assign({}, w, { active_window_id: a.active_window_id }) : w);
    } else if (ev.WindowFocusChanged) {
      if (ev.WindowFocusChanged.id !== null)
        moved();
    } else if (ev.WindowsChanged) {
      const m = {};
      const n = {};
      for (const w of ev.WindowsChanged.windows) {
        m[w.id] = w.workspace_id;
        n[w.id] = { app_id: w.app_id ?? "", title: w.title ?? "" };
      }
      windows = m;
      names = n;
    } else if (ev.WindowOpenedOrChanged) {
      const w = ev.WindowOpenedOrChanged.window;
      // a new window moves you away, a title change doesn't
      const fresh = !(w.id in windows);
      windows = Object.assign({}, windows, { [w.id]: w.workspace_id });
      names = Object.assign({}, names, { [w.id]: { app_id: w.app_id ?? "", title: w.title ?? "" } });
      if (fresh) {
        moved();
        interrupted();
      }
    } else if (ev.OverviewOpenedOrClosed) {
      if (ev.OverviewOpenedOrClosed.is_open) {
        moved();
        interrupted();
      }
    } else if (ev.CastsChanged) {
      casts = ev.CastsChanged.casts.filter(c => c.kind !== "WlrScreencopy").length;
    } else if (Object.keys(ev)[0].startsWith("Cast")) {
      castsQuery.running = true;
    } else if (ev.WindowClosed) {
      const m = Object.assign({}, windows);
      delete m[ev.WindowClosed.id];
      windows = m;
      const n = Object.assign({}, names);
      delete n[ev.WindowClosed.id];
      names = n;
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
