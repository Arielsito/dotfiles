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

  readonly property string dir: Settings.wallpapers
  onDirChanged: list.running = true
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

  // a path as a file url: #, ? and % stay in the name
  function url(p) {
    return p ? "file://" + p.split("/").map(encodeURIComponent).join("/") : "";
  }
  function move(step) {
    if (images.length)
      selected = Math.max(0, Math.min(images.length - 1, selected + step));
  }

  function apply() {
    const img = images[selected];
    if (!img)
      return;
    current = img;
    Quickshell.execDetached([Quickshell.env("HOME") + "/.config/matugen/apply.sh", img, Settings.mode]);
    close();
  }

  // fill new monitors
  Timer {
    id: fill
    interval: 1000
    running: true
    onTriggered: Quickshell.execDetached(["sh", "-c", 'img=$(sed -n 1p "$1"); [ -f "$img" ] || exit; awww query 2>/dev/null | sed -n "s/^[^:]*: \\([^:]*\\):.*displaying: color.*/\\1/p" | while read -r o; do awww img -o "$o" "$img" --transition-type "$2"; done', "sh", root.state, Settings.reduced ? "none" : "fade"])
  }
  Connections {
    target: Quickshell
    function onScreensChanged() { fill.restart(); }
  }

  // wallpapers
  Process {
    id: list
    command: ["sh", "-c", "find -H \"$1\" -maxdepth 1 -type f \\( -iname '*.jpg' -o -iname '*.jpeg' -o -iname '*.png' -o -iname '*.webp' \\) | sort -V", "_", root.dir]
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
      root.stateRead = true;
    }
  }

  // settings: dark/light and the terminal's opacity, applied once they differ
  property bool stateRead: false
  property real footAlpha: -1
  property bool footRead: false
  readonly property bool modeOff: Settings.loaded && stateRead && !!current && Settings.mode !== mode
  readonly property bool alphaOff: Settings.loaded && footRead && Math.abs(Settings.terminalOpacity - footAlpha) > 0.001
  // any change while off restarts the wait
  readonly property string wanted: [modeOff, alphaOff, Settings.mode, Settings.terminalOpacity, mode, footAlpha].join()
  onWantedChanged: if ((modeOff || alphaOff) && !applying.running) settle.restart()
  // waits out half-written edits
  Timer {
    id: settle
    interval: 500
    onTriggered: {
      const dir = Quickshell.env("HOME") + "/.config/matugen/";
      // alpha first, so apply.sh recolors with it; one after the other
      const steps = [];
      if (root.alphaOff)
        steps.push('"$0" "$1"');
      if (root.modeOff)
        steps.push('"$2" "$3" "$4"', '{ ! command -v gsettings >/dev/null || gsettings set org.gnome.desktop.interface color-scheme "$5"; }');
      if (!steps.length)
        return;
      applying.command = ["sh", "-c", steps.join(" && "), dir + "foot.sh", String(Settings.terminalOpacity), dir + "apply.sh", root.current, Settings.mode, Settings.mode === "light" ? "default" : "prefer-dark"];
      applying.running = true;
    }
  }
  // one run at a time; edits made meanwhile apply after it
  Process {
    id: applying
    onExited: code => {
      if (code !== 0)
        console.warn("themes: applying the settings failed");
      else if (root.modeOff || root.alphaOff)
        settle.restart();
    }
  }
  FileView {
    path: Quickshell.env("HOME") + "/.config/foot/alpha.ini"
    watchChanges: true
    printErrors: false
    onFileChanged: reload()
    onLoaded: {
      const m = text().match(/^alpha *= *([0-9.]+)/m);
      root.footAlpha = m ? +m[1] : -1;
      root.footRead = true;
    }
    // missing: written on the first start
    onLoadFailed: {
      root.footAlpha = -1;
      root.footRead = true;
    }
  }

  IpcHandler {
    target: "themes"
    function toggle(): void { root.toggle(); }
  }
}
