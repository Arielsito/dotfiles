import QtQuick
import Quickshell
import Quickshell.Io

// about: versions and the dotfiles
Column {
  id: root
  width: parent?.width ?? 0
  property string niri: ""
  property string qs: ""
  property string qt: ""
  property string repo: ""

  Process {
    running: true
    // one line each, even when a tool is missing
    command: ["sh", "-c", "printf '%s\\n' \"$(niri --version 2>/dev/null | head -1)\" \"$(qs --version 2>/dev/null | head -1)\" \"$(qmake6 --version 2>/dev/null | sed -n 's/^Using Qt version \\([^ ]*\\).*/\\1/p')\" \"$(git -C \"$0\" remote get-url origin 2>/dev/null)\"", Quickshell.shellDir]
    stdout: StdioCollector {
      onStreamFinished: {
        const l = text.split("\n");
        root.niri = (l[0] ?? "").replace(/^niri\s+/, "").replace(/\s*\(.*$/, "");
        root.qs = (l[1] ?? "").replace(/^Quickshell\s+/, "").replace(/\s*\(.*$/, "");
        root.qt = l[2] ?? "";
        root.repo = (l[3] ?? "").trim().replace(/^git@([^:]+):/, "https://$1/").replace(/\.git$/, "");
      }
    }
  }

  SettingCard {
    SettingRow { line: false; title: "niri"; Text { text: root.niri || "…"; color: Theme.ui.muted; font.family: Theme.font; font.pixelSize: Theme.fontLabel } }
    SettingRow { title: "Quickshell"; Text { text: root.qs || "…"; color: Theme.ui.muted; font.family: Theme.font; font.pixelSize: Theme.fontLabel } }
    SettingRow { title: "Qt"; Text { text: root.qt || "…"; color: Theme.ui.muted; font.family: Theme.font; font.pixelSize: Theme.fontLabel } }
    SettingRow {
      title: "Dotfiles"
      Text {
        text: root.repo.replace(/^https:\/\//, "") || "…"
        id: repoText
        readonly property bool lit: repoArea.containsMouse || activeFocus
        // a link: accent and a faint underline, both brighten on hover
        color: lit ? Qt.lighter(Theme.ui.accent, Theme.ui.light ? 0.8 : 1.2) : Theme.ui.accent
        font.family: Theme.font
        font.pixelSize: Theme.fontLabel
        Behavior on color { ColorAnimation { duration: Theme.fast } }
        Rectangle {
          y: parent.height - 1
          width: parent.width
          height: 1
          color: parent.color
          opacity: repoText.lit ? 1 : 0.35
          Behavior on opacity { NumberAnimation { duration: Theme.fast } }
        }
        activeFocusOnTab: repoArea.enabled
        Keys.onReturnPressed: repoArea.clicked(null)
        Keys.onEnterPressed: repoArea.clicked(null)
        Keys.onSpacePressed: repoArea.clicked(null)
        MouseArea {
          id: repoArea
          anchors.fill: parent
          enabled: root.repo.startsWith("https://")
          hoverEnabled: true
          cursorShape: Qt.PointingHandCursor
          onClicked: Quickshell.execDetached(["xdg-open", root.repo])
        }
      }
    }
  }
}
