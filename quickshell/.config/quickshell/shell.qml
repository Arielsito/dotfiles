//@ pragma IconTheme Papirus-Dark
import QtQuick
import Quickshell

ShellRoot {
  // click outside closes the mode (before the bars: under them)
  Variants {
    model: Quickshell.screens
    PanelWindow {
      id: catchWin
      required property var modelData
      screen: modelData
      anchors { top: true; bottom: true; left: true; right: true }
      exclusionMode: ExclusionMode.Ignore
      color: "transparent"
      readonly property bool active: Shell.mode !== "none" && Shell.mode !== "launcher"
      mask: Region { item: catcher }
      MouseArea {
        id: catcher
        width: catchWin.active ? catchWin.width : 0
        height: catchWin.active ? catchWin.height : 0
        acceptedButtons: Qt.AllButtons
        // auth: swallowed, only Esc cancels
        onPressed: if (Shell.mode !== "auth") Shell.close(Shell.mode, true)
      }
    }
  }

  // capture: the frozen screen (before the bars: under them)
  Variants {
    model: Quickshell.screens
    CaptureFreeze {}
  }

  Variants {
    model: Quickshell.screens
    Bar {}
  }

  LauncherWindow {}
  SettingsWindow {}

  Idle {}
}
