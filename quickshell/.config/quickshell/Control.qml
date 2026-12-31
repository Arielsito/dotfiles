pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Bluetooth
import Quickshell.Networking
import Quickshell.Services.Pipewire
import Quickshell.Services.UPower

Singleton {
  id: root

  readonly property bool open: Shell.mode === "control"
  onOpenChanged: {
    panel = "";
    if (!open)
      return;
    Osd.readBrightness();
  }
  function toggle() { Shell.toggle("control"); }
  function close() { Shell.close("control"); }

  // TUIs: a floating foot (niri: app-id float-tui), only for what's installed
  property var tools: ({})
  Process {
    running: true
    command: ["sh", "-c", "for t in nmtui; do command -v $t >/dev/null && echo $t; done"]
    stdout: StdioCollector {
      onStreamFinished: {
        const t = {};
        for (const n of text.split("\n").filter(Boolean))
          t[n] = true;
        root.tools = t;
      }
    }
  }
  // newt (nmtui) in the terminal's own colors: fields on color0, accent green
  readonly property string newt: "root=default,default;border=gray,default;window=default,default;shadow=default,default;title=green,default;"
    + "button=black,green;actbutton=black,green;compactbutton=default,default;checkbox=default,default;actcheckbox=black,green;"
    + "entry=default,black;disentry=gray,default;label=lightgray,default;listbox=default,default;actlistbox=black,green;"
    + "sellistbox=green,default;actsellistbox=black,green;textbox=default,default;acttextbox=black,green;"
    + "helpline=lightgray,default;roottext=lightgray,default;emptyscale=,black;fullscale=,green"
  function tui(cmd) {
    close();
    // one at a time: back to the open one
    const open = Niri.find("float-tui");
    if (open >= 0) {
      Quickshell.execDetached(["niri", "msg", "action", "focus-window", "--id", String(open)]);
      return;
    }
    // the pty starts at 24x80 until foot gets its size, and newt never redraws on a resize
    const wait = 'for i in $(seq 20); do [ "$(stty size)" != "24 80" ] && break; sleep 0.05; done; exec "$@"';
    Quickshell.execDetached(["env", "NEWT_COLORS=" + newt, "foot", "--app-id=float-tui", "-e", "sh", "-c", wait, "sh"].concat(cmd));
  }

  // side panel: wifi, bluetooth, output, input, power
  property string panel: ""
  function openPanel(p) { panel = panel === p ? "" : p; }

  // wifi
  readonly property bool wifiOn: Networking.wifiEnabled
  readonly property bool hasWifi: !!Osd.wifiDev
  function toggleWifi() { Networking.wifiEnabled = !Networking.wifiEnabled; }

  // bluetooth
  readonly property var adapter: Bluetooth.defaultAdapter
  readonly property bool hasBt: !!adapter
  // the same list for the CC and Settings; unnamed devices left out
  readonly property var btList: (Bluetooth.devices?.values ?? [])
    .filter(d => d?.name && d.name !== d.address?.replace(/:/g, "-"))
    .sort((a, b) => (b.connected - a.connected) || (b.paired - a.paired) || a.name.localeCompare(b.name))
  // looking for devices while the CC or Settings asks for it
  property bool findCC: false
  property bool findSettings: false
  readonly property bool finding: !!adapter && (findCC || findSettings)
  onFindingChanged: if (adapter) adapter.discovering = finding
  readonly property bool btOn: adapter?.enabled ?? false
  readonly property var btDevice: (Bluetooth.devices?.values ?? []).find(d => d?.connected) ?? null
  property bool canHibernate: false
  Process {
    running: true
    command: ["busctl", "call", "org.freedesktop.login1", "/org/freedesktop/login1", "org.freedesktop.login1.Manager", "CanHibernate"]
    stdout: StdioCollector { onStreamFinished: root.canHibernate = text.includes("\"yes\"") }
  }

  // rfkill keeps it off across reboots
  function toggleBt() {
    if (btOn) {
      btPower.stop();
      adapter.enabled = false;
      Quickshell.execDetached(["rfkill", "block", "bluetooth"]);
    } else {
      btUnblock.running = true;
    }
  }
  Process {
    id: btUnblock
    command: ["rfkill", "unblock", "bluetooth"]
    onExited: btPower.restart()
  }
  // the adapter needs a moment after unblocking, and bluez may power it on by itself: only when it sits off
  Timer {
    id: btPower
    interval: 400
    repeat: true
    property int tries: 0
    onRunningChanged: if (running) tries = 0
    onTriggered: {
      if (!root.adapter || root.btOn || ++tries > 5)
        stop();
      else if (root.adapter.state === BluetoothAdapterState.Disabled)
        root.adapter.enabled = true;
    }
  }

  // power profile; without power-profiles-daemon the tile and the list go
  property bool hasProfiles: false
  Process {
    running: true
    command: ["busctl", "--system", "get-property", "net.hadess.PowerProfiles", "/net/hadess/PowerProfiles", "net.hadess.PowerProfiles", "ActiveProfile"]
    onExited: code => root.hasProfiles = code === 0
  }
  readonly property var profiles: !hasProfiles ? [] : PowerProfiles.hasPerformanceProfile
    ? [PowerProfile.PowerSaver, PowerProfile.Balanced, PowerProfile.Performance]
    : [PowerProfile.PowerSaver, PowerProfile.Balanced]
  readonly property var profileNames: ["Saver", "Balanced", "Performance"]
  readonly property string profileName: profileNames[PowerProfiles.profile] ?? "Balanced"
  readonly property int profileLevel: [0, 1, 2][PowerProfiles.profile] ?? 1
  function cycleProfile() {
    if (!hasProfiles)
      return;
    const i = profiles.indexOf(PowerProfiles.profile);
    setProfile(profiles[(i + 1) % profiles.length]);
  }
  function setProfile(p) {
    if (!hasProfiles)
      return;
    saved.autoProfile = false;
    PowerProfiles.profile = p;
  }
  // auto profile
  readonly property bool autoProfile: saved.autoProfile
  function setAuto(on) {
    saved.autoProfile = on;
    if (on)
      applyAuto();
  }
  function applyAuto() {
    if (hasProfiles)
      PowerProfiles.profile = UPower.onBattery ? PowerProfile.PowerSaver : PowerProfile.Balanced;
  }
  Connections {
    target: UPower
    function onOnBatteryChanged() {
      if (saved.autoProfile)
        root.applyAuto();
    }
  }
  PersistentProperties {
    id: saved
    reloadableId: "control"
    property bool autoProfile: false
    property int nightTemp: 4000
    property bool nightAuto: false
    // awake survives a reload of the shell
    property bool awake: false
    property int awakeFor: -1
    property real awakeEnd: 0
  }
  // battery health
  readonly property var battery: (UPower.devices?.values ?? []).find(d => d?.isLaptopBattery) ?? null
  readonly property string batHealth: battery?.healthSupported ? Math.round(battery.healthPercentage) + "%" : ""

  // awake: Bar's IdleInhibitor follows this
  property alias awake: saved.awake
  // minutes it was set for, -1 = until turned off
  property alias awakeFor: saved.awakeFor
  property alias awakeEnd: saved.awakeEnd
  onAwakeChanged: if (!awake) awakeFor = -1
  function setAwake(min) {
    awakeFor = min;
    awakeEnd = min > 0 ? Date.now() + min * 60000 : 0;
    awake = true;
  }
  // checks the clock, so a suspend can't stretch it
  Timer {
    running: root.awake && root.awakeFor > 0
    interval: 10000
    repeat: true
    onTriggered: if (Date.now() >= root.awakeEnd) root.awake = false
  }

  // night light: a temperature, always on or on a schedule
  readonly property bool night: nightProc.running || nightRestart
  property bool nightRestart: false
  readonly property int nightTemp: saved.nightTemp
  readonly property bool nightAuto: saved.nightAuto
  readonly property string nightFrom: "20:00"
  readonly property string nightTo: "07:00"
  function toggleNight() {
    nightRestart = false;
    nightProc.running = !nightProc.running;
  }
  function setNight(temp, auto) {
    saved.nightTemp = temp;
    saved.nightAuto = auto;
    // running: starts again with the new settings once the old one has exited
    if (nightProc.running) {
      nightRestart = true;
      nightProc.running = false;
    } else {
      nightProc.running = true;
    }
  }
  Process {
    id: nightProc
    onExited: if (root.nightRestart) {
      root.nightRestart = false;
      running = true;
    }
    command: root.nightAuto ? ["wlsunset", "-t", String(root.nightTemp), "-T", "6500", "-S", root.nightTo, "-s", root.nightFrom]
                            : ["wlsunset", "-T", String(root.nightTemp + 1), "-t", String(root.nightTemp)]
  }

  // screenshot: the capture mode
  function screenshot() {
    Capture.openFrom("shot", "control");
  }

  // record
  // stopped from the moment it's asked: wf-recorder only ends on its next frame
  readonly property bool recording: rec.running && !recStopping
  property bool recStopping: false
  property string recName: ""
  // asked while the last one still closes: starts after it
  property var recNext: null
  property int recSeconds: 0
  readonly property string recTime: Math.floor(recSeconds / 60) + ":" + String(recSeconds % 60).padStart(2, "0")
  // the voice being recorded
  property string recAudio: "none"
  // geometry: "x,y wxh" in the layout, or the whole output; audio: none | system | mic
  function toggleRecord(output, geometry, audio) {
    // a bare call only stops
    if (rec.running && recStopping) {
      if (output !== undefined)
        recNext = [output, geometry, audio];
      return;
    }
    if (rec.running) {
      recStopping = true;
      rec.signal(2);
      recForce.restart();
      return;
    }
    recSeconds = 0;
    recAudio = audio ?? "none";
    const out = geometry ? "" : output || Shell.output || Niri.focusedOutput;
    const name = Qt.formatDateTime(new Date(), "yyyy-MM-dd_hh-mm-ss") + ".mp4";
    recName = name;
    rec.command = ["sh", "-c", 'command -v wf-recorder >/dev/null || exit 1; d=$(xdg-user-dir VIDEOS 2>/dev/null || echo "$HOME/Videos"); mkdir -p "$d"; v=; r=; g=${3##* }; [ -z "$3" ] || [ "${g%x*}" -ge 128 -a "${g#*x}" -ge 128 ] && for r in /dev/dri/renderD*; do [ -e "$r" ] && ffmpeg -hide_banner -loglevel error -vaapi_device "$r" -f lavfi -i nullsrc=s=256x256 -frames:v 1 -vf format=nv12,hwupload -c:v h264_vaapi -f null - >/dev/null 2>&1 && { v="-c h264_vaapi -d $r"; break; }; done; a=; case "$4" in system) s=$(pactl get-default-sink) && [ -n "$s" ] && a="--audio=$s.monitor" ;; mic) s=$(pactl get-default-source) && [ -n "$s" ] && a="--audio=$s" ;; esac; exec wf-recorder $v ${1:+-o "$1"} ${3:+-g "$3"} ${a:+"$a"} -f "$d/$2"', "rec", out, name, geometry ?? "", recAudio];
    rec.running = true;
  }
  // the first card with vaapi h264, else software; failed at once: say so
  Process {
    id: rec
    onExited: code => {
      const asked = root.recStopping;
      root.recStopping = false;
      recForce.stop();
      if (code === 0)
        Osd.notify("rec", "Recording saved", root.recName, false, 4000);
      // stopped before wf-recorder started: nothing to save
      else if (asked)
        Osd.notify("rec", "Recording cancelled", "", false, 3000);
      else
        Osd.notify("", "Recording failed", "wf-recorder exited " + code, true, 4000);
      if (root.recNext) {
        const n = root.recNext;
        root.recNext = null;
        root.toggleRecord(n[0], n[1], n[2]);
      }
    }
  }
  // a still screen sends no frame: a second signal ends it
  Timer {
    id: recForce
    interval: 2000
    onTriggered: if (rec.running) rec.signal(2)
  }
  Timer {
    interval: 1000
    repeat: true
    running: root.recording
    onTriggered: root.recSeconds++
  }

  // audio
  readonly property PwNode sink: Pipewire.defaultAudioSink
  readonly property PwNode source: Pipewire.defaultAudioSource
  PwObjectTracker { objects: [root.sink, root.source] }
  // volume
  function setVolume(node, v) {
    if (!node?.audio)
      return;
    node.audio.muted = false;
    node.audio.volume = v;
  }
  function toggleMute(node) {
    if (node?.audio)
      node.audio.muted = !node.audio.muted;
  }

  function nodeName(n) { return n ? (n.nickname || n.description || n.name) : "None"; }

  // battery
  readonly property real batSeconds: (UPower.onBattery ? Osd.bat?.timeToEmpty : Osd.bat?.timeToFull) ?? 0
  readonly property string batTime: {
    if (batSeconds <= 0)
      return UPower.onBattery ? "" : "Plugged in";
    const m = Math.round(batSeconds / 60);
    const t = (m >= 60 ? Math.floor(m / 60) + " h " : "") + (m % 60) + " min";
    return UPower.onBattery ? t + " left" : t + " to full";
  }

  IpcHandler {
    target: "control"
    function toggle(): void { root.toggle(); }
    function open(): void { if (!root.open) root.toggle(); }
    function panel(p: string): void {
      if (!["wifi", "bluetooth", "output", "input", "power", "focus", "awake", "night"].includes(p))
        return;
      if (root.open)
        return root.openPanel(p);
      root.toggle();
      // refused while auth is up
      if (root.open)
        root.panel = p;
    }
  }
  IpcHandler {
    target: "power"
    function toggle(): void { Shell.toggle("power"); }
  }
}
