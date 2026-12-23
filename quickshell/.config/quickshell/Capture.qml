pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

// screenshots and recording from the island
Singleton {
  id: root

  readonly property bool open: Shell.mode === "capture"
  // shot | rec
  property string kind: "shot"
  // area | screen | window
  property string option: "area"
  // none | system | mic
  property string audio: "none"
  readonly property var options: kind === "shot" ? ["area", "screen", "window"] : ["area", "screen"]

  // the frozen screen
  property string output: ""
  property string frozen: ""
  property int stamp: 0
  // photo pixels per logical pixel
  property real scale: 1
  readonly property string tmp: Quickshell.env("XDG_RUNTIME_DIR") + "/qs-cap-"

  function toggle() {
    settle.stop();
    if (busy)
      return;
    if (Control.recording)
      Control.toggleRecord();
    else if (open)
      Shell.close("capture", true);
    else
      freeze(Niri.focusedOutput || Quickshell.screens[0]?.name || "");
  }
  // opened from somewhere else (the control center)
  property string from: ""
  function openFrom(k, f) {
    kind = k;
    if (!options.includes(option))
      option = "area";
    from = f ?? "";
    // that panel closes before the photo, so it's not in it
    Shell.close(Shell.mode, true);
    settle.restart();
  }
  Timer {
    id: settle
    interval: Theme.morph + 100
    onTriggered: {
      if (Shell.mode === "none")
        root.freeze(Niri.focusedOutput || Quickshell.screens[0]?.name || "");
      else
        root.from = "";
    }
  }

  // the screen is photographed first, with the pill as it is
  function freeze(out) {
    if (!out || grab.running || busy)
      return;
    output = out;
    area = Qt.rect(0, 0, 0, 0);
    // uncompressed: ~30 ms instead of ~500
    grab.command = ["sh", "-c", 'umask 077; grim -t ppm -o "$1" "$2.$$" && mv -f "$2.$$" "$2"', "_", out, tmp + out + ".ppm"];
    grab.running = true;
  }
  Process {
    id: grab
    onExited: code => {
      if (code !== 0) {
        root.from = "";
        Osd.notify("", "Capture failed", "", true, 3000);
        return;
      }
      root.stamp++;
      root.frozen = root.tmp + root.output + ".ppm";
    }
  }
  // the freeze calls this once the photo covers the screen
  function covered() {
    Shell.toggle("capture", output, from);
    from = "";
  }
  // keep: the saver takes the file
  function thaw(keep) {
    if (!frozen)
      return;
    if (!keep)
      Quickshell.execDetached(["rm", "-f", frozen]);
    frozen = "";
  }
  onOpenChanged: if (!open && !busy) thaw()

  // move between options and modes
  function move(d) {
    const i = options.indexOf(option);
    option = options[Math.max(0, Math.min(options.length - 1, i + d))];
  }
  function switchKind() {
    kind = kind === "shot" ? "rec" : "shot";
    if (!options.includes(option))
      option = "area";
  }
  function cycleAudio() {
    audio = audio === "none" ? "system" : audio === "system" ? "mic" : "none";
  }

  // the selected area, in the frozen screen's coordinates
  property rect area: Qt.rect(0, 0, 0, 0)
  readonly property bool hasArea: area.width > 2 && area.height > 2
  property bool dragging: false
  onOptionChanged: {
    area = Qt.rect(0, 0, 0, 0);
    remember();
  }
  onKindChanged: remember()
  onAudioChanged: remember()

  // the last choice, kept across restarts
  property bool loaded: false
  function remember() {
    if (loaded)
      prefs.setText(JSON.stringify({ kind: kind, option: option, audio: audio }));
  }
  FileView {
    id: prefs
    path: Quickshell.stateDir + "/capture.json"
    printErrors: false
    onLoaded: {
      try {
        const p = JSON.parse(text());
        root.kind = p.kind === "rec" ? "rec" : "shot";
        root.option = root.options.includes(p.option) ? p.option : "area";
        root.audio = ["none", "system", "mic"].includes(p.audio) ? p.audio : "none";
      } catch (err) {}
      root.loaded = true;
    }
    onLoadFailed: root.loaded = true
  }

  // capture: busy keeps the photo while it's saved
  property bool busy: false
  property bool edit: false
  function capture(withEdit) {
    if (!open || busy || (option === "area" && !hasArea))
      return;
    edit = !!withEdit;
    busy = true;
    if (kind === "shot" && option !== "window") {
      store(option === "area" ? Qt.rect(Math.round(area.x * scale), Math.round(area.y * scale), Math.round(area.width * scale), Math.round(area.height * scale)) : null);
    } else {
      // window and recording: the island and the photo leave first
      Shell.close("capture", true);
      thaw();
      later.restart();
    }
  }
  Timer {
    id: later
    interval: Theme.morph + 100
    onTriggered: {
      if (root.kind === "rec")
        root.record();
      else
        win.running = true;
    }
  }
  // record: the area in the layout's coordinates, or the whole screen
  function record() {
    busy = false;
    const s = Quickshell.screens.find(q => q.name === output);
    // h264 needs even sizes
    const g = option === "area" && s ? Math.round(s.x + area.x) + "," + Math.round(s.y + area.y) + " " + Math.max(2, Math.round(area.width) & ~1) + "x" + Math.max(2, Math.round(area.height) & ~1) : "";
    Control.toggleRecord(output, g, audio);
  }
  // window: niri takes it and saves it like ours; its new file is the one to show
  Process {
    id: win
    command: ["sh", "-c", 'm="$2"; : > "$m"; niri msg action screenshot-window || exit 1; for i in $(seq 60); do f=$(find "$1" -maxdepth 1 -name "*.png" -newer "$m" | head -1); if [ -n "$f" ]; then rm -f "$m"; sleep 0.1; printf %s "$f"; exit 0; fi; sleep 0.05; done; rm -f "$m"; exit 1', "_", root.dir, root.tmp + "mark"]
    stdout: StdioCollector {
      onStreamFinished: {
        root.last = text;
        root.saved(text !== "");
      }
    }
  }

  // saved where niri saves its own (its screenshot-path), then copied
  readonly property string dir: Quickshell.env("HOME") + "/Pictures/Screenshots"
  function target() {
    return dir + "/Screenshot from " + Qt.formatDateTime(new Date(), "yyyy-MM-dd hh-mm-ss") + ".png";
  }
  property string last: ""
  // the island and the photo go now; ffmpeg cuts the png from the photo behind
  // cut: in the photo's pixels, or null for the whole screen
  function store(cut) {
    const src = frozen;
    Shell.close("capture", true);
    thaw(true);
    last = target();
    const vf = cut ? "crop=" + cut.width + ":" + cut.height + ":" + cut.x + ":" + cut.y : "null";
    saver.command = ["sh", "-c", 'mkdir -p "$(dirname "$2")" && ffmpeg -loglevel error -y -i "$1" -vf "$3" "$2"; c=$?; rm -f "$1"; [ $c = 0 ] && wl-copy --type image/png < "$2"', "_", src, last, vf];
    saver.running = true;
  }
  Process {
    id: saver
    onExited: code => root.saved(code === 0)
  }
  function saved(ok) {
    busy = false;
    if (open)
      Shell.close("capture", true);
    thaw();
    if (!ok)
      Osd.notify("", "Screenshot failed", "", true, 3000);
    else if (edit)
      Quickshell.execDetached(["satty", "--filename", last]);
    else
      Osd.notify("shot", "Screenshot", "saved and copied", false, 4000, last);
  }

  IpcHandler {
    target: "capture"
    function toggle(): void { root.toggle(); }
  }
}
