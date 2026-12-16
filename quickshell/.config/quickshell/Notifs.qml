pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Services.Notifications

Singleton {
  id: root

  // burst: from the island opening until it closes, oldest first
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
  readonly property bool open: Shell.mode === "history"

  function time(n) {
    return Qt.formatTime(new Date(times[n.id] ?? Date.now()), "hh:mm");
  }

  function clear() {
    end();
    for (const n of server.trackedNotifications.values.slice())
      n.dismiss();
  }

  function iconFor(n) {
    if (n.image)
      return n.image;
    const i = n.appIcon || n.desktopEntry;
    if (i.startsWith("/") || i.startsWith("file:"))
      return i;
    return i ? Quickshell.iconPath(i, true) : "";
  }

  function isCritical(n) {
    return n?.urgency === NotificationUrgency.Critical;
  }

  // 4 s, +1 s per extra line of body, up to 8 s
  function duration(n) {
    const lines = Math.ceil((n.body ?? "").length / 50);
    return Math.min(8000, 4000 + 1000 * Math.max(0, lines - 2));
  }

  // newest critical first, else newest
  function next() {
    const crit = burst.filter(isCritical);
    const list = crit.length ? crit : burst;
    return list[list.length - 1];
  }

  function arrive(n) {
    times[n.id] = Date.now();
    burst = burst.concat([n]);
    n.closed.connect(() => drop(n));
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

  function activate() {
    const n = current;
    if (!n)
      return;
    const a = n.actions.find(a => a.identifier === "default");
    if (a)
      a.invoke();
    n.resident ? drop(n) : n.dismiss();
  }

  NotificationServer {
    id: server
    bodySupported: true
    actionsSupported: true
    imageSupported: true
    persistenceSupported: true
    onNotification: n => {
      n.tracked = true;
      root.arrive(n);
    }
  }

  IpcHandler {
    target: "notifications"
    function toggle(): void { Shell.toggle("history"); }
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
