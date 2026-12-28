import QtQuick

// power and lock: idle times, lock message
Column {
  id: root
  width: parent?.width ?? 0
  spacing: 14
  // keeps dim < lock < off by pushing the others
  function idle(key, m) {
    const i = Object.assign({}, Settings.v.idle);
    i[key] = m;
    if (key === "dim") {
      i.lock = Math.max(i.lock, m + 1);
      i.off = Math.max(i.off, i.lock + 1);
    } else if (key === "lock") {
      i.dim = Math.min(i.dim, m - 1);
      i.off = Math.max(i.off, m + 1);
    } else if (key === "off") {
      i.lock = Math.min(i.lock, m - 1);
      i.dim = Math.min(i.dim, i.lock - 1);
    }
    if (i.dim >= 1 && i.off <= 240)
      Settings.set("idle", i);
  }
  function mins(v) { return v + " min"; }

  SettingCard {
    SettingRow {
      line: false
      title: "Dim the screen"
      SettingSlider { from: 1; to: 58; value: Settings.idleDim; label: root.mins; onMoved: v => root.idle("dim", v) }
    }
    SettingRow {
      title: "Lock"
      SettingSlider { from: 2; to: 59; value: Settings.idleLock; label: root.mins; onMoved: v => root.idle("lock", v) }
    }
    SettingRow {
      title: "Turn the screen off"
      SettingSlider { from: 3; to: 60; value: Settings.idleOff; label: root.mins; onMoved: v => root.idle("off", v) }
    }
    SettingRow {
      title: "Suspend"
      sub: "Only on battery."
      SettingSlider { from: 5; to: 120; stepSize: 5; value: Settings.idleSuspend; label: root.mins; onMoved: v => Settings.set("idle", { suspend: v }) }
    }
  }

  SettingCard {
    SettingRow {
      line: false
      title: "Lock message"
      sub: "Shown under the date on the lock screen."
      Field {
        text: Settings.lockMessage
        placeholder: "Nothing"
        maxLength: 80
        onAccepted: t => Settings.set("lock", { message: t.trim() })
      }
    }
  }
}
