import QtQuick
import Quickshell.Io

// appearance
Column {
  width: parent?.width ?? 0
  SettingCard {
    SettingRow {
      line: false
      title: "Mode"
      sub: "Colors from the wallpaper, dark or light."
      Choice {
        options: [{ label: "Dark", value: "dark" }, { label: "Light", value: "light" }]
        value: Settings.mode
        onPicked: v => Settings.set("appearance", { mode: v })
      }
    }
    SettingRow {
      title: "Terminal opacity"
      sub: "The terminal's background."
      SettingSlider {
        from: 0.3
        to: 1
        stepSize: 0.05
        value: Settings.terminalOpacity
        label: v => Math.round(v * 100) + " %"
        onMoved: v => Settings.set("appearance", { terminalOpacity: v })
      }
    }
    SettingRow {
      title: "Window blur"
      sub: "Blurs what's behind each window."
      Switch {
        checked: Settings.blur
        onToggled: on => Settings.set("appearance", { blur: on })
      }
    }
    SettingRow {
      title: "Inactive window opacity"
      sub: "On top of each window's own transparency."
      SettingSlider {
        from: 0.5
        to: 1
        stepSize: 0.05
        value: Settings.inactiveOpacity
        label: v => Math.round(v * 100) + " %"
        onMoved: v => Settings.set("appearance", { inactiveOpacity: v })
      }
    }
    SettingRow {
      title: "Wallpaper folder"
      sub: "Where the theme picker looks."
      warning: folder.missing ? "This folder doesn't exist." : ""
      // checked on open and on each change
      Process {
        id: folder
        property bool missing: false
        command: ["test", "-d", Settings.wallpapers]
        running: true
        onCommandChanged: { running = false; running = true; }
        onExited: code => missing = code !== 0
      }
      Field {
        text: Settings.v.appearance.wallpapers
        placeholder: "~/Pictures/Wallpapers"
        onAccepted: t => t.trim() && Settings.set("appearance", { wallpapers: t.trim() })
      }
    }
  }
}
