import QtQuick

// motion
Column {
  width: parent?.width ?? 0
  SettingCard {
    SettingRow {
      line: false
      title: "Speed"
      sub: "Every animation, slower or faster."
      Choice {
        options: [{ label: "Slow", value: "slow" }, { label: "Normal", value: "normal" }, { label: "Fast", value: "fast" }]
        value: Settings.v.motion.speed
        onPicked: v => Settings.set("motion", { speed: v })
      }
    }
    SettingRow {
      title: "Reduced motion"
      sub: "No morphing: the island changes, then fades in."
      Switch {
        checked: Settings.reduced
        onToggled: on => Settings.set("motion", { reduced: on })
      }
    }
  }
}
