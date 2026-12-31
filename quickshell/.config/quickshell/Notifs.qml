pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Services.Notifications

Singleton {
  id: root

  // burst, oldest first
  property var burst: []
  property var current: null
  readonly property bool active: current !== null
  readonly property bool critical: isCritical(current)
  readonly property int others: Math.max(0, burst.length - 1)
  property bool hovered: false
  property real shownAt: 0

  // history: newest first
  readonly property var history: server.trackedNotifications.values.slice().reverse()
  property var times: ({})

  // groups, newest first
  property var groupOf: ({})
  property var lastGroup: ({})
  property int groupCount: 0
  readonly property var groups: {
    const m = new Map();
    for (const n of history) {
      const key = groupOf[n.id] ?? "n" + n.id;
      if (!m.has(key))
        m.set(key, { key: key, app: n.appName || n.desktopEntry || "", items: [] });
      m.get(key).items.push(n);
    }
    return [...m.values()];
  }
  function group(key) {
    return groups.find(g => g.key === key) ?? null;
  }

  // group before tracking
  function assign(n) {
    const now = Date.now();
    times[n.id] = now;
    const app = n.appName || n.desktopEntry || "";
    const last = lastGroup[app];
    const key = last && now - last.time < Settings.groupWindow ? last.key : "g" + (++groupCount);
    groupOf[n.id] = key;
    lastGroup[app] = { key: key, time: now };
  }
  readonly property bool open: Shell.mode === "history"
  // new since the history was last open
  property real seenAt: Date.now()
  onOpenChanged: seenAt = Date.now()
  readonly property int fresh: history.filter(n => (times[n.id] ?? 0) > seenAt).length

  // focus
  readonly property bool focusMode: saved.focus
  onFocusModeChanged: {
    if (!focusMode)
      return;
    waiting = [];
    hold();
  }
  PersistentProperties {
    id: saved
    reloadableId: "notifs"
    property bool focus: false
    // ms, 0 = until turned off
    property real focusEnd: 0
    property string focusPick: ""
  }
  readonly property real focusEnd: saved.focusEnd
  readonly property string focusPick: saved.focusPick
  // pick: "hour", "tomorrow" (07:00), "off" (until turned off)
  function setFocus(pick) {
    const d = new Date();
    if (pick === "tomorrow") {
      d.setDate(d.getDate() + (d.getHours() >= 7 ? 1 : 0));
      d.setHours(7, 0, 0, 0);
    }
    saved.focusEnd = pick === "hour" ? Date.now() + 3600000 : pick === "tomorrow" ? d.getTime() : 0;
    saved.focusPick = pick;
    saved.focus = true;
  }
  // checks the clock, so a suspend can't stretch it
  Timer {
    running: root.focusMode && root.focusEnd > 0
    interval: 10000
    repeat: true
    triggeredOnStart: true
    onTriggered: if (Date.now() >= root.focusEnd) {
      saved.focusEnd = 0;
      saved.focus = false;
    }
  }

  // held by a mode
  readonly property bool held: Shell.mode === "themes" || Shell.mode === "history" || Shell.mode === "control" || Shell.mode === "hub" || Shell.mode === "timer" || Shell.mode === "month" || Shell.mode === "power" || Shell.mode === "player" || Shell.mode === "capture" || Shell.mode === "auth" || Lock.locked
  property var waiting: []
  readonly property bool unseen: held && waiting.length > 0
  onHeldChanged: held ? hold() : release()

  function hold() {
    const crit = burst.filter(isCritical);
    if (crit.length === burst.length)
      return;
    burst = crit;
    crit.length ? show(next()) : end();
  }

  // still recent when the mode closes: toast it
  function release() {
    const now = Date.now();
    const recent = focusMode ? [] : waiting.filter(n => now - times[n.id] < duration(n));
    waiting = [];
    if (!recent.length)
      return;
    burst = burst.concat(recent);
    if (!critical)
      show(next());
  }

  function time(n) {
    return Qt.formatTime(new Date(times[n.id] ?? Date.now()), Settings.timeText);
  }

  function clear(list) {
    if (!list)
      end();
    for (const n of list ?? server.trackedNotifications.values.slice())
      n?.dismiss();
  }

  function iconFor(n) {
    if (!n)
      return "";
    if (n.image)
      return n.image;
    const i = n.appIcon || n.desktopEntry || "";
    if (i.startsWith("/") || i.startsWith("file:"))
      return i;
    return i ? Quickshell.iconPath(i, true) : "";
  }

  function isCritical(n) {
    return n?.urgency === NotificationUrgency.Critical;
  }

  // base, +1 s per extra line of body, up to twice the base
  function duration(n) {
    const lines = Math.ceil((n.body ?? "").length / 50);
    const base = Settings.notifDuration;
    return Math.min(2 * base, base + 1000 * Math.max(0, lines - 2));
  }

  // newest critical first, else newest
  function next() {
    const crit = burst.filter(isCritical);
    const list = crit.length ? crit : burst;
    return list[list.length - 1];
  }

  function arrive(n) {
    const id = n.id;
    n.closed.connect(() => {
      drop(n);
      // prune maps
      Qt.callLater(() => {
        delete times[id];
        delete groupOf[id];
      });
    });
    if (focusMode && !isCritical(n) || Settings.appRule(n) === "mute")
      return;
    if (held && !isCritical(n)) {
      // the history shows it already: no badge, no toast later
      if (Shell.mode !== "history")
        waiting = waiting.concat([n]);
      return;
    }
    burst = burst.concat([n]);
    if (!current || Date.now() - shownAt < 300)
      show(next());
    else if (!critical || isCritical(n)) {
      swap.interval = Math.max(300, 1200 - (Date.now() - shownAt));
      swap.restart();
    }
  }

  function show(n) {
    current = n;
    shownAt = Date.now();
    if (isCritical(n))
      hide.stop();
    else {
      hide.interval = duration(n);
      hide.restart();
    }
  }

  function drop(n) {
    waiting = waiting.filter(x => x !== n);
    if (!burst.includes(n))
      return;
    burst = burst.filter(x => x !== n);
    if (current === n)
      burst.length ? show(next()) : end();
  }

  function end() {
    swap.stop();
    hide.stop();
    current = null;
    burst = [];
  }

  function dismiss() {
    current?.dismiss();
  }

  function dismissAll() {
    const all = burst;
    end();
    for (const n of all)
      n.dismiss();
  }

  // default action
  function defaultAction(n) {
    return n?.actions?.find(a => a.identifier === "default") ?? null;
  }

  // from the history
  function invoke(n) {
    if (!n)
      return;
    defaultAction(n)?.invoke();
    if (!n.resident)
      n.dismiss();
    Shell.close("history", true);
  }

  function activate() {
    const n = current;
    if (!n)
      return;
    defaultAction(n)?.invoke();
    n.resident ? drop(n) : n.dismiss();
  }

  NotificationServer {
    id: server
    bodySupported: true
    actionsSupported: true
    imageSupported: true
    persistenceSupported: true
    onNotification: n => {
      // per app rule: hide drops it, mute keeps it only in the history
      if (Settings.appRule(n) === "hide")
        return;
      root.assign(n);
      n.tracked = true;
      root.arrive(n);
    }
  }

  function toggleFocus() {
    saved.focusEnd = 0;
    saved.focusPick = "off";
    saved.focus = !saved.focus;
  }

  IpcHandler {
    target: "notifications"
    function toggle(): void { Shell.toggle("history"); }
    function focus(): void { root.toggleFocus(); }
  }

  Timer {
    id: swap
    onTriggered: root.hovered ? restart() : root.show(root.next())
  }

  Timer {
    id: hide
    onTriggered: root.hovered ? restart() : root.end()
  }
}
