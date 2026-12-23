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
  // area | screen | window
  property string option: "area"
  // none | system | mic
  property string audio: "none"
  readonly property var options: kind === "shot" ? ["area", "screen", "window"] : ["area", "screen"]

  // frozen photo
  property string output: ""
  property string frozen: ""
  property int stamp: 0
  // photo px per logical px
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
  // opened from the control center
  property string from: ""
  function openFrom(k, f) {
    kind = k;
    if (!options.includes(option))
      option = "area";
    from = f ?? "";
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

  // freeze
  function freeze(out) {
    if (!out || grab.running || busy)
      return;
    output = out;
    area = Qt.rect(0, 0, 0, 0);
    // ppm: ~30 ms, png ~500
    grab.command = ["sh", "-c", 'umask 077; grim -t ppm -o "$1" "$2.$$" && mv -f "$2.$$" "$2"', "_", out, tmp + out + ".ppm"];
    grab.running = true;
    windowName = "";
    focusedWin.running = true;
  }
  // window title
  property string windowName: ""
  Process {
    id: focusedWin
    command: ["niri", "msg", "-j", "focused-window"]
    stdout: StdioCollector {
      onStreamFinished: {
        try {
          const w = JSON.parse(text);
          root.windowName = w?.title || w?.app_id || "Focused window";
        } catch (e) {
          root.windowName = "Focused window";
        }
      }
    }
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
    if (!options.includes(option))
      option = "area";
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
    if (kind === "shot" && option !== "window") {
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
    onTriggered: {
      if (root.kind === "rec")
        root.record();
      else
        win.running = true;
    }
  }
  // record
  function record() {
    busy = false;
    const s = Quickshell.screens.find(q => q.name === output);
    // h264: even sizes
    const g = option === "area" && s ? Math.round(s.x + area.x) + "," + Math.round(s.y + area.y) + " " + Math.max(2, Math.round(area.width) & ~1) + "x" + Math.max(2, Math.round(area.height) & ~1) : "";
    Control.toggleRecord(output, g, audio);
  }
  // window: niri's screenshot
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
  // satty: fake fullscreen keeps toolbars floating
  function editor(path) {
    const s = Quickshell.screens.find(x => x.name === Niri.focusedOutput) ?? Quickshell.screens[0];
    Quickshell.execDetached(["sh", "-c", editorScript, "_", path, String(Math.round(s.width * 0.78)), String(Math.round(s.height * 0.78))]);
  }
  readonly property string editorScript: `f="$1"; mw=$2; mh=$3
set -- $(od -An -tu1 -j16 -N8 "$f")
[ $# -eq 8 ] || exec satty --filename "$f"
w=$(( $1 << 24 | $2 << 16 | $3 << 8 | $4 )); h=$(( $5 << 24 | $6 << 16 | $7 << 8 | $8 ))
[ "$w" -gt 0 ] && [ "$h" -gt 0 ] || exec satty --filename "$f"
W=$w; H=$h
[ $W -gt $mw ] && { H=$((H * mw / W)); W=$mw; }
[ $H -gt $mh ] && { W=$((W * mh / H)); H=$mh; }
# toolbars min width
[ $W -lt 1 ] && W=1; [ $H -lt 1 ] && H=1
[ $W -lt 960 ] && { H=$((H * 960 / W)); W=960; [ $H -gt $mh ] && H=$mh; }
[ $H -lt 1 ] && H=1
satty --filename "$f" --resize "$W"x"$H" & p=$!
for i in $(seq 150); do
  id=$(niri msg windows | awk -v p=$p '/^Window ID/ { i = $3; sub(":", "", i) } $1 == "PID:" && $2 == p { print i }')
  [ -n "$id" ] && break
  kill -0 $p 2>/dev/null || exit 0
  sleep 0.02
done
[ -n "$id" ] || exit 0
niri msg action toggle-windowed-fullscreen --id $id`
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
