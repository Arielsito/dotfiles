import QtQuick
import Quickshell

// launcher: the apps hidden from All apps
Column {
  width: parent?.width ?? 0
  spacing: 14
  // ids as saved; one no longer installed shows its id
  readonly property var hidden: Settings.hiddenApps
  function entry(id) { return DesktopEntries.applications.values.find(x => x?.id === id) ?? null; }

  SettingCard {
    SettingRow {
      line: false
      title: "Hidden apps"
      sub: hidden.length ? "Left out of All apps; the search still finds them." : "None hidden. Ctrl+H in All apps hides one."
    }
    Repeater {
      // by id: only the shown one leaves
      model: ScriptModel { values: hidden }
      SettingRow {
        id: row
        required property string modelData
        readonly property var app: entry(modelData)
        title: app?.name ?? modelData
        iconSlot: true
        icon: app ? Quickshell.iconPath(app.icon, true) : ""
        // leaving the page mid-fold still shows it
        Component.onDestruction: if (leave.running) Launcher.unhide(modelData)
        // in with a fade; out: fades, folds, then it's gone
        opacity: 0
        Component.onCompleted: opacity = 1
        Behavior on opacity { NumberAnimation { duration: Theme.base } }
        property real fold: 1
        height: implicitHeight * fold
        clip: true
        SequentialAnimation {
          id: leave
          NumberAnimation { target: row; property: "opacity"; to: 0; duration: Theme.fast }
          NumberAnimation { target: row; property: "fold"; to: 0; duration: Settings.reduced ? 0 : Theme.base; easing.type: Easing.InOutCubic }
          ScriptAction { script: Launcher.unhide(row.modelData) }
        }
        Pill {
          text: "Show"
          enabled: !leave.running
          onClicked: leave.start()
        }
      }
    }
  }
}
