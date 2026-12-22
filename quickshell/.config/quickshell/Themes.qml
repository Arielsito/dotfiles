pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

Singleton {
  id: root

  readonly property bool open: Shell.mode === "themes"
  property string output: ""
  property var images: []
  property int selected: 0
  property string current: ""
  property string mode: "dark"

  readonly property string dir: Quickshell.env("HOME") + "/Pictures/Wallpapers"
  readonly property string state: Quickshell.env("HOME") + "/.cache/matugen/current"

  function toggle() {
    Shell.toggle("themes");
  }

  onOpenChanged: {
    if (!open)
      return;
    output = Shell.output;
    list.running = true;
  }

  function close() {
    Shell.close("themes");
  }
  // thumbnails ready before the first open
  Component.onCompleted: list.running = true

  function move(step) {
    if (images.length)
      selected = Math.max(0, Math.min(images.length - 1, selected + step));
  }

  function apply() {
    const img = images[selected];
    if (!img)
      return;
    current = img;
    Quickshell.execDetached([Quickshell.env("HOME") + "/.config/matugen/apply.sh", img, mode]);
    close();
  }

  // fill new monitors
  Timer {
    id: fill
    interval: 1000
    running: true
    onTriggered: Quickshell.execDetached(["sh", "-c", 'img=$(sed -n 1p "$1"); [ -f "$img" ] || exit; awww query 2>/dev/null | sed -n "s/^[^:]*: \\([^:]*\\):.*displaying: color.*/\\1/p" | while read -r o; do awww img -o "$o" "$img" --transition-type fade; done', "sh", root.state])
  }
  Connections {
    target: Quickshell
    function onScreensChanged() { fill.restart(); }
  }

  // wallpapers
  Process {
    id: list
    command: ["sh", "-c", "find \"$1\" -maxdepth 1 -type f \\( -iname '*.jpg' -o -iname '*.jpeg' -o -iname '*.png' -o -iname '*.webp' \\) | sort -V", "_", root.dir]
    stdout: StdioCollector {
      onStreamFinished: {
        const imgs = text.split("\n").filter(l => l);
        if (imgs.join() !== root.images.join())
          root.images = imgs;
        root.selected = Math.max(0, root.images.indexOf(root.current));
      }
    }
  }

  // last applied
  FileView {
    path: root.state
    watchChanges: true
    printErrors: false
    onFileChanged: reload()
    onLoaded: {
      const l = text().split("\n");
      root.current = l[0] ?? "";
      root.mode = l[1] || "dark";
    }
  }

  IpcHandler {
    target: "themes"
    function toggle(): void { root.toggle(); }
  }
}
