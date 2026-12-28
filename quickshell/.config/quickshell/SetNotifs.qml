import QtQuick

// notifications: duration, grouping, rules per app
Column {
  width: parent?.width ?? 0
  spacing: 14
  readonly property var groups: [{ label: "5m", value: 5 }, { label: "15m", value: 15 }, { label: "30m", value: 30 }, { label: "1h", value: 60 }, { label: "3h", value: 180 }, { label: "1d", value: 1440 }]
  // apps from the history, plus the ones with a rule
  readonly property var apps: {
    const seen = new Map();
    const rules = valid();
    for (const a of Object.keys(rules).concat(Notifs.history.map(n => n.appName || n.desktopEntry || "")))
      if (a && !seen.has(a.toLowerCase()))
        seen.set(a.toLowerCase(), a);
    return [...seen.values()].sort((x, y) => x.localeCompare(y));
  }
  // the file's rules, names as written, bad ones left out
  function valid() {
    const out = {};
    const raw = Settings.raw.notifications ? Settings.raw.notifications.apps : null;
    if (raw && typeof raw === "object" && !Array.isArray(raw))
      for (const a in raw)
        if (raw[a] === "mute" || raw[a] === "hide")
          out[a] = raw[a];
    return out;
  }
  function rule(app, r) {
    const next = {};
    const old = valid();
    for (const a in old)
      if (a.toLowerCase() !== app.toLowerCase())
        next[a] = old[a];
    if (r)
      next[app] = r;
    Settings.set("notifications", { apps: next });
  }

  SettingCard {
    SettingRow {
      line: false
      title: "Duration"
      sub: "Longer ones stay up to twice as long."
      SettingSlider {
        from: 2
        to: 15
        stepSize: 1
        value: Settings.v.notifications.duration
        label: v => v + " s"
        onMoved: v => Settings.set("notifications", { duration: v })
      }
    }
    SettingRow {
      title: "Group within"
      sub: "Same app, close together, in one group."
      Choice {
        options: groups
        value: Settings.v.notifications.group
        onPicked: v => Settings.set("notifications", { group: v })
      }
    }
  }

  SettingCard {
    SettingRow {
      line: false
      title: "Per app"
      sub: apps.length ? "Mute: only in the history. Hide: never shown." : "No apps yet: they show up here after their first notification."
    }
    Repeater {
      model: apps
      SettingRow {
        required property string modelData
        title: modelData
        Choice {
          options: [{ label: "Show", value: "" }, { label: "Mute", value: "mute" }, { label: "Hide", value: "hide" }]
          value: Settings.appRule({ appName: modelData })
          onPicked: v => rule(modelData, v)
        }
      }
    }
  }
}
