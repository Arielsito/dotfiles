pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

// capture
Singleton {
  id: root

  readonly property bool open: Shell.mode === "capture"
  // shot | rec
  property string kind: "shot"
  // area | screen
  property string option: "area"
  // none | system | mic
  property string audio: "none"
  readonly property var options: ["area", "screen"]

  // frozen photo
  property string output: ""
  property string frozen: ""
  property int stamp: 0
  // photo px per logical px
  property real scale: 1
  readonly property string tmp: Quickshell.env("XDG_RUNTIME_DIR") + "/qs-cap-"

  function toggle() {
    // a pending open from the control center is dropped
    if (settle.running) {
      settle.stop();
      from = "";
    }
    if (busy)
      return;
    if (Control.recording)
      Control.toggleRecord();
    else if (open)
      Shell.close("capture", true);
    else if (Shell.mode !== "auth")
      // an open panel stays in the photo: that's how the shell's own parts get captured
      freeze(Niri.focusedOutput || Quickshell.screens[0]?.name || "");
  }
  // opened from the control center
  property string from: ""
  function openFrom(k, f) {
    if (Shell.mode === "auth")
      return;
    kind = k;
    from = f ?? "";
    if (Shell.mode === "none")
      freeze(Niri.focusedOutput || Quickshell.screens[0]?.name || "");
    else {
      // panels leave before the photo
      Shell.close(Shell.mode, true);
      settle.restart();
    }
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

  // freeze
  function freeze(out) {
    if (!out || grab.running || busy)
      return;
    output = out;
    area = Qt.rect(0, 0, 0, 0);
    // ppm: ~30 ms, png ~500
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
  function covered() {
    Shell.toggle("capture", output, from);
    from = "";
    // refused (auth)
    if (!open)
      Qt.callLater(thaw);
  }
  function thaw(keep) {
    if (!frozen)
      return;
    if (!keep)
      Quickshell.execDetached(["rm", "-f", frozen]);
    frozen = "";
  }
  onOpenChanged: if (!open && !busy) thaw()

  function move(d) {
    const i = options.indexOf(option);
    option = options[Math.max(0, Math.min(options.length - 1, i + d))];
  }
  function switchKind() {
    kind = kind === "shot" ? "rec" : "shot";
  }
  function cycleAudio() {
    audio = audio === "none" ? "system" : audio === "system" ? "mic" : "none";
  }

  // area
  property rect area: Qt.rect(0, 0, 0, 0)
  readonly property bool hasArea: area.width > 2 && area.height > 2
  property bool dragging: false
  onOptionChanged: {
    area = Qt.rect(0, 0, 0, 0);
    remember();
  }
  onKindChanged: remember()
  onAudioChanged: remember()

  // last choice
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

  // capture
  property bool busy: false
  property bool edit: false
  function capture(withEdit) {
    if (!open || busy || (option === "area" && !hasArea))
      return;
    edit = !!withEdit;
    busy = true;
    if (kind === "shot") {
      store(option === "area" ? Qt.rect(Math.round(area.x * scale), Math.round(area.y * scale), Math.round(area.width * scale), Math.round(area.height * scale)) : null);
    } else {
      Shell.close("capture", true);
      thaw();
      later.restart();
    }
  }
  Timer {
    id: later
    interval: Theme.morph + 100
    onTriggered: root.record()
  }
  // record
  function record() {
    busy = false;
    const s = Quickshell.screens.find(q => q.name === output);
    // h264: even sizes
    const g = option === "area" && s ? Math.round(s.x + area.x) + "," + Math.round(s.y + area.y) + " " + Math.max(2, Math.round(area.width) & ~1) + "x" + Math.max(2, Math.round(area.height) & ~1) : "";
    Control.toggleRecord(output, g, audio);
  }
  // save
  readonly property string dir: Quickshell.env("HOME") + "/Pictures/Screenshots"
  function target() {
    return dir + "/Screenshot from " + Qt.formatDateTime(new Date(), "yyyy-MM-dd hh-mm-ss") + ".png";
  }
  property string last: ""
  // screen/area: ffmpeg cuts the png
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
  // satty
  function editor(path) {
    Quickshell.execDetached(["satty", "--filename", path]);
  }
  function saved(ok) {
    busy = false;
    if (open)
      Shell.close("capture", true);
    thaw();
    if (!ok)
      Osd.notify("", "Screenshot failed", "", true, 3000);
    else if (edit)
      editor(last);
    else
      Osd.notify("shot", "Screenshot", "saved and copied", false, 4000, last);
  }

  IpcHandler {
    target: "capture"
    function toggle(): void { root.toggle(); }
  }
}
